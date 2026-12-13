import Foundation
import SwiftData

enum WaterUnit: String, CaseIterable, Identifiable, Codable {
    case oz
    case ml

    var id: String { rawValue }

    var label: String {
        self == .oz ? "oz" : "mL"
    }

    var quickStep: Double {
        self == .oz ? 8 : 250
    }

    var defaultDailyTarget: Double {
        self == .oz ? 64 : 2000
    }

    /// Convert stored fluid ounces to display unit.
    func displayValue(fromOz oz: Double) -> Double {
        self == .oz ? oz : (oz * 29.5735)
    }

    /// Convert display unit value back to stored fluid ounces.
    func ozValue(fromDisplay value: Double) -> Double {
        self == .oz ? value : (value / 29.5735)
    }

    func formatAmount(fromOz oz: Double) -> String {
        let val = Int(displayValue(fromOz: oz).rounded())
        return "\(val) \(label)"
    }
}

enum PactVisualTheme: String, CaseIterable, Identifiable, Codable {
    case editorial
    case softGirl

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .editorial: return String(localized: "theme.editorial.name")
        case .softGirl: return String(localized: "theme.softGirl.name")
        }
    }

    var localizedSubtitle: String {
        switch self {
        case .editorial: return String(localized: "theme.editorial.subtitle")
        case .softGirl: return String(localized: "theme.softGirl.subtitle")
        }
    }
}

struct PactAmendmentRecord: Codable, Identifiable, Hashable {
    let id: UUID
    var previousGoals: [PactCommitmentDraft]? = nil
    let amendmentNumber: Int
    let effectiveDateKey: String
    let effectiveDayNumber: Int
    let reason: String
    let summary: String
    let createdAt: Date

    init(
        id: UUID = UUID(),
        amendmentNumber: Int,
        effectiveDateKey: String,
        effectiveDayNumber: Int,
        reason: String,
        summary: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.amendmentNumber = amendmentNumber
        self.effectiveDateKey = effectiveDateKey
        self.effectiveDayNumber = effectiveDayNumber
        self.reason = reason
        self.summary = summary
        self.createdAt = createdAt
    }
}

enum CommitmentKind: String, CaseIterable, Identifiable, Codable {
    case check
    case water
    case pages
    case minutes
    case photo
    case avoid

    var id: String { rawValue }

    var defaultSymbol: String {
        switch self {
        case .check: return "checkmark.circle"
        case .water: return "drop.fill"
        case .pages: return "book.closed.fill"
        case .minutes: return "timer"
        case .photo: return "camera.fill"
        case .avoid: return "nosign"
        }
    }

    var displayLabel: String {
        switch self {
        case .check: return String(localized: "commitment.type.check")
        case .water: return String(localized: "commitment.type.water")
        case .pages: return String(localized: "commitment.type.pages")
        case .minutes: return String(localized: "commitment.type.timer")
        case .photo: return String(localized: "commitment.type.photo")
        case .avoid: return String(localized: "commitment.type.avoid")
        }
    }
}

enum PactDayStatus: String, Codable {
    case open
    case completed
    case paused
}

enum PactSealColor: String, CaseIterable, Identifiable, Codable {
    case rose = "#B04459"
    case sage = "#47725F"
    case lavender = "#6A5A8C"
    case cocoa = "#7A5240"

    var id: String { rawValue }

    var stableKey: String {
        switch self {
        case .rose: return "rose"
        case .sage: return "sage"
        case .lavender: return "lavender"
        case .cocoa: return "cocoa"
        }
    }

    var displayName: String {
        switch self {
        case .rose: return String(localized: "seal.color.rose")
        case .sage: return String(localized: "seal.color.sage")
        case .lavender: return String(localized: "seal.color.lavender")
        case .cocoa: return String(localized: "seal.color.cocoa")
        }
    }
}

