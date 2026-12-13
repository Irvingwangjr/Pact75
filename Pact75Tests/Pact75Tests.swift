import XCTest
import CoreHaptics
import SwiftUI
import UIKit
@testable import Pact75

final class Pact75EngineTests: XCTestCase {

    private var nyCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/New_York")!
        return cal
    }

    // MARK: - Quantitative preset presentation (raw names remain unchanged)

    func testTaskDisplayTitlePreservesCustomNamesAndRequiresExactTitleAndKind() {
        let workout = PactTaskLibrary.task(id: "move.workout")
        let customTitles = ["Zone 2 workout — 45 min", "Read 1984", "散步 30 分钟，陪家人",
                            workout.title + " ", "My " + workout.title]
        for title in customTitles {
            let draft = PactCommitmentDraft(title: title, kind: .minutes, targetValue: 60)
            XCTAssertEqual(PactTaskLibrary.displayTitle(for: draft, in: [draft]), title)
            XCTAssertEqual(draft.title, title)
            let goal = PactCommitment(title: title, kind: .minutes, targetValue: 60)
            XCTAssertEqual(PactTaskLibrary.displayTitle(for: goal, in: [goal]), title)
        }
        if workout.title.lowercased() != workout.title {
            let renamed = PactCommitmentDraft(title: workout.title.lowercased(), kind: .minutes)
            XCTAssertEqual(PactTaskLibrary.displayTitle(for: renamed, in: [renamed]), renamed.title)
        }
        let wrongKind = PactCommitmentDraft(title: workout.title, kind: .pages)
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: wrongKind, in: [wrongKind]), workout.title)
    }

    func testTaskDisplayTitleKeepsCollidingNamesWithinTheDisplayedGroup() {
        let workout = PactTaskLibrary.task(id: "move.workout").toDraft()
        let shortTitle = String(localized: "task.short.workout")
        let custom = PactCommitmentDraft(title: shortTitle.uppercased(), kind: .check)
        let group = [workout, custom]
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: workout, in: group), workout.title)
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: custom, in: group), custom.title)
        // Another preset resolving to the same short name must also keep both raw titles.
        let sample = PactCommitmentDraft(title: String(localized: "sample.task.movement"), kind: .minutes)
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: workout, in: [workout, sample]), workout.title)
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: sample, in: [workout, sample]), sample.title)
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: workout, in: [workout]), shortTitle)

        let goal = PactCommitment(id: workout.id, title: workout.title, kind: workout.kind)
        let peer = PactCommitment(id: custom.id, title: custom.title, kind: custom.kind)
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: goal, in: [goal, peer]), workout.title)
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: goal, in: [goal]), shortTitle)
    }

    func testTaskDisplayTitleUsesWorkoutNameEvenAfterTargetChanges() {
        let libraryTask = PactTaskLibrary.task(id: "move.workout")
        var draft = libraryTask.toDraft()
        let original = draft
        let shortTitle = String(localized: "task.short.workout")
        XCTAssertNotEqual(shortTitle, "task.short.workout")
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: draft, in: [draft]), shortTitle)
        XCTAssertEqual(draft, original)

        draft.targetValue = 60
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: draft, in: [draft]), shortTitle)
        XCTAssertEqual(draft.title, libraryTask.title)
        XCTAssertEqual(draft.targetValue, 60)
        let goal = PactCommitment(title: draft.title, kind: draft.kind, targetValue: draft.targetValue)
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: goal, in: [goal]), shortTitle)
        goal.targetValue = 30
        XCTAssertEqual(PactTaskLibrary.displayTitle(for: goal, in: [goal]), shortTitle)
        XCTAssertEqual(goal.title, libraryTask.title)
        XCTAssertEqual(goal.targetValue, 30)
        XCTAssertEqual(PactTaskLibrary.task(id: "move.workout").toDraft().title, libraryTask.title)
    }

    // MARK: - Keepsake finishing (fixed clock, no production photo I/O)

    func testPhotoAlbumEmptyAndMissingFiles() throws {
        let cal = nyCalendar
        let now = try XCTUnwrap(PactCalendarEngine.date(from: "2026-06-14", calendar: cal))
        let pact = SamplePactData.createDay14SamplePact(now: now, calendar: cal)
        let snapshot = PactCalendarEngine.buildSnapshot(pact: pact, now: now, calendar: cal)
        let empty = PactPhotoAlbumBuilder.items(for: pact, snapshot: snapshot) { _ in
            XCTFail("An empty album must not look up any file")
            return false
        }
        XCTAssertTrue(empty.isEmpty)
        let log = try XCTUnwrap(pact.dayLog(for: "2026-06-12"))
        log.photoFilename = "  missing.jpg  "
        pact.dayLog(for: "2026-06-11")?.photoFilename = " \n "
        var lookedUp: [String] = []
        let items = PactPhotoAlbumBuilder.items(for: pact, snapshot: snapshot) {
            lookedUp.append($0)
            return false
        }
        XCTAssertEqual(lookedUp, ["missing.jpg"])
        let item = try XCTUnwrap(items.first)
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(item.dateKey, "2026-06-12")
        XCTAssertEqual(item.dayNumber, 12)
        XCTAssertEqual(item.cell.dateKey, item.dateKey)
        XCTAssertTrue(item.isMissingFile)
    }

    func testPhotoAlbumNewestFirstAndLatestDuplicateWins() throws {
        let cal = nyCalendar
        let now = try XCTUnwrap(PactCalendarEngine.date(from: "2026-06-14", calendar: cal))
        let pact = SamplePactData.createDay14SamplePact(now: now, calendar: cal)
        for day in [7, 10, 12] {
            let key = String(format: "2026-06-%02d", day)
            let log = try XCTUnwrap(pact.dayLog(for: key))
            log.photoFilename = "day-\(day).jpg"
            log.updatedAt = now
        }
        pact.dayLogs.append(PactDayLog(dateKey: "2026-06-10", photoFilename: "old.jpg",
                                      updatedAt: now.addingTimeInterval(-1), pact: pact))
        let snapshot = PactCalendarEngine.buildSnapshot(pact: pact, now: now, calendar: cal)
        let items = PactPhotoAlbumBuilder.items(for: pact, snapshot: snapshot) { $0 != "day-10.jpg" }
        XCTAssertEqual(items.map(\.dateKey), ["2026-06-12", "2026-06-10", "2026-06-07"])
        XCTAssertEqual(items.map(\.filename), ["day-12.jpg", "day-10.jpg", "day-7.jpg"])
        XCTAssertEqual(items.map(\.isMissingFile), [false, true, false])
        XCTAssertEqual(items.map(\.cell.dayNumber), [12, 10, 7])
    }

    @MainActor
    func testPhotoStorageIsolatedRoundTripAndInvalidFiles() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("Pact75Tests-\(UUID().uuidString)", isDirectory: true)
        let first = root.appendingPathComponent("first", isDirectory: true)
        let second = root.appendingPathComponent("second", isDirectory: true)
        PactPhotoStore.setStorageOverride(first)
        defer {
            // Restore routing only; never invoke photo I/O after removing the override.
            PactPhotoStore.setStorageOverride(nil)
            try? FileManager.default.removeItem(at: root)
        }
        XCTAssertTrue(PactPhotoStore.isUsingIsolatedStorage)
        let image = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        let data = try XCTUnwrap(image.pngData())
        let filename = try XCTUnwrap(PactPhotoStore.saveImageData(data, for: "2026-06-14"))
        XCTAssertTrue(FileManager.default.fileExists(atPath: first.appendingPathComponent(filename).path))
        XCTAssertTrue(PactPhotoStore.imageExists(named: filename))
        XCTAssertNotNil(PactPhotoStore.loadImage(named: filename))
        let maxPixelSize = 4
        let loadedThumbnail = await PactPhotoStore.loadThumbnail(named: filename, maxPixelSize: maxPixelSize)
        let thumbnail = try XCTUnwrap(loadedThumbnail)
        let thumbnailPixels = try XCTUnwrap(thumbnail.cgImage)
        XCTAssertGreaterThan(thumbnailPixels.width, 0)
        XCTAssertGreaterThan(thumbnailPixels.height, 0)
        XCTAssertLessThanOrEqual(thumbnailPixels.width, maxPixelSize)
        XCTAssertLessThanOrEqual(thumbnailPixels.height, maxPixelSize)
        XCTAssertNil(PactPhotoStore.saveImageData(Data("invalid".utf8), for: "2026-06-14"))
        try Data("invalid".utf8).write(to: first.appendingPathComponent("corrupt.jpg"))
        XCTAssertTrue(FileManager.default.fileExists(atPath: first.appendingPathComponent("corrupt.jpg").path))
        XCTAssertTrue(PactPhotoStore.imageExists(named: "corrupt.jpg"))
        XCTAssertNil(PactPhotoStore.loadImage(named: "corrupt.jpg"))
        let corruptThumbnail = await PactPhotoStore.loadThumbnail(named: "corrupt.jpg", maxPixelSize: maxPixelSize)
        XCTAssertNil(corruptThumbnail)
        for invalid in ["", "..", "../\(filename)", "folder/image.jpg", "folder\\image.jpg"] {
            XCTAssertFalse(PactPhotoStore.imageExists(named: invalid))
            XCTAssertNil(PactPhotoStore.loadImage(named: invalid))
            PactPhotoStore.deleteImage(named: invalid)
        }
        // Same filename in another injected directory must not resolve or delete the first file.
        PactPhotoStore.setStorageOverride(second)
        XCTAssertFalse(PactPhotoStore.imageExists(named: filename))
        XCTAssertNil(PactPhotoStore.loadImage(named: filename))
        PactPhotoStore.deleteImage(named: filename)
        PactPhotoStore.setStorageOverride(first)
        XCTAssertTrue(PactPhotoStore.imageExists(named: filename))
        PactPhotoStore.deleteImage(named: filename)
        XCTAssertFalse(PactPhotoStore.imageExists(named: filename))
        XCTAssertNil(PactPhotoStore.loadImage(named: filename))
    }

    func testArchiveEligibilityBeforeOnAndAfterFinalDay() throws {
        let cal = nyCalendar
        let pact = Pact(title: "Closing", targetDays: 7, startDateKey: "2026-06-01")
        let goal = PactCommitment(title: "Read", kind: .pages, targetValue: 10, pact: pact)
        pact.commitments = [goal]
        func snapshot(_ date: String) throws -> PactSnapshot {
            PactCalendarEngine.buildSnapshot(pact: pact,
                now: try XCTUnwrap(PactCalendarEngine.date(from: date, calendar: cal)), calendar: cal)
        }
        XCTAssertFalse(try snapshot("2026-05-31").isEligibleToArchive)
        XCTAssertFalse(try snapshot("2026-06-02").canArchive(isActive: true))
        let last = try snapshot("2026-06-07")
        XCTAssertFalse(last.hasElapsed)
        XCTAssertFalse(last.isFinalDaySealed)
        XCTAssertFalse(last.canArchive(isActive: true))
        XCTAssertTrue(try snapshot("2026-06-08").canArchive(isActive: true))
        pact.dayLogs = [PactDayLog(dateKey: "2026-06-07", status: .completed,
                                  progressByCommitmentID: [goal.id.uuidString: 10], pact: pact)]
        let sealed = try snapshot("2026-06-07")
        XCTAssertTrue(sealed.isFinalDaySealed)
        XCTAssertTrue(sealed.canArchive(isActive: true))
        XCTAssertFalse(sealed.canArchive(isActive: false))
    }

    func testPauseExtendsArchiveBoundaryAndArchivedJournalIsReadOnly() throws {
        let cal = nyCalendar
        let pact = Pact(title: "Paused journal", targetDays: 75, startDateKey: "2026-06-01")
        pact.commitments = [PactCommitment(title: "Walk", kind: .check, pact: pact)]
        pact.dayLogs = [PactDayLog(dateKey: "2026-06-02", status: .paused, pact: pact)]
        func snapshot(_ date: String) throws -> PactSnapshot {
            PactCalendarEngine.buildSnapshot(pact: pact,
                now: try XCTUnwrap(PactCalendarEngine.date(from: date, calendar: cal)), calendar: cal)
        }
        let originalEnd = try snapshot("2026-08-14")
        XCTAssertEqual(originalEnd.projectedEndDateKey, "2026-08-15")
        XCTAssertFalse(originalEnd.canArchive(isActive: true))
        XCTAssertFalse(try snapshot("2026-08-15").canArchive(isActive: true))
        let elapsed = try snapshot("2026-08-16")
        XCTAssertTrue(elapsed.canArchive(isActive: true))
        XCTAssertTrue(elapsed.canEditDate(dateKey: "2026-08-15", isPro: true, isSample: false))
        pact.isActive = false
        XCTAssertTrue(pact.isArchived)
        XCTAssertFalse(pact.canAmend(on: "2026-08-16"))
        XCTAssertFalse(elapsed.canArchive(isActive: pact.isActive))
        for pro in [false, true] {
            for sample in [false, true] {
                for date in ["2026-08-15", "2026-08-16"] {
                    XCTAssertFalse(elapsed.canEditDate(dateKey: date, isPro: pro,
                                                      isSample: sample, isActive: pact.isActive))
                }
            }
        }
        XCTAssertEqual(try snapshot("2026-08-16"), elapsed, "Archiving preserves readable history")
        XCTAssertEqual([pact].filter { $0.isActive && !$0.isSample }.count, 0)
    }

    @MainActor
    func testShareZeroSealsCannotExportInEitherLayout() {
        for layout in PactShareCardLayout.allCases {
            for count in [0, -1] {
                let model = PactShareCardModel(sealedCount: count, totalDays: 75, layout: layout, coverIndex: -1)
                XCTAssertEqual(model.sealedCount, 0)
                XCTAssertEqual(model.coverIndex, 0)
                XCTAssertFalse(model.isConsecutiveFromDayOne)
                XCTAssertFalse(model.canExport)
                XCTAssertFalse(model.showsCelebratoryHeartArtwork)
                XCTAssertNil(model.sweetCaptionText)
                XCTAssertEqual(model.headlineText, String(localized: "share.zeroSealHeadline"))
                XCTAssertNil(PactShareCardRenderer.renderImage(for: model))
            }
        }
    }

    func testShareUsesThirteenEarnedSealsAndExcludesPrivateContent() throws {
        let cal = nyCalendar
        let now = try XCTUnwrap(PactCalendarEngine.date(from: "2026-06-14", calendar: cal))
        let pact = SamplePactData.createDay14SamplePact(now: now, calendar: cal)
        let snapshot = PactCalendarEngine.buildSnapshot(pact: pact, now: now, calendar: cal)
        XCTAssertEqual(snapshot.currentDayNumber, 14)
        XCTAssertEqual(snapshot.completedDaysCount, 13)
        XCTAssertEqual(snapshot.cells.count, 75)

        let model = PactShareCardModel(snapshot: snapshot)
        XCTAssertEqual(model.layout, .sweetPromise)
        XCTAssertEqual(model.sealedCount, 13)
        XCTAssertEqual(model.totalDays, 75)
        XCTAssertTrue(model.isConsecutiveFromDayOne)
        XCTAssertTrue(model.canExport)
        XCTAssertTrue(model.showsCelebratoryHeartArtwork)
        XCTAssertEqual(
            model.headlineText,
            String(format: String(localized: "share.sweet.consecutiveHeadlineFormat"), 13, 75)
        )
        XCTAssertNotEqual(model.sweetCaptionText, String(localized: "share.sweet.caption.twoWeeks"))
        XCTAssertEqual(model.sweetCaptionText, String(localized: "share.sweet.caption.steady"))

        // Retain Postcard and Sea blue headlines intact.
        for legacyLayout in [PactShareCardLayout.postcard, .seaBlue] {
            let legacy = PactShareCardModel(snapshot: snapshot, layout: legacyLayout)
            XCTAssertEqual(legacy.headlineText, String(format: String(localized: "share.daysSealedFormat"), 13))
            XCTAssertNil(legacy.sweetCaptionText)
            XCTAssertFalse(legacy.showsCelebratoryHeartArtwork)
        }

        pact.title = "PRIVATE TITLE"
        pact.displayName = "PRIVATE NAME"
        pact.letterToDay75 = "PRIVATE LETTER"
        pact.whyNote = "PRIVATE WHY"
        pact.signatureData = Data("PRIVATE SIGNATURE".utf8)
        pact.dayLogs.first?.note = "PRIVATE NOTE"
        pact.dayLogs.first?.photoFilename = "PRIVATE PHOTO.jpg"
        let changed = PactCalendarEngine.buildSnapshot(pact: pact, now: now, calendar: cal)
        XCTAssertEqual(PactShareCardModel(snapshot: changed), model)
        XCTAssertEqual(
            Set(Mirror(reflecting: model).children.compactMap(\.label)),
            Set(["sealedCount", "totalDays", "isConsecutiveFromDayOne", "layout", "coverIndex"])
        )
    }

    func testShareSweetPromiseProgressDurationsGapsAndAssets() throws {
        let cal = nyCalendar
        let startKey = "2026-06-01"

        func makePact(
            targetDays: Int,
            completedDayNumbers: [Int],
            pausedDayNumbers: [Int] = [],
            todayOffset: Int
        ) throws -> PactSnapshot {
            let pact = Pact(title: "Private Pact \(targetDays)", targetDays: targetDays, startDateKey: startKey)
            let goal = PactCommitment(title: "Read", kind: .pages, targetValue: 10, pact: pact)
            pact.commitments = [goal]
            var logs: [PactDayLog] = completedDayNumbers.map { day in
                let key = PactCalendarEngine.addingDays(day - 1, to: startKey, calendar: cal)
                return PactDayLog(
                    dateKey: key,
                    status: .completed,
                    progressByCommitmentID: [goal.id.uuidString: 10],
                    note: "Private note day \(day)",
                    photoFilename: "private-\(day).jpg",
                    pact: pact
                )
            }
            logs.append(contentsOf: pausedDayNumbers.map { day in
                let key = PactCalendarEngine.addingDays(day - 1, to: startKey, calendar: cal)
                return PactDayLog(
                    dateKey: key,
                    status: .paused,
                    progressByCommitmentID: [:],
                    note: "Private pause reason day \(day)",
                    pact: pact
                )
            })
            pact.dayLogs = logs
            let todayKey = PactCalendarEngine.addingDays(todayOffset, to: startKey, calendar: cal)
            let now = try XCTUnwrap(PactCalendarEngine.date(from: todayKey, calendar: cal))
            return PactCalendarEngine.buildSnapshot(pact: pact, now: now, calendar: cal)
        }

        // All real pact durations (30 / 60 / 75 / 90) use snapshot.cells.count and show two-weeks caption on full first 14.
        for duration in [30, 60, 75, 90] {
            let snap14 = try makePact(targetDays: duration, completedDayNumbers: Array(1...14), todayOffset: 13)
            XCTAssertEqual(snap14.cells.count, duration)
            let model14 = PactShareCardModel(snapshot: snap14)
            XCTAssertEqual(model14.sealedCount, 14)
            XCTAssertEqual(model14.totalDays, duration)
            XCTAssertTrue(model14.isConsecutiveFromDayOne)
            XCTAssertEqual(
                model14.headlineText,
                String(format: String(localized: "share.sweet.consecutiveHeadlineFormat"), 14, duration)
            )
            XCTAssertEqual(model14.sweetCaptionText, String(localized: "share.sweet.caption.twoWeeks"))

            // Full pact completion wins over numeric milestones (including 30/30).
            let snapDone = try makePact(
                targetDays: duration,
                completedDayNumbers: Array(1...duration),
                todayOffset: duration - 1
            )
            let modelDone = PactShareCardModel(snapshot: snapDone)
            XCTAssertEqual(modelDone.sealedCount, duration)
            XCTAssertEqual(modelDone.totalDays, duration)
            XCTAssertTrue(modelDone.isConsecutiveFromDayOne)
            XCTAssertEqual(modelDone.sweetCaptionText, String(localized: "share.sweet.caption.complete"))
        }

        // Gap at Day 2: 14 seals earned across 15 days must NOT show "Day 14 / 75" or "Two weeks".
        let gapped14 = try makePact(
            targetDays: 75,
            completedDayNumbers: [1] + Array(3...15),
            todayOffset: 14
        )
        let gappedModel = PactShareCardModel(snapshot: gapped14)
        XCTAssertEqual(gappedModel.sealedCount, 14)
        XCTAssertEqual(gappedModel.totalDays, 75)
        XCTAssertFalse(gappedModel.isConsecutiveFromDayOne)
        XCTAssertEqual(
            gappedModel.headlineText,
            String(format: String(localized: "share.sweet.sealsFractionFormat"), 14, 75)
        )
        XCTAssertEqual(
            gappedModel.sweetCaptionText,
            String(format: String(localized: "share.sweet.caption.sealsEarnedFormat"), 14)
        )
        XCTAssertNotEqual(gappedModel.sweetCaptionText, String(localized: "share.sweet.caption.twoWeeks"))

        // Gap at Day 1 (Days 2..15 sealed): 14 earned is NOT consecutive from day 1.
        let missedDayOne = try makePact(
            targetDays: 75,
            completedDayNumbers: Array(2...15),
            todayOffset: 14
        )
        let missedDayOneModel = PactShareCardModel(snapshot: missedDayOne)
        XCTAssertFalse(missedDayOneModel.isConsecutiveFromDayOne)
        XCTAssertEqual(
            missedDayOneModel.headlineText,
            String(format: String(localized: "share.sweet.sealsFractionFormat"), 14, 75)
        )
        XCTAssertEqual(
            missedDayOneModel.sweetCaptionText,
            String(format: String(localized: "share.sweet.caption.sealsEarnedFormat"), 14)
        )

        // Paused day mid-pact (14 earned seals across 15 calendar days, calendar day 8 paused):
        // PactCalendarEngine skips paused dates in cells so dayNumber is 1..14, yet calendar days are NOT contiguous.
        let pausedMid14 = try makePact(
            targetDays: 75,
            completedDayNumbers: Array(1...7) + Array(9...15),
            pausedDayNumbers: [8],
            todayOffset: 14
        )
        XCTAssertEqual(pausedMid14.completedDaysCount, 14)
        XCTAssertEqual(pausedMid14.pausedDaysCount, 1)
        XCTAssertEqual(pausedMid14.cells.prefix(14).map(\.dayNumber), Array(1...14))
        let pausedMidModel = PactShareCardModel(snapshot: pausedMid14)
        XCTAssertEqual(pausedMidModel.sealedCount, 14)
        XCTAssertEqual(pausedMidModel.totalDays, 75)
        XCTAssertFalse(pausedMidModel.isConsecutiveFromDayOne)
        XCTAssertTrue(pausedMidModel.canExport)
        XCTAssertTrue(pausedMidModel.showsCelebratoryHeartArtwork)
        XCTAssertEqual(
            pausedMidModel.headlineText,
            String(format: String(localized: "share.sweet.sealsFractionFormat"), 14, 75)
        )
        XCTAssertEqual(
            pausedMidModel.sweetCaptionText,
            String(format: String(localized: "share.sweet.caption.sealsEarnedFormat"), 14)
        )
        XCTAssertNotEqual(pausedMidModel.sweetCaptionText, String(localized: "share.sweet.caption.twoWeeks"))
        XCTAssertFalse((pausedMidModel.sweetCaptionText ?? "").localizedCaseInsensitiveContains("pause"))

        // Paused on Day 1 (14 earned seals across 15 calendar days, calendar day 1 paused):
        // Also fails contiguous calendar-day check and uses neutral fraction + seals-earned caption.
        let pausedDayOne14 = try makePact(
            targetDays: 75,
            completedDayNumbers: Array(2...15),
            pausedDayNumbers: [1],
            todayOffset: 14
        )
        XCTAssertEqual(pausedDayOne14.completedDaysCount, 14)
        XCTAssertEqual(pausedDayOne14.pausedDaysCount, 1)
        let pausedDayOneModel = PactShareCardModel(snapshot: pausedDayOne14)
        XCTAssertFalse(pausedDayOneModel.isConsecutiveFromDayOne)
        XCTAssertEqual(
            pausedDayOneModel.headlineText,
            String(format: String(localized: "share.sweet.sealsFractionFormat"), 14, 75)
        )
        XCTAssertEqual(
            pausedDayOneModel.sweetCaptionText,
            String(format: String(localized: "share.sweet.caption.sealsEarnedFormat"), 14)
        )
        XCTAssertNotEqual(pausedDayOneModel.sweetCaptionText, String(localized: "share.sweet.caption.twoWeeks"))

        // Gap with 1 earned (Day 1 missed, Day 2 sealed) uses singular seals-earned caption.
        let singleGap = try makePact(targetDays: 75, completedDayNumbers: [2], todayOffset: 1)
        let singleGapModel = PactShareCardModel(snapshot: singleGap)
        XCTAssertFalse(singleGapModel.isConsecutiveFromDayOne)
        XCTAssertEqual(
            singleGapModel.headlineText,
            String(format: String(localized: "share.sweet.sealsFractionFormat"), 1, 75)
        )
        XCTAssertEqual(singleGapModel.sweetCaptionText, String(localized: "share.sweet.caption.sealsEarnedOne"))

        // Zero earned seals from a real snapshot suppresses export and celebratory heart art.
        let zeroSnap = try makePact(targetDays: 30, completedDayNumbers: [], todayOffset: 0)
        let zeroModel = PactShareCardModel(snapshot: zeroSnap)
        XCTAssertEqual(zeroModel.sealedCount, 0)
        XCTAssertEqual(zeroModel.totalDays, 30)
        XCTAssertFalse(zeroModel.canExport)
        XCTAssertFalse(zeroModel.showsCelebratoryHeartArtwork)
        XCTAssertNil(zeroModel.sweetCaptionText)

        // Verify bundled SweetPromisePaper background asset is present at exact 1080x1350 pixels.
        let sweetPaper = try XCTUnwrap(UIImage(named: "SweetPromisePaper"))
        let sweetPixels = try XCTUnwrap(sweetPaper.cgImage)
        XCTAssertEqual(sweetPixels.width, 1080)
        XCTAssertEqual(sweetPixels.height, 1350)
    }

    @MainActor
    func testShareLayoutsRenderExact1080By1350Pixels() throws {
        XCTAssertEqual(PactShareCardLayout.allCases, [.sweetPromise, .postcard, .seaBlue])
        var rendered: [Data] = []
        for layout in PactShareCardLayout.allCases {
            let model = PactShareCardModel(
                sealedCount: 14,
                totalDays: 75,
                isConsecutiveFromDayOne: true,
                layout: layout,
                coverIndex: 0
            )
            XCTAssertEqual(model.layout, layout)
            switch layout {
            case .sweetPromise:
                XCTAssertEqual(model.artworkName, "SweetPromisePaper")
            case .postcard:
                XCTAssertEqual(model.artworkName, keepsakeCovers[0])
            case .seaBlue:
                XCTAssertEqual(model.artworkName, "JournalSky")
            }
            let image = try XCTUnwrap(PactShareCardRenderer.renderImage(for: model))
            let pixels = try XCTUnwrap(image.cgImage)
            XCTAssertEqual(pixels.width, 1080)
            XCTAssertEqual(pixels.height, 1350)
            XCTAssertEqual(image.scale, 3)
            if layout == .sweetPromise {
                let attachment = XCTAttachment(image: image)
                attachment.name = "SweetPromise14"
                attachment.lifetime = .keepAlways
                add(attachment)
            }
            rendered.append(try XCTUnwrap(image.pngData()))
        }
        XCTAssertEqual(Set(rendered).count, 3, "Each share card layout must render a distinct public image")

        // Preview artwork canvas must match exported PNG identically under nonstandard Dynamic Type settings.
        let sweetModel = PactShareCardModel(
            sealedCount: 14,
            totalDays: 75,
            isConsecutiveFromDayOne: true,
            layout: .sweetPromise,
            coverIndex: 0
        )
        let exportedSweet = rendered[0]
        for dynamicSize in [DynamicTypeSize.xSmall, .accessibility5] {
            let previewRenderer = ImageRenderer(
                content: PactShareCardCanvas(model: sweetModel)
                    .environment(\.dynamicTypeSize, dynamicSize)
            )
            previewRenderer.scale = PactShareCardModel.exportScale
            previewRenderer.proposedSize = ProposedViewSize(PactShareCardModel.logicalSize)
            let previewData = try XCTUnwrap(previewRenderer.uiImage?.pngData())
            XCTAssertEqual(
                previewData,
                exportedSweet,
                "Fixed-format artwork canvas must match exported PNG identically at Dynamic Type \(dynamicSize)"
            )
        }
    }

    // MARK: - 1.3 & 6.3 Trademark Firewall & Zero Diet/Weight Tasks

    func testTrademarkFirewallInTemplatesAndCopy() {
        let forbidden = ["75 hard", "75 soft", "andy frisella"]

        var corpus: [String] = []
        for preset in PactPreset.all {
            corpus.append(preset.title)
            corpus.append(preset.subtitle)
            corpus.append(contentsOf: preset.commitments.map(\.title))
        }
        corpus.append(contentsOf: PactTaskLibrary.allTasks.map(\.title))
        corpus.append(contentsOf: PactPersona.allCases.map(\.title))
        corpus.append(contentsOf: PactPersona.allCases.map(\.tagline))

        let sample = SamplePactData.createDay14SamplePact()
        corpus.append(sample.title)
        corpus.append(contentsOf: sample.commitments.map(\.title))
        corpus.append(contentsOf: sample.dayLogs.map(\.note))

        for locale in ["en", "zh-Hans", "ja", "de", "es"] {
            if let stringsURL = Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: locale),
               let dict = NSDictionary(contentsOf: stringsURL) as? [String: String] {
                corpus.append(contentsOf: dict.values)
            }
        }

        let joined = corpus.joined(separator: "\n").lowercased()
        for term in forbidden {
            XCTAssertFalse(joined.contains(term), "Trademarked term '\(term)' leaked into app templates or strings!")
        }
    }

    func testTaskLibraryZeroDietAndTwentyFiveTasksAcrossFiveCategories() {
        XCTAssertEqual(PactTaskLibrary.allTasks.count, 25)
        XCTAssertEqual(PactTaskCategory.allCases.count, 5)
        for category in PactTaskCategory.allCases {
            XCTAssertEqual(PactTaskLibrary.tasks(in: category).count, 5)
        }

        let forbiddenWellnessTerms = ["calorie", "kcal", "weight", "weigh", "diet", "fasting", "bmi"]
        let joined = PactTaskLibrary.allTasks.map(\.title).joined(separator: " ").lowercased()
        for term in forbiddenWellnessTerms {
            XCTAssertFalse(joined.contains(term), "Forbidden diet/weight term '\(term)' found in task library!")
        }
    }

    // MARK: - 1.4 Deterministic Persona, Templates, Start Date & SwiftData Defaults

    func testDeterministicPersonaMappingAndTemplateGeneration() {
        var loudGym = PactQuizAnswers()
        loudGym.tone = .loudly
        loudGym.movementStyle = "gym"
        XCTAssertEqual(PactTaskLibrary.resolvePersona(answers: loudGym, quitReason: .boredAfterTwoWeeks), .mainCharacter)

        var softMatcha = PactQuizAnswers()
        softMatcha.morningPour = "matcha"
        softMatcha.movementStyle = "pilates"
        softMatcha.memoryStyle = "photo"
        softMatcha.tone = .softly
        XCTAssertEqual(PactTaskLibrary.resolvePersona(answers: softMatcha, quitReason: .boredAfterTwoWeeks), .softRomantic)

        var coffeeBusy = PactQuizAnswers()
        coffeeBusy.morningPour = "coffee"
        coffeeBusy.movementStyle = "gym"
        coffeeBusy.memoryStyle = "tick"
        coffeeBusy.tone = .softly
        XCTAssertEqual(PactTaskLibrary.resolvePersona(answers: coffeeBusy, quitReason: .tooBusy), .steadyGardener)
        XCTAssertEqual(PactTaskLibrary.resolvePersona(answers: coffeeBusy, quitReason: .boredAfterTwoWeeks), .quietAchiever)

        // Templates reflect binary answers (Gym -> move.workout, Morning pages -> mind.morningpages)
        var morningGym = PactQuizAnswers()
        morningGym.movementStyle = "gym"
        morningGym.journalTiming = "morning_pages"
        let hardTasks = PactTaskLibrary.buildCommitments(template: .hard, answers: morningGym)
        XCTAssertEqual(hardTasks.count, 5)
        XCTAssertTrue(hardTasks.contains { $0.title == PactTaskLibrary.task(id: "move.workout").title })
        XCTAssertTrue(hardTasks.contains { $0.title == PactTaskLibrary.task(id: "mind.morningpages").title })
        XCTAssertLessThanOrEqual(hardTasks.count, PactTaskLibrary.maxCommitmentsPerPact)

        let softTasks = PactTaskLibrary.buildCommitments(template: .soft, answers: softMatcha)
        XCTAssertEqual(softTasks.count, 3)
        XCTAssertTrue(softTasks.contains { $0.title == PactTaskLibrary.task(id: "move.pilates").title })
    }

    func testStartDateOptionsResolution() {
        let cal = nyCalendar
        // 2026-12-01 is a Tuesday
        let tue = PactCalendarEngine.date(from: "2026-12-01", calendar: cal)!
        XCTAssertEqual(PactStartOption.today.resolveStartDateKey(now: tue, calendar: cal), "2026-12-01")
        XCTAssertEqual(PactStartOption.nextMonday.resolveStartDateKey(now: tue, calendar: cal), "2026-12-07")
        XCTAssertEqual(PactStartOption.janFirst.resolveStartDateKey(now: tue, calendar: cal), "2027-01-01")
    }

    func testSwiftDataDefaultFieldsAndEncouragingQuotes() {
        let legacyStylePact = Pact(title: "Legacy Pact", targetDays: 75, startDateKey: "2026-01-01")
        XCTAssertEqual(legacyStylePact.displayName, "")
        XCTAssertEqual(legacyStylePact.sealColorHex, "#B04459")
        XCTAssertEqual(legacyStylePact.resolvedSealColor, .rose)
        XCTAssertEqual(legacyStylePact.resolvedEmblem, .initial)
        XCTAssertEqual(legacyStylePact.initialLetter, "P")
        XCTAssertTrue(legacyStylePact.photoSlotEnabled)

        // All 8 celebration quotes resolve cleanly without empty strings
        for day in 1...8 {
            let quote = TodayPactView.encouragingQuote(for: day)
            XCTAssertFalse(quote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    // MARK: - 2.1 DST & Timezone-Safe Day Numbering

    func testDeterministicDayNumberingAcrossDSTAndCalendarDays() {
        let cal = nyCalendar
        let startKey = "2026-03-06"
        let pact = Pact(title: "DST Reset", targetDays: 75, startDateKey: startKey)
        pact.commitments = [PactCommitment(title: "Walk", kind: .check, pact: pact)]

        let march06 = PactCalendarEngine.date(from: "2026-03-06", calendar: cal)!
        let march08 = PactCalendarEngine.date(from: "2026-03-08", calendar: cal)!
        let march10 = PactCalendarEngine.date(from: "2026-03-10", calendar: cal)!

        XCTAssertEqual(PactCalendarEngine.buildSnapshot(pact: pact, now: march06, calendar: cal).currentDayNumber, 1)
        XCTAssertEqual(PactCalendarEngine.buildSnapshot(pact: pact, now: march08, calendar: cal).currentDayNumber, 3)
        XCTAssertEqual(PactCalendarEngine.buildSnapshot(pact: pact, now: march10, calendar: cal).currentDayNumber, 5)
        XCTAssertEqual(PactCalendarEngine.calendarDaysBetween("2026-03-07", "2026-03-09", calendar: cal), 2)
    }

    // MARK: - 2.2 Pause Day Shield

    func testPauseDayFreezesDayNumberAndPreservesStreak() {
        let cal = nyCalendar
        let startKey = "2026-01-01"
        let pact = Pact(title: "75-Day Reset", targetDays: 75, startDateKey: startKey)
        let c1 = PactCommitment(title: "Movement", kind: .check, pact: pact)
        pact.commitments = [c1]

        let d1 = PactDayLog(dateKey: "2026-01-01", status: .completed, progressByCommitmentID: [c1.id.uuidString: 1], pact: pact)
        let d2 = PactDayLog(dateKey: "2026-01-02", status: .completed, progressByCommitmentID: [c1.id.uuidString: 1], pact: pact)
        let d3Paused = PactDayLog(dateKey: "2026-01-03", status: .paused, progressByCommitmentID: [:], pact: pact)
        let d4 = PactDayLog(dateKey: "2026-01-04", status: .completed, progressByCommitmentID: [c1.id.uuidString: 1], pact: pact)
        pact.dayLogs = [d1, d2, d3Paused, d4]

        let jan04 = PactCalendarEngine.date(from: "2026-01-04", calendar: cal)!
        let snap = PactCalendarEngine.buildSnapshot(pact: pact, now: jan04, calendar: cal)

        XCTAssertEqual(snap.currentDayNumber, 3)
        XCTAssertEqual(snap.pausedDaysCount, 1)
        XCTAssertEqual(snap.currentStreak, 3)
        XCTAssertEqual(snap.completedDaysCount, 3)

        let expectedEnd = PactCalendarEngine.addingDays(75, to: startKey, calendar: cal)
        XCTAssertEqual(snap.projectedEndDateKey, expectedEnd)
    }

    // MARK: - 2.3 Yesterday Grace Backfill

    func testYesterdayBackfillUpdatesStreakAndGrid() {
        let cal = nyCalendar
        let pact = Pact(title: "30-Day Sprint", targetDays: 30, startDateKey: "2026-01-01")
        let c1 = PactCommitment(title: "Read 10 Pages", kind: .pages, targetValue: 10, stepValue: 5, pact: pact)
        pact.commitments = [c1]

        let day1 = PactDayLog(dateKey: "2026-01-01", status: .completed, progressByCommitmentID: [c1.id.uuidString: 10], pact: pact)
        pact.dayLogs = [day1]

        let jan03 = PactCalendarEngine.date(from: "2026-01-03", calendar: cal)!
        let beforeBackfill = PactCalendarEngine.buildSnapshot(pact: pact, now: jan03, calendar: cal)
        XCTAssertEqual(beforeBackfill.currentStreak, 0)
        XCTAssertEqual(beforeBackfill.cells[1].state, .missed)

        let yesterdayLog = PactDayLog(dateKey: beforeBackfill.yesterdayDateKey, status: .open, progressByCommitmentID: [c1.id.uuidString: 10], pact: pact)
        PactCalendarEngine.syncStatus(for: yesterdayLog, commitments: pact.sortedCommitments)
        pact.dayLogs.append(yesterdayLog)

        let afterBackfill = PactCalendarEngine.buildSnapshot(pact: pact, now: jan03, calendar: cal)
        XCTAssertEqual(afterBackfill.currentStreak, 2)
        XCTAssertEqual(afterBackfill.completedDaysCount, 2)
        XCTAssertEqual(afterBackfill.cells[1].state, .completed)
    }

    // MARK: - 2.4 North Star Metric & Widget Snapshot Codable

    func testNorthStarMetricAndWidgetSnapshotSerialization() throws {
        let cal = nyCalendar
        let now = PactCalendarEngine.date(from: "2026-01-20", calendar: cal)!
        let sample = SamplePactData.createPausedSamplePact(now: now, calendar: cal)
        let snap = PactCalendarEngine.buildSnapshot(pact: sample, now: now, calendar: cal)
        XCTAssertEqual(snap.currentDayNumber, 14)
        XCTAssertEqual(snap.completedDaysCount, 13)
        XCTAssertEqual(snap.pausedDaysCount, 1)
        XCTAssertTrue(snap.northStarAchieved)

        let widget = PactCalendarEngine.makeWidgetSnapshot(pact: sample, now: now, calendar: cal)
        let encoded = try JSONEncoder().encode(widget)
        let decoded = try JSONDecoder().decode(PactWidgetSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, widget)
        XCTAssertEqual(decoded.dayNumber, 14)
        XCTAssertEqual(decoded.completedToday, 3)
        XCTAssertEqual(decoded.totalToday, 5)
    }

    // MARK: - 2.5 Duplicate dateKey Crash Safety (Issue #1.6)

    func testDuplicateDateKeyLogsDoNotCrashSnapshotOrCSV() throws {
        let cal = nyCalendar
        let pact = Pact(title: "Dup Safe", targetDays: 30, startDateKey: "2026-01-01")
        let c1 = PactCommitment(title: "Walk", kind: .check, pact: pact)
        pact.commitments = [c1]

        // Older .paused log superseded by newer .completed log on the exact same dateKey
        let olderPaused = PactDayLog(dateKey: "2026-01-01", status: .paused, progressByCommitmentID: [:], updatedAt: Date(timeIntervalSince1970: 100), pact: pact)
        let newerCompleted = PactDayLog(dateKey: "2026-01-01", status: .completed, progressByCommitmentID: [c1.id.uuidString: 1], updatedAt: Date(timeIntervalSince1970: 200), pact: pact)
        pact.dayLogs = [olderPaused, newerCompleted]

        let now = PactCalendarEngine.date(from: "2026-01-02", calendar: cal)!
        let snap = PactCalendarEngine.buildSnapshot(pact: pact, now: now, calendar: cal)
        XCTAssertEqual(snap.completedDaysCount, 1)
        XCTAssertEqual(snap.pausedDaysCount, 0)
        XCTAssertEqual(snap.currentDayNumber, 2)
        XCTAssertEqual(pact.dayLog(for: "2026-01-01")?.status, .completed)

        let csvURL = try XCTUnwrap(PactCSVExporter.exportURL(pact: pact, now: now, calendar: cal))
        let csv = try String(contentsOf: csvURL, encoding: .utf8)
        XCTAssertTrue(csv.contains("\"2026-01-01\""))
    }

    func testFutureStartDateBlocksPreStartEditing() {
        let cal = nyCalendar
        let pact = Pact(title: "Jan 1 Reset", targetDays: 75, startDateKey: "2027-01-01")
        pact.commitments = [PactCommitment(title: "Walk", kind: .check, pact: pact)]

        let dec20 = PactCalendarEngine.date(from: "2026-12-20", calendar: cal)!
        let snap = PactCalendarEngine.buildSnapshot(pact: pact, now: dec20, calendar: cal)
        XCTAssertTrue(snap.isBeforeStartDate)
        XCTAssertFalse(snap.canEditDate(dateKey: "2026-12-20", isPro: true, isSample: false))
        XCTAssertFalse(snap.canEditDate(dateKey: "2027-01-01", isPro: true, isSample: false))
    }

    // MARK: - 3.1 Hydration oz/mL & Reading Stepper Math

    func testHydrationAndReadingProgressCompletion() {
        let water = PactCommitment(title: "Hydration", kind: .water, targetValue: 64, stepValue: 8)
        let reading = PactCommitment(title: "Read 10 Pages", kind: .pages, targetValue: 10, stepValue: 5)

        XCTAssertEqual(WaterUnit.oz.formatAmount(fromOz: 64), "64 oz")
        let mlStr = WaterUnit.ml.formatAmount(fromOz: 64)
        XCTAssertTrue(mlStr.hasSuffix(" mL"))

        XCTAssertFalse(PactCalendarEngine.isCommitmentComplete(water, progress: 56))
        XCTAssertTrue(PactCalendarEngine.isCommitmentComplete(water, progress: 64))

        let eightMetricPoursOz = WaterUnit.ml.ozValue(fromDisplay: 250) * 8
        XCTAssertTrue(PactCalendarEngine.isCommitmentComplete(water, progress: eightMetricPoursOz))

        XCTAssertFalse(PactCalendarEngine.isCommitmentComplete(reading, progress: 5))
        XCTAssertTrue(PactCalendarEngine.isCommitmentComplete(reading, progress: 10))
    }

    // MARK: - 3.4 & 4.2 Free Day 7 Cap + Journey Editable Window Guard (Issue #1.1)

    func testFreeDaySevenGatePreservesHistoryAndGatesDayEight() {
        let cal = nyCalendar
        let pact = Pact(title: "75-Day Reset", targetDays: 75, startDateKey: "2026-01-01")
        pact.commitments = [PactCommitment(title: "Walk", kind: .check, pact: pact)]

        let jan07 = PactCalendarEngine.date(from: "2026-01-07", calendar: cal)!
        let snapDay7 = PactCalendarEngine.buildSnapshot(pact: pact, now: jan07, calendar: cal)
        XCTAssertEqual(snapDay7.currentDayNumber, 7)
        XCTAssertFalse(snapDay7.requiresProToLog(dateKey: "2026-01-07", isPro: false))

        let jan08 = PactCalendarEngine.date(from: "2026-01-08", calendar: cal)!
        let snapDay8 = PactCalendarEngine.buildSnapshot(pact: pact, now: jan08, calendar: cal)
        XCTAssertEqual(snapDay8.currentDayNumber, 8)
        XCTAssertFalse(snapDay8.requiresProToLog(dateKey: "2026-01-07", isPro: false))
        XCTAssertTrue(snapDay8.requiresProToLog(dateKey: "2026-01-08", isPro: false))
        XCTAssertFalse(snapDay8.requiresProToLog(dateKey: "2026-01-08", isPro: true))
    }

    func testJourneyDayEightPaywallAndEditableWindowGuard() {
        let cal = nyCalendar
        let pact = Pact(title: "75-Day Reset", targetDays: 75, startDateKey: "2026-01-01")
        pact.commitments = [PactCommitment(title: "Walk", kind: .check, pact: pact)]

        // On Day 10 (Jan 10):
        let jan10 = PactCalendarEngine.date(from: "2026-01-10", calendar: cal)!
        let snap = PactCalendarEngine.buildSnapshot(pact: pact, now: jan10, calendar: cal)

        // Free user CANNOT edit Day 10 (today) or Day 9 (yesterday) because both are > Day 7
        XCTAssertFalse(snap.canEditDate(dateKey: "2026-01-10", isPro: false, isSample: false))
        XCTAssertFalse(snap.canEditDate(dateKey: "2026-01-09", isPro: false, isSample: false))
        // Even Pro user CANNOT edit 2+ days ago (Jan 8) or future (Jan 11) — strictly Today & Yesterday only!
        XCTAssertFalse(snap.canEditDate(dateKey: "2026-01-08", isPro: true, isSample: false))
        XCTAssertFalse(snap.canEditDate(dateKey: "2026-01-11", isPro: true, isSample: false))
        // Pro user CAN edit Today (Jan 10) and Yesterday (Jan 9)
        XCTAssertTrue(snap.canEditDate(dateKey: "2026-01-10", isPro: true, isSample: false))
        XCTAssertTrue(snap.canEditDate(dateKey: "2026-01-09", isPro: true, isSample: false))
        // Sample pact remains editable on Today/Yesterday for App Review 2.1, still read-only on older dates
        XCTAssertTrue(snap.canEditDate(dateKey: "2026-01-10", isPro: false, isSample: true))
        XCTAssertFalse(snap.canEditDate(dateKey: "2026-01-05", isPro: false, isSample: true))
    }

    // MARK: - 5.4 CSV Export Integrity

    func testCSVExporterHeaderAndRows() throws {
        let cal = nyCalendar
        let now = PactCalendarEngine.date(from: "2026-01-20", calendar: cal)!
        let sample = SamplePactData.createPausedSamplePact(now: now, calendar: cal)
        let url = try XCTUnwrap(PactCSVExporter.exportURL(pact: sample, now: now, calendar: cal))
        let csv = try String(contentsOf: url, encoding: .utf8)
        let lines = csv.split(separator: "\n")

        XCTAssertEqual(lines.first, "Date,DayNumber,Status,CompletedTasks,TotalTasks")
        XCTAssertEqual(lines.count, 16)
        XCTAssertTrue(csv.contains("\"paused\""))
        XCTAssertTrue(csv.contains("\"completed\""))
    }

    // MARK: - 6.2 Telemetry Privacy & QA Suppression

    func testTelemetryPayloadPrivacyAndQASuppression() {
        XCTAssertTrue(PactTelemetry.isSuppressedForTesting)
        let payload = PactTelemetry.buildPayload(
            event: "north_star_day7",
            properties: ["target_days": 75],
            distinctID: "anon-test-id",
            apiKey: "phc_test"
        )
        XCTAssertEqual(payload["event"] as? String, "north_star_day7")
        XCTAssertEqual(payload["distinct_id"] as? String, "anon-test-id")
        let props = payload["properties"] as? [String: Any]
        XCTAssertEqual(props?["$process_person_profile"] as? Bool, false)
        XCTAssertEqual(props?["target_days"] as? Int, 75)
    }

    // MARK: - 7.1 Avoid Task Default-Kept & Upcoming Day Safety (T3Types)

    func testAvoidTaskDefaultKeptAndUpcomingSafety() {
        let cal = nyCalendar
        let pact = Pact(title: "Calm Digital", targetDays: 30, startDateKey: "2026-01-01")
        let avoid = PactCommitment(title: "No phone last hour", kind: .avoid, targetValue: 1, stepValue: 1, pact: pact)
        pact.commitments = [avoid]

        // Default progress 0 = kept; progress 1 = slipped
        XCTAssertTrue(PactCalendarEngine.isCommitmentComplete(avoid, progress: 0))
        XCTAssertFalse(PactCalendarEngine.isCommitmentComplete(avoid, progress: 1))

        // Unlogged future days must NEVER be falsely marked completed!
        let jan01 = PactCalendarEngine.date(from: "2026-01-01", calendar: cal)!
        let snap = PactCalendarEngine.buildSnapshot(pact: pact, now: jan01, calendar: cal)
        XCTAssertEqual(snap.completedDaysCount, 0)
        XCTAssertEqual(snap.cells[0].state, .todayOpen)
        XCTAssertEqual(snap.cells[1].state, .upcoming)
    }

    // MARK: - 7.2 Weekly Amendment Cooldown (T4Amend)

    func testJuneJournalMatchesWeeklyAndDailyViews() throws {
        let cal = nyCalendar
        let now = try XCTUnwrap(PactCalendarEngine.date(from: "2026-06-14", calendar: cal))
        let pact = SamplePactData.createDay14SamplePact(now: now, calendar: cal)
        let snap = PactCalendarEngine.buildSnapshot(pact: pact, now: now, calendar: cal)
        XCTAssertEqual(snap.cells.prefix(7).filter { $0.state == .completed }.count, 7)
        XCTAssertEqual(snap.cells[13].state, .todayOpen)
        XCTAssertEqual(snap.cells[13].completedCommitments, 1)
        XCTAssertEqual(snap.cells[13].totalCommitments, 3)
        let book = try XCTUnwrap(pact.commitments.first { $0.kind == .pages })
        let sum = snap.cells.prefix(7).reduce(0.0) { $0 + (pact.dayLog(for: $1.dateKey)?.value(for: book.id) ?? 0) }
        XCTAssertEqual(sum, 76)
        XCTAssertEqual(pact.nextAmendmentKey, "2026-06-15")
        XCTAssertEqual(snap.projectedEndDateKey, "2026-08-14")
        pact.dayLog(for: snap.todayDateKey)?.status = .paused
        XCTAssertEqual(PactCalendarEngine.buildSnapshot(pact: pact, now: now, calendar: cal).projectedEndDateKey, "2026-08-15")
    }

    func testOnlyNewDatesUseAnAmendedTarget() throws {
        let pact = SamplePactData.createDay14SamplePact()
        let walk = try XCTUnwrap(pact.sortedCommitments.first)
        walk.kind = .minutes
        walk.targetValue = 15
        var amendment = PactAmendmentRecord(amendmentNumber: 1, effectiveDateKey: "2026-06-09",
            effectiveDayNumber: 9, reason: "", summary: "")
        amendment.previousGoals = [PactCommitmentDraft(id: walk.id, title: "Walk", kind: .minutes, targetValue: 20)]
        pact.amendments = [amendment]
        pact.lastAmendedDateKey = "2026-06-08"
        XCTAssertEqual(pact.goalsByDate()("2026-06-08").first?.targetValue, 20)
        XCTAssertEqual(pact.goalsByDate()("2026-06-09").first?.targetValue, 15)
        XCTAssertEqual(pact.nextAmendmentKey, "2026-06-15")
        XCTAssertFalse(pact.canAmend(on: "2026-06-14"))
        XCTAssertTrue(pact.canAmend(on: "2026-06-15"))
        pact.dayLogs.first?.note = "Never in CSV"
        let url = try XCTUnwrap(PactCSVExporter.exportURL(pact: pact))
        XCTAssertFalse(try String(contentsOf: url, encoding: .utf8).contains("Never in CSV"))
    }

    func testPactWeeklyAmendmentGuard() {
        let pact = Pact(title: "Soft Reset", targetDays: 75, startDateKey: "2026-01-01")
        XCTAssertTrue(pact.canAmend(on: "2026-01-05"))

        pact.lastAmendedDateKey = "2026-01-05"
        XCTAssertFalse(pact.canAmend(on: "2026-01-05"))
        XCTAssertFalse(pact.canAmend(on: "2026-01-11"))
        XCTAssertTrue(pact.canAmend(on: "2026-01-12"))
    }

    // MARK: - 7.3 Five-Locale Bundle & Bundled OFL Fonts Registration

    func testFiveLocalesAndBundledFontsPresent() {
        for locale in ["en", "zh-Hans", "ja", "de", "es"] {
            let url = Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: locale)
            XCTAssertNotNil(url, "Missing Localizable.strings for locale \(locale)")
        }

        let appFonts = Bundle.main.object(forInfoDictionaryKey: "UIAppFonts") as? [String] ?? []
        let requiredFonts = [
            "Fraunces-700.ttf",
            "Caveat-700.ttf",
            "Inter-600.ttf",
            "ZCOOLXiaoWei-Regular.ttf",
            "LXGWWenKaiLite-Medium.ttf"
        ]
        for fontFile in requiredFonts {
            XCTAssertTrue(appFonts.contains(fontFile), "Missing UIAppFonts entry for \(fontFile)")
            let stem = (fontFile as NSString).deletingPathExtension
            XCTAssertNotNil(Bundle.main.url(forResource: stem, withExtension: "ttf"), "Missing bundled font file \(fontFile)")
        }

        // Verify CoreText runtime registration for both bundled CJK OFL fonts
        XCTAssertNotNil(UIFont(name: "ZCOOLXiaoWei-Regular", size: 16), "ZCOOLXiaoWei-Regular failed to register with UIFont")
        XCTAssertNotNil(UIFont(name: "LXGWWenKaiLite-Medium", size: 16), "LXGWWenKaiLite-Medium failed to register with UIFont")

        // Verify all 25 library tasks & sample tasks resolve cleanly (never falling back to raw key names)
        for task in PactTaskLibrary.allTasks {
            XCTAssertFalse(task.title.hasPrefix("task."), "Unresolved task localization key: \(task.title)")
        }
        let sample = SamplePactData.createDay14SamplePact()
        XCTAssertFalse(sample.title.hasPrefix("sample."), "Unresolved sample pact title key")
        for c in sample.commitments {
            XCTAssertFalse(c.title.hasPrefix("sample."), "Unresolved sample commitment key: \(c.title)")
        }
    }

    // MARK: - 7.4 Core Haptics 10-File AHAP Bundle & Pattern Parsing (Issue #6)

    func testAllTenAHAPFilesBundledAndParseWithCoreHaptics() throws {
        XCTAssertEqual(PactHapticCue.allCases.count, 10)
        let timedCues: Set<PactHapticCue> = [.holdToSeal, .pactSealed, .daySealDrop, .pauseShield, .letterSeal, .letterOpen]
        for cue in PactHapticCue.allCases {
            let url = try XCTUnwrap(cue.bundleURL(in: .main), "Missing bundled AHAP file: \(cue.rawValue).ahap")
            let pattern = try CHHapticPattern(contentsOf: url)
            let exported = try pattern.exportDictionary()
            XCTAssertNotNil(exported[CHHapticPattern.Key.pattern], "AHAP \(cue.rawValue) missing Pattern payload")
            if timedCues.contains(cue) {
                XCTAssertGreaterThan(pattern.duration, 0, "Timed AHAP \(cue.rawValue) should have positive duration")
            } else {
                XCTAssertGreaterThanOrEqual(pattern.duration, 0)
            }

            // Guard against HapticIntensityControl curves holding 0.0 and silencing later transient events
            let rawData = try Data(contentsOf: url)
            if let root = try JSONSerialization.jsonObject(with: rawData) as? [String: Any],
               let entries = root["Pattern"] as? [[String: Any]] {
                let latestTransient = entries.compactMap { entry -> Double? in
                    guard let ev = entry["Event"] as? [String: Any],
                          (ev["EventType"] as? String) == "HapticTransient",
                          let t = ev["Time"] as? Double else { return nil }
                    return t
                }.max() ?? -1

                for entry in entries {
                    guard let curve = entry["ParameterCurve"] as? [String: Any],
                          (curve["ParameterID"] as? String) == "HapticIntensityControl",
                          let startT = curve["Time"] as? Double,
                          let pts = curve["ParameterCurveControlPoints"] as? [[String: Any]],
                          let lastPt = pts.last,
                          let relEnd = lastPt["Time"] as? Double,
                          let endVal = lastPt["ParameterValue"] as? Double else { continue }
                    if latestTransient > startT + relEnd {
                        XCTAssertGreaterThan(endVal, 0.5, "AHAP \(cue.rawValue) leaves HapticIntensityControl at \(endVal) before transient at \(latestTransient)s")
                    }
                }
            }
        }
    }
}

private extension SamplePactData {
    static func createPausedSamplePact(now: Date = Date(), calendar: Calendar = .current) -> Pact {
        let todayKey = PactCalendarEngine.dateKey(from: now, calendar: calendar)
        // 13 completed days + 1 paused day = 14 calendar days elapsed before today -> today is Day 14!
        let startKey = PactCalendarEngine.addingDays(-14, to: todayKey, calendar: calendar)

        let pact = Pact(
            title: String(localized: "sample.pact.title"),
            targetDays: 75,
            startDateKey: startKey,
            isActive: true,
            isSample: true,
            displayName: String(localized: "onboarding.name.defaultPreview"),
            persona: PactPersona.softRomantic.rawValue,
            sealColorHex: PactSealColor.rose.rawValue,
            sealEmblem: PactSealEmblem.initial.rawValue,
            whyNote: String(localized: "today.defaultWhyQuote"),
            letterToDay75: String(localized: "sample.pact.letter"),
            letterOpenDateKey: PactCalendarEngine.addingDays(75, to: startKey, calendar: calendar)
        )

        let c1 = PactCommitment(title: String(localized: "sample.task.movement"), kind: .check, targetValue: 1, stepValue: 1, symbolName: "figure.walk", sortOrder: 0, pact: pact)
        let c2 = PactCommitment(title: String(localized: "sample.task.water"), kind: .water, targetValue: 64, stepValue: 8, symbolName: "drop.fill", sortOrder: 1, pact: pact)
        let c3 = PactCommitment(title: String(localized: "sample.task.read"), kind: .pages, targetValue: 10, stepValue: 5, symbolName: "book.closed.fill", sortOrder: 2, pact: pact)
        let c4 = PactCommitment(title: String(localized: "sample.task.freshAir"), kind: .minutes, targetValue: 30, stepValue: 15, symbolName: "sun.max.fill", sortOrder: 3, pact: pact)
        let c5 = PactCommitment(title: String(localized: "sample.task.reflection"), kind: .check, targetValue: 1, stepValue: 1, symbolName: "pencil.and.outline", sortOrder: 4, pact: pact)
        pact.commitments = [c1, c2, c3, c4, c5]

        let sampleNotes: [Int: String] = [
            0: String(localized: "sample.note.day1"),
            3: String(localized: "sample.note.day4"),
            7: String(localized: "sample.note.day8"),
            12: String(localized: "sample.note.day13")
        ]

        var logs: [PactDayLog] = []
        for offset in 0..<14 {
            let dk = PactCalendarEngine.addingDays(offset, to: startKey, calendar: calendar)
            if offset == 7 {
                let paused = PactDayLog(
                    dateKey: dk,
                    status: .paused,
                    progressByCommitmentID: [:],
                    note: sampleNotes[offset] ?? "",
                    pact: pact
                )
                logs.append(paused)
            } else {
                let fullProgress: [String: Double] = [
                    c1.id.uuidString: 1,
                    c2.id.uuidString: 64,
                    c3.id.uuidString: 10,
                    c4.id.uuidString: 30,
                    c5.id.uuidString: 1
                ]
                logs.append(
                    PactDayLog(
                        dateKey: dk,
                        status: .completed,
                        progressByCommitmentID: fullProgress,
                        note: sampleNotes[offset] ?? "",
                        pact: pact
                    )
                )
            }
        }

        // Today (Day 14): 3 of 5 completed so tapping the final 2 triggers the live Wax Seal celebration!
        let todayPartial: [String: Double] = [
            c1.id.uuidString: 1,
            c2.id.uuidString: 48,
            c3.id.uuidString: 10,
            c4.id.uuidString: 30,
            c5.id.uuidString: 0
        ]
        logs.append(
            PactDayLog(
                dateKey: todayKey,
                status: .open,
                progressByCommitmentID: todayPartial,
                note: "",
                pact: pact
            )
        )

        pact.dayLogs = logs
        return pact
    }
}
