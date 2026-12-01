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
        self.commitments = commitments
        self.dayLogs = dayLogs
    }

    var sortedCommitments: [PactCommitment] {
        commitments.sorted { $0.sortOrder < $1.sortOrder }
    }

    func dayLog(for dateKey: String) -> PactDayLog? {
        dayLogs.first { $0.dateKey == dateKey }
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