enum PactSealEmblem: String, CaseIterable, Identifiable, Codable {
    case initial
    case moon
    case star
    case flower

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .initial: return String(localized: "seal.emblem.initial")
        case .moon: return String(localized: "seal.emblem.moon")
        case .star: return String(localized: "seal.emblem.star")
        case .flower: return String(localized: "seal.emblem.flower")
        }
    }

    var systemImage: String? {
        switch self {
        case .initial: return nil
        case .moon: return "moon.fill"
        case .star: return "sparkle"
        case .flower: return "camera.macro"
        }
    }

    var isProOnly: Bool {
        self == .flower
    }
}

enum PactIntensity: String, CaseIterable, Identifiable, Codable {
    case soft
    case medium
    case hard

    var id: String { rawValue }

    var title: String {
        switch self {
        case .soft: return String(localized: "intensity.soft.title")
        case .medium: return String(localized: "intensity.medium.title")
        case .hard: return String(localized: "intensity.hard.title")
        }
    }

    var taskRangeLabel: String {
        switch self {
        case .soft: return String(localized: "intensity.soft.range")
        case .medium: return String(localized: "intensity.medium.range")
        case .hard: return String(localized: "intensity.hard.range")
        }
    }

    var effectSummary: String {
        switch self {
        case .soft: return String(localized: "intensity.soft.summary")
        case .medium: return String(localized: "intensity.medium.summary")
        case .hard: return String(localized: "intensity.hard.summary")
        }
    }
}

enum PactTone: String, CaseIterable, Identifiable, Codable {
    case softly
    case loudly

    var id: String { rawValue }
}

enum PactPersona: String, CaseIterable, Identifiable, Codable {
    case softRomantic
    case quietAchiever
    case mainCharacter
    case steadyGardener

    var id: String { rawValue }

    var title: String {
        switch self {
        case .softRomantic: return String(localized: "persona.softRomantic.title")
        case .quietAchiever: return String(localized: "persona.quietAchiever.title")
        case .mainCharacter: return String(localized: "persona.mainCharacter.title")
        case .steadyGardener: return String(localized: "persona.steadyGardener.title")
        }
    }

    var tagline: String {
        switch self {
        case .softRomantic: return String(localized: "persona.softRomantic.tagline")
        case .quietAchiever: return String(localized: "persona.quietAchiever.tagline")
        case .mainCharacter: return String(localized: "persona.mainCharacter.tagline")
        case .steadyGardener: return String(localized: "persona.steadyGardener.tagline")
        }
    }

    var lifestyleTags: [String] {
        switch self {
        case .softRomantic:
            return [String(localized: "persona.tag.matchaMornings"), String(localized: "persona.tag.pilates"), String(localized: "persona.tag.nightJournal")]
        case .quietAchiever:
            return [String(localized: "persona.tag.deepFocus"), String(localized: "persona.tag.cleanStreaks"), String(localized: "persona.tag.calmCraft")]
        case .mainCharacter:
            return [String(localized: "persona.tag.glowUpArc"), String(localized: "persona.tag.highEnergy"), String(localized: "persona.tag.boldStandards")]
        case .steadyGardener:
            return [String(localized: "persona.tag.gentlePace"), String(localized: "persona.tag.zeroBurnout"), String(localized: "persona.tag.longHorizon")]
        }
    }

    var defaultSealColor: PactSealColor {
        switch self {
        case .softRomantic: return .rose
        case .quietAchiever: return .cocoa
        case .mainCharacter: return .lavender
        case .steadyGardener: return .sage
        }
    }

    var defaultTone: PactTone {
        switch self {
        case .mainCharacter: return .loudly
        case .softRomantic, .quietAchiever, .steadyGardener: return .softly
        }
    }
}

struct PactCommitmentDraft: Identifiable, Hashable, Codable {
    let id: UUID
    var title: String
    var kind: CommitmentKind
    var targetValue: Double
    var stepValue: Double
    var symbolName: String
    var isSelected: Bool

    init(
        id: UUID = UUID(),
        title: String,
        kind: CommitmentKind,
        targetValue: Double = 1,
        stepValue: Double = 1,
        symbolName: String? = nil,
        isSelected: Bool = true
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.targetValue = targetValue
        self.stepValue = stepValue
        self.symbolName = symbolName ?? kind.defaultSymbol
        self.isSelected = isSelected
    }
}

