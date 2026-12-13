import Foundation
import UIKit
import ImageIO
import UserNotifications

enum PactDayCellState: Equatable {
    case completed
    case paused
    case todayOpen
    case missed
    case upcoming
}

struct PactDayCell: Identifiable, Equatable {
    var id: Int { dayNumber }
    let dayNumber: Int
    let dateKey: String
    let state: PactDayCellState
    let completedCommitments: Int
    let totalCommitments: Int
    let hasNote: Bool
    let hasPhoto: Bool
}

struct PactSnapshot: Equatable {
    let pactTitle: String
    let targetDays: Int
    let startDateKey: String
    let currentDayNumber: Int
    let completedDaysCount: Int
    let pausedDaysCount: Int
    let currentStreak: Int
    let bestStreak: Int
    let northStarAchieved: Bool
    let projectedEndDateKey: String
    let todayDateKey: String
    let yesterdayDateKey: String
    let cells: [PactDayCell]

    var isBeforeStartDate: Bool {
        todayDateKey < startDateKey
    }

    var progressFraction: Double {
        guard targetDays > 0 else { return 0 }
        return min(1.0, Double(completedDaysCount) / Double(targetDays))
    }

    /// Days 1–7 are always free (and readable forever). Day 8+ requires Pro for active logging.
    func requiresProToLog(dateKey: String, isPro: Bool) -> Bool {
        guard !isPro else { return false }
        if let cell = cells.first(where: { $0.dateKey == dateKey }) {
            return cell.dayNumber > AppConfig.freeItemLimit
        }
        return currentDayNumber > AppConfig.freeItemLimit
    }

    /// Whether the final scheduled day of the pact (accounting for pause extensions) has been sealed.
    var isFinalDaySealed: Bool {
        cells.last?.state == .completed
    }

    /// Whether the calendar date has moved strictly past the projected end date (including pause shifts).
    var hasElapsed: Bool {
        todayDateKey > projectedEndDateKey
    }

    /// Archive is allowed ONLY after the pact period has elapsed OR once the final day is sealed.
    /// An unsealed last day or a pause-shifted end date in the future is NOT eligible yet.
    var isEligibleToArchive: Bool {
        hasElapsed || isFinalDaySealed
    }

    func canArchive(isActive: Bool) -> Bool {
        isActive && isEligibleToArchive
    }

    /// Only today and yesterday within [startDateKey, projectedEndDateKey] may be edited.
    /// Earlier dates are read-only history; future dates are upcoming; dates past projectedEndDateKey cannot create phantom logs.
    func isWithinEditableWindow(dateKey: String) -> Bool {
        guard dateKey >= startDateKey && dateKey <= projectedEndDateKey else { return false }
        return dateKey == todayDateKey || dateKey == yesterdayDateKey
    }

    /// Unified editability gate shared by Today & Journey Detail Sheet (prevents archived edits, Day 8+ paywall bypass and pre-start phantom logs).
    func canEditDate(dateKey: String, isPro: Bool, isSample: Bool, isActive: Bool = true) -> Bool {
        guard isActive else { return false }
        guard isWithinEditableWindow(dateKey: dateKey) else { return false }
        if !isSample && requiresProToLog(dateKey: dateKey, isPro: isPro) {
            return false
        }
        return true
    }
}

struct PactWidgetSnapshot: Codable, Equatable {
    let pactTitle: String
    let dayNumber: Int
    let targetDays: Int
    let completedToday: Int
    let totalToday: Int
    let currentStreak: Int
    let isDayStamped: Bool
    let updatedDateKey: String
}

