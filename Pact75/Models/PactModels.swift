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

enum CommitmentKind: String, CaseIterable, Identifiable, Codable {
    case check
    case water
    case pages
    case minutes

    var id: String { rawValue }

    var defaultSymbol: String {
        switch self {
        case .check: return "checkmark.circle"
        case .water: return "drop.fill"
        case .pages: return "book.closed.fill"
        case .minutes: return "timer"
        }
    }

    var displayLabel: String {
        switch self {
        case .check: return "Check-off"
        case .water: return "Hydration"
        case .pages: return "Reading"
        case .minutes: return "Timed"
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

    var displayName: String {
        switch self {
        case .rose: return "Rose"
        case .sage: return "Sage"
        case .lavender: return "Lavender"
        case .cocoa: return "Cocoa"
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
        case .initial: return "Initial"
        case .moon: return "Moon"
        case .star: return "Star"
        case .flower: return "Flower"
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
        case .soft: return "Soft"
        case .medium: return "Medium"
        case .hard: return "Bold"
        }
    }

    var taskRangeLabel: String {
        switch self {
        case .soft: return "3 daily habits"
        case .medium: return "4 daily habits"
        case .hard: return "5–6 daily habits"
        }
    }

    var effectSummary: String {
        switch self {
        case .soft: return "Gentle 3-anchor rhythm built for busy weeks and sustainable streaks."
        case .medium: return "Balanced 4-anchor routine across movement, hydration, reading, and calm."
        case .hard: return "Full 5-anchor commitment for a decisive 75-day personal reset."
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
        case .softRomantic: return "Soft Romantic"
        case .quietAchiever: return "Quiet Achiever"
        case .mainCharacter: return "Main Character"
        case .steadyGardener: return "Steady Gardener"
        }
    }

    var tagline: String {
        switch self {
        case .softRomantic: return "You turn everyday routines into tiny tactile rituals worth keeping."
        case .quietAchiever: return "No fanfare needed — you show up quietly and let 75 seals speak."
        case .mainCharacter: return "You bring bold energy, clear standards, and momentum to every morning."
        case .steadyGardener: return "Patient, grounded, and resilient — one honest day watered at a time."
        }
    }

    var lifestyleTags: [String] {
        switch self {
        case .softRomantic: return ["Slow Mornings", "Paper & Ink", "Warm Rituals"]
        case .quietAchiever: return ["Deep Focus", "Clean Streaks", "Calm Craft"]
        case .mainCharacter: return ["Glow-Up Arc", "High Energy", "Bold Standards"]
        case .steadyGardener: return ["Gentle Pace", "Zero Burnout", "Long Horizon"]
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

struct PactCommitmentDraft: Identifiable, Hashable {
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