struct PactPreset: Identifiable {
    let id: String
    let title: String
    let targetDays: Int
    let subtitle: String
    let commitments: [PactCommitmentDraft]

    static let all: [PactPreset] = [
        PactPreset(
            id: "classic-75",
            title: "75-Day Personal Reset",
            targetDays: 75,
            subtitle: "Steady daily rhythm across movement, hydration, reading & focus",
            commitments: [
                PactCommitmentDraft(title: "45 min Movement", kind: .check, targetValue: 1, stepValue: 1, symbolName: "figure.walk"),
                PactCommitmentDraft(title: "Hydration Goal", kind: .water, targetValue: 64, stepValue: 8, symbolName: "drop.fill"),
                PactCommitmentDraft(title: "Read 10 Pages", kind: .pages, targetValue: 10, stepValue: 5, symbolName: "book.closed.fill"),
                PactCommitmentDraft(title: "30 min Fresh Air", kind: .minutes, targetValue: 30, stepValue: 15, symbolName: "sun.max.fill"),
                PactCommitmentDraft(title: "Evening Reflection", kind: .check, targetValue: 1, stepValue: 1, symbolName: "pencil.and.outline")
            ]
        ),
        PactPreset(
            id: "sprint-30",
            title: "30-Day Habit Sprint",
            targetDays: 30,
            subtitle: "A focused 1-month commitment to lock in 4 core habits",
            commitments: [
                PactCommitmentDraft(title: "30 min Movement", kind: .check, targetValue: 1, stepValue: 1, symbolName: "figure.run"),
                PactCommitmentDraft(title: "Hydration Goal", kind: .water, targetValue: 64, stepValue: 8, symbolName: "drop.fill"),
                PactCommitmentDraft(title: "Read 10 Pages", kind: .pages, targetValue: 10, stepValue: 5, symbolName: "book.closed.fill"),
                PactCommitmentDraft(title: "Screen-Free Last Hour", kind: .check, targetValue: 1, stepValue: 1, symbolName: "moon.stars.fill")
            ]
        ),
        PactPreset(
            id: "focus-60",
            title: "60-Day Deep Focus",
            targetDays: 60,
            subtitle: "Two months of calm consistency and daily craft",
            commitments: [
                PactCommitmentDraft(title: "60 min Deep Work", kind: .minutes, targetValue: 60, stepValue: 15, symbolName: "deskclock.fill"),
                PactCommitmentDraft(title: "Hydration Goal", kind: .water, targetValue: 64, stepValue: 8, symbolName: "drop.fill"),
                PactCommitmentDraft(title: "Read 15 Pages", kind: .pages, targetValue: 15, stepValue: 5, symbolName: "book.closed.fill"),
                PactCommitmentDraft(title: "Daily Walk", kind: .check, targetValue: 1, stepValue: 1, symbolName: "figure.walk")
            ]
        ),
        PactPreset(
            id: "season-90",
            title: "90-Day Quarter Pact",
            targetDays: 90,
            subtitle: "One full season of sustainable daily anchors",
            commitments: [
                PactCommitmentDraft(title: "Daily Movement", kind: .check, targetValue: 1, stepValue: 1, symbolName: "figure.walk"),
                PactCommitmentDraft(title: "Hydration Goal", kind: .water, targetValue: 64, stepValue: 8, symbolName: "drop.fill"),
                PactCommitmentDraft(title: "Read 10 Pages", kind: .pages, targetValue: 10, stepValue: 5, symbolName: "book.closed.fill"),
                PactCommitmentDraft(title: "Mindful Nutrition", kind: .check, targetValue: 1, stepValue: 1, symbolName: "leaf.fill")
            ]
        )
    ]
}

@Model
final class Pact {
    @Attribute(.unique) var id: UUID
    var title: String
    var targetDays: Int
    /// Local calendar date key "YYYY-MM-DD" — immune to DST & timezone drift.
    var startDateKey: String
    var isActive: Bool
    var isSample: Bool
    var createdAt: Date