enum PactCalendarEngine {
    static func dateKey(from date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 2026
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    static func date(from dateKey: String, calendar: Calendar = .current) -> Date? {
        let parts = dateKey.split(separator: "-")
        guard parts.count == 3,
              let y = Int(parts[0]),
              let m = Int(parts[1]),
              let d = Int(parts[2]) else {
            return nil
        }
        var comps = DateComponents()
        comps.year = y
        comps.month = m
        comps.day = d
        comps.hour = 12 // Noon anchor prevents DST midnight ambiguity
        return calendar.date(from: comps)
    }

    static func addingDays(_ days: Int, to dateKey: String, calendar: Calendar = .current) -> String {
        guard let base = date(from: dateKey, calendar: calendar),
              let shifted = calendar.date(byAdding: .day, value: days, to: base) else {
            return dateKey
        }
        return self.dateKey(from: shifted, calendar: calendar)
    }

    static func calendarDaysBetween(_ startKey: String, _ endKey: String, calendar: Calendar = .current) -> Int {
        guard let s = date(from: startKey, calendar: calendar),
              let e = date(from: endKey, calendar: calendar) else {
            return 0
        }
        let sStart = calendar.startOfDay(for: s)
        let eStart = calendar.startOfDay(for: e)
        return calendar.dateComponents([.day], from: sStart, to: eStart).day ?? 0
    }

    static func shortLabel(for dateKey: String, calendar: Calendar = .current) -> String {
        guard let d = date(from: dateKey, calendar: calendar) else { return dateKey }
        let fmt = DateFormatter()
        fmt.calendar = calendar
        fmt.locale = Locale.current
        fmt.setLocalizedDateFormatFromTemplate("MMM d")
        return fmt.string(from: d)
    }

    static func weekdayShortDateLabel(for dateKey: String, calendar: Calendar = .current) -> String {
        guard let d = date(from: dateKey, calendar: calendar) else { return dateKey }
        let fmt = DateFormatter()
        fmt.calendar = calendar
        fmt.locale = Locale.current
        fmt.setLocalizedDateFormatFromTemplate("EEE, MMM d")
        return fmt.string(from: d)
    }

    static func weekdayFullDateLabel(for dateKey: String, calendar: Calendar = .current) -> String {
        guard let d = date(from: dateKey, calendar: calendar) else { return dateKey }
        let fmt = DateFormatter()
        fmt.calendar = calendar
        fmt.locale = Locale.current
        fmt.setLocalizedDateFormatFromTemplate("EEEE, MMM d")
        return fmt.string(from: d)
    }

    static func isCommitmentComplete(_ commitment: PactCommitment, progress: Double) -> Bool {
        if commitment.kind == .avoid {
            // T3Types: Avoid tasks count as kept by default (0 = kept, >= 1 = slipped).
            return progress < 0.5
        }
        return progress + 0.001 >= commitment.targetValue
    }

    static func completedCount(for commitments: [PactCommitment], log: PactDayLog?) -> Int {
        return commitments.filter { commitment in
            let val = log?.value(for: commitment.id) ?? 0
            return isCommitmentComplete(commitment, progress: val)
        }.count
    }

    /// Recomputes a day's `.completed` vs `.open` status while respecting `.paused`.
    @discardableResult
    static func syncStatus(for log: PactDayLog, commitments: [PactCommitment]) -> PactDayStatus {
        if log.status == .paused {
            return .paused
        }
        let total = commitments.count
        guard total > 0 else {
            log.status = .open
            return .open
        }
        let done = completedCount(for: commitments, log: log)
        log.status = (done >= total) ? .completed : .open
        return log.status
    }

    /// Deterministic snapshot builder:
    /// - Strictly calendar-day keyed (`YYYY-MM-DD`), immune to DST/timezone drift.
    /// - Pause days freeze the pact day counter and shift the end date by +1 day per pause.
    static func buildSnapshot(
        pact: Pact,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> PactSnapshot {
        let todayKey = dateKey(from: now, calendar: calendar)
        let yesterdayKey = addingDays(-1, to: todayKey, calendar: calendar)
        let goals = pact.goalsByDate()
        let logByDate = Dictionary(
            pact.dayLogs.map { ($0.dateKey, $0) },
            uniquingKeysWith: { a, b in b.updatedAt >= a.updatedAt ? b : a }
        )

        let pausedBeforeToday = logByDate.values.filter {
            $0.status == .paused && $0.dateKey >= pact.startDateKey && $0.dateKey < todayKey
        }.count
        let pausedTotal = logByDate.values.filter {
            $0.status == .paused && $0.dateKey >= pact.startDateKey
        }.count

        let elapsedCalendarDays = max(0, calendarDaysBetween(pact.startDateKey, todayKey, calendar: calendar))
        let effectiveTodayIndex = max(0, elapsedCalendarDays - pausedBeforeToday)
        let currentDayNum = min(pact.targetDays, effectiveTodayIndex + 1)

        // Build deterministic 1..targetDays cells, skipping calendar dates explicitly paused before reaching targetDays
        var cells: [PactDayCell] = []
        cells.reserveCapacity(pact.targetDays)

        var cursorKey = pact.startDateKey
        var activeDayNum = 1
        var guardLimit = pact.targetDays + pausedTotal + 30

        while activeDayNum <= pact.targetDays && guardLimit > 0 {
            guardLimit -= 1
            let commitments = goals(cursorKey)
            let totalCommitments = commitments.count
            let log = logByDate[cursorKey]
            let doneCount = log == nil ? 0 : completedCount(for: commitments, log: log)
            let isPaused = log?.status == .paused
            // Past days rely strictly on persisted `.completed` status so later amendments never retroactively flip missed days.
            let isComplete: Bool
            if let log, !isPaused, cursorKey <= todayKey {
                if log.status == .completed {
                    isComplete = true
                } else if cursorKey == todayKey {
                    let hasNonAvoid = commitments.contains { $0.kind != .avoid }
                    isComplete = hasNonAvoid && totalCommitments > 0 && doneCount >= totalCommitments
                } else {
                    isComplete = false
                }
            } else {
                isComplete = false
            }

            if isPaused {
                // Record paused day visually without advancing the active day counter?
                // Wait: display paused day cleanly on the cell corresponding to that calendar date OR shift end date!
                // Best clarity: paused day freezes the day number (shown as Pause Shield on its calendar day)
                // and extends the projected calendar end date by +1 day.
                cursorKey = addingDays(1, to: cursorKey, calendar: calendar)
                continue
            }

            let state: PactDayCellState
            if isComplete {
                state = .completed
            } else if cursorKey == todayKey {
                state = .todayOpen
            } else if cursorKey < todayKey {
                state = .missed
            } else {
                state = .upcoming
            }

            cells.append(
                PactDayCell(
                    dayNumber: activeDayNum,
                    dateKey: cursorKey,
                    state: state,
                    completedCommitments: doneCount,
                    totalCommitments: totalCommitments,
                    hasNote: !(log?.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true),
                    hasPhoto: log?.photoFilename != nil
                )
            )
            activeDayNum += 1
            cursorKey = addingDays(1, to: cursorKey, calendar: calendar)
        }

        let completedDaysCount = cells.filter { $0.state == .completed }.count
        let projectedEndKey = cells.last?.dateKey ?? addingDays(pact.targetDays - 1 + pausedTotal, to: pact.startDateKey, calendar: calendar)

        // Compute current streak & best streak across calendar days from startDateKey..todayKey (Pause days preserve streak!)
        var bestStreak = 0
        var running = 0
        var scanKey = pact.startDateKey
        let totalSpan = max(0, calendarDaysBetween(pact.startDateKey, todayKey, calendar: calendar))
        for offset in 0...totalSpan {
            scanKey = addingDays(offset, to: pact.startDateKey, calendar: calendar)
            let commitments = goals(scanKey)
            let totalCommitments = commitments.count
            let log = logByDate[scanKey]
            let done = log == nil ? 0 : completedCount(for: commitments, log: log)
            let isComplete: Bool
            if let log, log.status != .paused {
                if log.status == .completed {
                    isComplete = true
                } else if scanKey == todayKey {
                    let hasNonAvoid = commitments.contains { $0.kind != .avoid }
                    isComplete = hasNonAvoid && totalCommitments > 0 && done >= totalCommitments
                } else {
                    isComplete = false
                }
            } else {
                isComplete = false
            }
            if log?.status == .paused {
                continue // Pause shield preserves streak without breaking or inflating!
            } else if isComplete {
                running += 1
                bestStreak = max(bestStreak, running)
            } else if scanKey == todayKey {
                // Today still in progress doesn't wipe yesterday's live streak
                continue
            } else {
                running = 0
            }
        }
        let currentStreak = running

        return PactSnapshot(
            pactTitle: pact.title,
            targetDays: pact.targetDays,
            startDateKey: pact.startDateKey,
            currentDayNumber: currentDayNum,
            completedDaysCount: completedDaysCount,
            pausedDaysCount: pausedTotal,
            currentStreak: currentStreak,
            bestStreak: bestStreak,
            northStarAchieved: completedDaysCount >= 7,
            projectedEndDateKey: projectedEndKey,
            todayDateKey: todayKey,
            yesterdayDateKey: yesterdayKey,
            cells: cells
        )
    }

    static func makeWidgetSnapshot(pact: Pact, now: Date = Date(), calendar: Calendar = .current) -> PactWidgetSnapshot {
        let snap = buildSnapshot(pact: pact, now: now, calendar: calendar)
        let commitments = pact.goalsByDate()(snap.todayDateKey)
        let todayLog = pact.dayLog(for: snap.todayDateKey)
        let done = todayLog == nil ? 0 : completedCount(for: commitments, log: todayLog)
        let hasNonAvoid = commitments.contains { $0.kind != .avoid }
        let stamped = (todayLog != nil) && (todayLog?.status != .paused) && (todayLog?.status == .completed || (hasNonAvoid && commitments.count > 0 && done >= commitments.count))
        return PactWidgetSnapshot(
            pactTitle: pact.title,
            dayNumber: snap.currentDayNumber,
            targetDays: snap.targetDays,
            completedToday: done,
            totalToday: commitments.count,
            currentStreak: snap.currentStreak,
            isDayStamped: stamped,
            updatedDateKey: snap.todayDateKey
        )
    }
}

enum PactCSVExporter {
    static func exportURL(pact: Pact, now: Date = Date(), calendar: Calendar = .current) -> URL? {
        let snap = PactCalendarEngine.buildSnapshot(pact: pact, now: now, calendar: calendar)
        let goals = pact.goalsByDate()
        var lines: [String] = [
            "Date,DayNumber,Status,CompletedTasks,TotalTasks"
        ]
        let logByDate = Dictionary(
            pact.dayLogs.map { ($0.dateKey, $0) },
            uniquingKeysWith: { a, b in b.updatedAt >= a.updatedAt ? b : a }
        )
        let sortedLogs = logByDate.values.sorted { $0.dateKey < $1.dateKey }
        let cellDayByDate = Dictionary(snap.cells.map { ($0.dateKey, $0.dayNumber) }, uniquingKeysWith: { a, _ in a })

        for log in sortedLogs {
            let commitments = goals(log.dateKey)
            let dayStr = cellDayByDate[log.dateKey].map(String.init) ?? ""
            let done = PactCalendarEngine.completedCount(for: commitments, log: log)
            lines.append("\"\(log.dateKey)\",\(dayStr),\"\(log.status.rawValue)\",\(done),\(commitments.count)")
        }
        let csv = lines.joined(separator: "\n") + "\n"
        let filename = "Pact75-Journal.csv"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }
}

struct PactPhotoAlbumItem: Identifiable, Equatable {
    var id: String { dateKey }
    let dateKey: String
    let dayNumber: Int?
    let filename: String
    let isMissingFile: Bool
    let cell: PactDayCell
}

enum PactPhotoAlbumBuilder {
    /// Builds dated private photo mosaic entries newest-first, deduplicating logs by `dateKey`
    /// and explicitly flagging records whose local image file is missing on disk.
    static func items(
        for pact: Pact,
        snapshot: PactSnapshot,
        fileExists: (String) -> Bool = { PactPhotoStore.imageExists(named: $0) }
    ) -> [PactPhotoAlbumItem] {
        let logByDate = Dictionary(
            pact.dayLogs.map { ($0.dateKey, $0) },
            uniquingKeysWith: { a, b in b.updatedAt >= a.updatedAt ? b : a }
        )
        let cellByDate = Dictionary(
            snapshot.cells.map { ($0.dateKey, $0) },
            uniquingKeysWith: { a, _ in a }
        )
        let goals = pact.goalsByDate()

        return logByDate.values
            .compactMap { log -> PactPhotoAlbumItem? in
                guard let rawName = log.photoFilename?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !rawName.isEmpty else {
                    return nil
                }
                let matchedCell: PactDayCell
                if let existing = cellByDate[log.dateKey] {
                    matchedCell = existing
                } else {
                    let dayCommitments = goals(log.dateKey)
                    let doneCount = PactCalendarEngine.completedCount(for: dayCommitments, log: log)
                    let state: PactDayCellState
                    if log.status == .paused {
                        state = .paused
                    } else if log.status == .completed {
                        state = .completed
                    } else if log.dateKey == snapshot.todayDateKey {
                        state = .todayOpen
                    } else if log.dateKey < snapshot.todayDateKey {
                        state = .missed
                    } else {
                        state = .upcoming
                    }
                    let fallbackDay = max(1, min(pact.targetDays, PactCalendarEngine.calendarDaysBetween(pact.startDateKey, log.dateKey) + 1))
                    matchedCell = PactDayCell(
                        dayNumber: fallbackDay,
                        dateKey: log.dateKey,
                        state: state,
                        completedCommitments: doneCount,
                        totalCommitments: dayCommitments.count,
                        hasNote: !log.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                        hasPhoto: true
                    )
                }
                return PactPhotoAlbumItem(
                    dateKey: log.dateKey,
                    dayNumber: cellByDate[log.dateKey]?.dayNumber,
                    filename: rawName,
                    isMissingFile: !fileExists(rawName),
                    cell: matchedCell
                )
            }
            .sorted { $0.dateKey > $1.dateKey }
    }
}

enum PactPhotoStore {
    private static let qaDirectoryName = "Pact75QAPhotos"
    /// Optional isolated storage override used by QA in-memory launches & unit tests so real user media is never touched.
    private static var storageOverrideURL: URL?

    private static var productionDirectoryURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Pact75Photos", isDirectory: true)
    }

    private static var directoryURL: URL {
        storageOverrideURL ?? productionDirectoryURL
    }

    static var isUsingIsolatedStorage: Bool {
        storageOverrideURL != nil
    }

    /// Switches photo I/O to a clean temporary directory for QA launches, wiping prior QA fixture files first.
    static func activateQAStorage() {
        let qaDir = FileManager.default.temporaryDirectory.appendingPathComponent(qaDirectoryName, isDirectory: true)
        try? FileManager.default.removeItem(at: qaDir)
        try? FileManager.default.createDirectory(at: qaDir, withIntermediateDirectories: true)
        storageOverrideURL = qaDir
    }

    /// Removes temporary QA fixture files and restores default storage directory.
    static func cleanupQAStorage() {
        let qaDir = FileManager.default.temporaryDirectory.appendingPathComponent(qaDirectoryName, isDirectory: true)
        try? FileManager.default.removeItem(at: qaDir)
        if storageOverrideURL == qaDir {
            storageOverrideURL = nil
        }
    }

    /// Allows deterministic unit tests to inject a temporary directory without touching user photos.
    static func setStorageOverride(_ url: URL?) {
        storageOverrideURL = url
    }

    private static func sanitizedFilename(_ filename: String) -> String? {
        let trimmed = filename.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("/"), !trimmed.contains("\\"), trimmed != ".", trimmed != ".." else {
            return nil
        }
        return trimmed
    }

    static func saveImageData(_ data: Data, for dateKey: String) -> String? {
        guard let img = UIImage(data: data),
              let jpeg = img.jpegData(compressionQuality: 0.78) else {
            return nil
        }
        let filename = "pact-\(dateKey)-\(UUID().uuidString.prefix(6)).jpg"
        let url = directoryURL.appendingPathComponent(filename)
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try jpeg.write(to: url, options: .atomic)
            return filename
        } catch {
            return nil
        }
    }