    // Onboarding v2 & Personalization fields (all defaulted for crash-free SwiftData migration)
    var displayName: String = ""
    var persona: String = ""
    var sealColorHex: String = "#B04459"
    var sealEmblem: String = "initial"
    var signatureData: Data? = nil
    var whyNote: String = ""
    var letterToDay75: String = ""
    var letterOpenDateKey: String = ""
    var reminderTime: String = "21:30"
    var photoSlotEnabled: Bool = true
    var intensity: String = "medium"
    var tone: String = "softly"
    var attributionSource: String = ""
    var amendmentsJSON: String = "[]"
    var lastAmendedDateKey: String = ""

    @Relationship(deleteRule: .cascade, inverse: \PactCommitment.pact)
    var commitments: [PactCommitment]

    @Relationship(deleteRule: .cascade, inverse: \PactDayLog.pact)
    var dayLogs: [PactDayLog]

    init(
        id: UUID = UUID(),
        title: String,
        targetDays: Int,
        startDateKey: String,
        isActive: Bool = true,
        isSample: Bool = false,
        createdAt: Date = Date(),
        displayName: String = "",
        persona: String = "",
        sealColorHex: String = PactSealColor.rose.rawValue,
        sealEmblem: String = PactSealEmblem.initial.rawValue,
        signatureData: Data? = nil,
        whyNote: String = "",
        letterToDay75: String = "",
        letterOpenDateKey: String = "",
        reminderTime: String = "21:30",
        photoSlotEnabled: Bool = true,
        intensity: String = PactIntensity.medium.rawValue,
        tone: String = PactTone.softly.rawValue,
        attributionSource: String = "",
        commitments: [PactCommitment] = [],
        dayLogs: [PactDayLog] = []
    ) {
        self.id = id
        self.title = title
        self.targetDays = max(7, min(365, targetDays))
        self.startDateKey = startDateKey
        self.isActive = isActive
        self.isSample = isSample
        self.createdAt = createdAt
        self.displayName = displayName
        self.persona = persona
        self.sealColorHex = sealColorHex
        self.sealEmblem = sealEmblem
        self.signatureData = signatureData
        self.whyNote = whyNote
        self.letterToDay75 = letterToDay75
        self.letterOpenDateKey = letterOpenDateKey
        self.reminderTime = reminderTime
        self.photoSlotEnabled = photoSlotEnabled
        self.intensity = intensity
        self.tone = tone
        self.attributionSource = attributionSource
        self.commitments = commitments
        self.dayLogs = dayLogs
    }

    var sortedCommitments: [PactCommitment] {
        commitments.sorted { $0.sortOrder < $1.sortOrder }
    }

    var resolvedSealColor: PactSealColor {
        PactSealColor(rawValue: sealColorHex) ?? .rose
    }

    var resolvedEmblem: PactSealEmblem {
        PactSealEmblem(rawValue: sealEmblem) ?? .initial
    }

    var initialLetter: String {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let first = trimmed.first {
            return String(first).uppercased()
        }
        return "P"
    }

    func dayLog(for dateKey: String) -> PactDayLog? {
        dayLogs
            .filter { $0.dateKey == dateKey }
            .max { $0.updatedAt < $1.updatedAt }
    }

    var amendments: [PactAmendmentRecord] {
        get {
            guard let data = amendmentsJSON.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([PactAmendmentRecord].self, from: data) else {
                return []
            }
            return decoded
        }
        set {
            if let data = try? JSONEncoder().encode(newValue),
               let json = String(data: data, encoding: .utf8) {
                amendmentsJSON = json
            }
        }
    }

    var nextAmendmentKey: String {
        PactCalendarEngine.addingDays(7, to: lastAmendedDateKey)
    }

    // An old record without a snapshot remains readable, with its original persisted status.
    func goalsByDate() -> (String) -> [PactCommitment] {
        let latest = sortedCommitments
        let versions = amendments.sorted { $0.effectiveDateKey < $1.effectiveDateKey }.compactMap { record -> (String, [PactCommitment])? in
            guard let previous = record.previousGoals else { return nil }
            let goals = previous.enumerated().map { index, item in
                PactCommitment(id: item.id, title: item.title, kind: item.kind,
                               targetValue: item.targetValue, stepValue: item.stepValue,
                               symbolName: item.symbolName, sortOrder: index)
            }
            return (record.effectiveDateKey, goals)
        }
        return { key in versions.first(where: { key < $0.0 })?.1 ?? latest }
    }

    var isArchived: Bool {
        !isActive
    }

    /// T4Amend rule: max one amendment per 7 days; never erases past seals; archived pacts are strictly read-only.
    func canAmend(on todayDateKey: String) -> Bool {
        guard isActive else { return false }
        guard !lastAmendedDateKey.isEmpty else { return true }
        let daysSince = PactCalendarEngine.calendarDaysBetween(lastAmendedDateKey, todayDateKey)
        return daysSince >= 7
    }
}

@Model
final class PactCommitment {
    @Attribute(.unique) var id: UUID
    var title: String
    var kindRaw: String
    /// For `.water`, stored canonically in fluid ounces (`oz`); for `.check`, `1.0`.
    var targetValue: Double
    var stepValue: Double
    var symbolName: String
    var sortOrder: Int
    var pact: Pact?

    init(
        id: UUID = UUID(),
        title: String,
        kind: CommitmentKind,
        targetValue: Double = 1,
        stepValue: Double = 1,
        symbolName: String? = nil,
        sortOrder: Int = 0,
        pact: Pact? = nil
    ) {
        self.id = id
        self.title = title
        self.kindRaw = kind.rawValue
        self.targetValue = max(1, targetValue)
        self.stepValue = max(1, stepValue)
        self.symbolName = symbolName ?? kind.defaultSymbol
        self.sortOrder = sortOrder
        self.pact = pact
    }

    var kind: CommitmentKind {
        get { CommitmentKind(rawValue: kindRaw) ?? .check }
        set { kindRaw = newValue.rawValue }
    }
}

@Model
final class PactDayLog {
    @Attribute(.unique) var id: UUID
    /// Local calendar date key "YYYY-MM-DD".
    var dateKey: String
    var statusRaw: String
    var progressJSON: String
    var note: String
    var photoFilename: String?
    var updatedAt: Date
    var pact: Pact?

    init(
        id: UUID = UUID(),
        dateKey: String,
        status: PactDayStatus = .open,
        progressByCommitmentID: [String: Double] = [:],
        note: String = "",
        photoFilename: String? = nil,
        updatedAt: Date = Date(),
        pact: Pact? = nil
    ) {
        self.id = id
        self.dateKey = dateKey
        self.statusRaw = status.rawValue
        self.progressJSON = Self.encodeProgress(progressByCommitmentID)
        self.note = note
        self.photoFilename = photoFilename
        self.updatedAt = updatedAt
        self.pact = pact
    }

    var status: PactDayStatus {
        get { PactDayStatus(rawValue: statusRaw) ?? .open }
        set { statusRaw = newValue.rawValue }
    }

    var progressMap: [String: Double] {
        get {
            guard let data = progressJSON.data(using: .utf8),
                  let dict = try? JSONDecoder().decode([String: Double].self, from: data) else {
                return [:]
            }
            return dict
        }
        set {
            progressJSON = Self.encodeProgress(newValue)
            updatedAt = Date()
        }
    }

    func value(for commitmentID: UUID) -> Double {
        progressMap[commitmentID.uuidString] ?? 0
    }

    func setValue(_ value: Double, for commitmentID: UUID) {
        var map = progressMap
        map[commitmentID.uuidString] = max(0, value)
        progressMap = map
    }

    private static func encodeProgress(_ map: [String: Double]) -> String {
        guard let data = try? JSONEncoder().encode(map),
              let str = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return str
    }
}