    /// Metadata-only check for lists. Image decoding (including corrupt-file handling)
    /// happens lazily when a photo is displayed, never while counting album entries.
    static func imageExists(named filename: String) -> Bool {
        guard let safe = sanitizedFilename(filename) else { return false }
        let url = directoryURL.appendingPathComponent(safe)
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && !isDirectory.boolValue
    }

    /// Downsample directly from disk off the main thread; album tiles never decode
    /// the full-resolution original. Day detail keeps using `loadImage(named:)`.
    static func loadThumbnail(named filename: String, maxPixelSize: Int = 600) async -> UIImage? {
        guard let safe = sanitizedFilename(filename) else { return nil }
        // Resolve storage before detaching so the worker doesn't access the mutable QA override.
        let url = directoryURL.appendingPathComponent(safe)
        return await Task.detached(priority: .utility) {
            autoreleasepool {
                let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
                guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions) else { return nil as UIImage? }
                let options: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: max(1, maxPixelSize),
                    kCGImageSourceShouldCacheImmediately: true
                ]
                guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
                return UIImage(cgImage: image)
            }
        }.value
    }

    static func loadImage(named filename: String) -> UIImage? {
        guard let safe = sanitizedFilename(filename) else { return nil }
        let url = directoryURL.appendingPathComponent(safe)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    static func deleteImage(named filename: String) {
        guard let safe = sanitizedFilename(filename) else { return }
        let url = directoryURL.appendingPathComponent(safe)
        try? FileManager.default.removeItem(at: url)
    }
}

enum PactReminderScheduler {
    static let identifier = "com.irvingwangjr.pact75.daily_reminder"

    static func scheduleDailyReminder(enabled: Bool, hour: Int, minute: Int) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard enabled else { return }

        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return }

        let content = UNMutableNotificationContent()
        content.title = NSLocalizedString("reminder.title", comment: "")
        content.body = NSLocalizedString("reminder.body", comment: "")
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let req = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        try? await center.add(req)
    }
}
