import Foundation

// MARK: - 25-Task Curated Library Across 5 Categories (Zero calories, weight, or dieting tasks)

enum PactTaskCategory: String, CaseIterable, Identifiable {
    case move = "Move"
    case nourish = "Nourish"
    case mind = "Mind"
    case glow = "Glow"
    case digital = "Digital"

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .move: return String(localized: "category.move")
        case .nourish: return String(localized: "category.nourish")
        case .mind: return String(localized: "category.mind")
        case .glow: return String(localized: "category.glow")
        case .digital: return String(localized: "category.digital")
        }
    }

    /// Localized short badge matching T1Editor.dc.html (4-letter Latin / 2-char CJK)
    var shortBadge: String {
        switch self {
        case .move: return String(localized: "category.short.move")
        case .nourish: return String(localized: "category.short.nourish")
        case .mind: return String(localized: "category.short.mind")
        case .glow: return String(localized: "category.short.glow")
        case .digital: return String(localized: "category.short.digital")
        }
    }

    var badgeTintHex: String {
        switch self {
        case .move: return "#F9E6E9"
        case .nourish: return "#E6F0EA"
        case .mind: return "#E9E4F2"
        case .glow: return "#F7ECDD"
        case .digital: return "#F5EDE7"
        }
    }

    var badgeInkHex: String {
        switch self {
        case .move: return "#8E3346"
        case .nourish: return "#2F5A47"
        case .mind: return "#4F4170"
        case .glow: return "#6B4A22"
        case .digital: return "#4A3D39"
        }
    }

    var symbolName: String {
        switch self {
        case .move: return "figure.walk"
        case .nourish: return "drop.fill"
        case .mind: return "book.closed.fill"
        case .glow: return "sparkles"
        case .digital: return "moon.stars.fill"
        }
    }
}

struct PactLibraryTask: Identifiable, Hashable {
    let id: String
    let category: PactTaskCategory
    let titleKey: String
    let kind: CommitmentKind
    let targetValue: Double
    let stepValue: Double
    let symbolName: String

    var title: String {
        String(localized: String.LocalizationValue(titleKey))
    }

    func toDraft() -> PactCommitmentDraft {
        PactCommitmentDraft(
            title: title,
            kind: kind,
            targetValue: targetValue,
            stepValue: stepValue,
            symbolName: symbolName,
            isSelected: true
        )
    }
}

enum PactTemplateKind: String, CaseIterable, Identifiable {
    case soft
    case medium
    case hard
    case glowUp
    case mentalReset

    var id: String { rawValue }

    var title: String {
        switch self {
        case .soft: return String(localized: "template.soft")
        case .medium: return String(localized: "template.medium")
        case .hard: return String(localized: "template.hard")
        case .glowUp: return String(localized: "template.glowUp")
        case .mentalReset: return String(localized: "template.mentalReset")
        }
    }
}

enum PactQuitReason: String, CaseIterable, Identifiable {
    case missedOneDay
    case feltAlone
    case boredAfterTwoWeeks
    case tooBusy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .missedOneDay: return String(localized: "quit.missedOneDay.title")
        case .feltAlone: return String(localized: "quit.feltAlone.title")
        case .boredAfterTwoWeeks: return String(localized: "quit.bored.title")
        case .tooBusy: return String(localized: "quit.busy.title")
        }
    }

    var featureTitle: String {
        switch self {
        case .missedOneDay: return String(localized: "quit.missedOneDay.fixTitle")
        case .feltAlone: return String(localized: "quit.feltAlone.fixTitle")
        case .boredAfterTwoWeeks: return String(localized: "quit.bored.fixTitle")
        case .tooBusy: return String(localized: "quit.busy.fixTitle")
        }
    }

    var featureDescription: String {
        switch self {
        case .missedOneDay: return String(localized: "quit.missedOneDay.fixBody")
        case .feltAlone: return String(localized: "quit.feltAlone.fixBody")
        case .boredAfterTwoWeeks: return String(localized: "quit.bored.fixBody")
        case .tooBusy: return String(localized: "quit.busy.fixBody")
        }
    }

    var featureSymbol: String {
        switch self {
        case .missedOneDay: return "shield.lefthalf.filled"
        case .feltAlone: return "person.2.fill"
        case .boredAfterTwoWeeks: return "seal.fill"
        case .tooBusy: return "clock.arrow.circlepath"
        }
    }
}

enum PactStartOption: String, CaseIterable, Identifiable {
    case today
    case nextMonday
    case janFirst

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return String(localized: "start.today")
        case .nextMonday: return String(localized: "start.nextMonday")
        case .janFirst: return String(localized: "start.janFirst")
        }
    }

    func resolveStartDateKey(now: Date = Date(), calendar: Calendar = .current) -> String {
        let todayKey = PactCalendarEngine.dateKey(from: now, calendar: calendar)
        switch self {
        case .today:
            return todayKey
        case .nextMonday:
            let weekday = calendar.component(.weekday, from: now) // 1 = Sun, 2 = Mon
            let daysUntilMonday = (9 - weekday) % 7
            let offset = daysUntilMonday == 0 ? 7 : daysUntilMonday
            return PactCalendarEngine.addingDays(offset, to: todayKey, calendar: calendar)
        case .janFirst:
            let year = calendar.component(.year, from: now)
            let month = calendar.component(.month, from: now)
            let day = calendar.component(.day, from: now)
            let targetYear = (month == 1 && day == 1) ? year : (year + 1)
            return String(format: "%04d-01-01", targetYear)
        }
    }
}

struct PactBinaryChoiceOption: Hashable {
    let id: String
    let titleKey: String
    let subtitleKey: String
    let symbolName: String
    let glyph: String
    let tintHex: String
    let inkHex: String

    var title: String { String(localized: String.LocalizationValue(titleKey)) }
    var subtitle: String { String(localized: String.LocalizationValue(subtitleKey)) }
}

struct PactBinaryQuestion: Identifiable {
    let id: Int
    let promptKey: String
    let left: PactBinaryChoiceOption
    let right: PactBinaryChoiceOption
    let effectKey: String

    var prompt: String { String(localized: String.LocalizationValue(promptKey)) }
    var whatItChanges: String { String(localized: String.LocalizationValue(effectKey)) }

    static let all: [PactBinaryQuestion] = [
        PactBinaryQuestion(
            id: 0,
            promptKey: "quiz.q0.prompt",
            left: PactBinaryChoiceOption(id: "matcha", titleKey: "quiz.q0.left.title", subtitleKey: "quiz.q0.left.sub", symbolName: "leaf.fill", glyph: "m", tintHex: "#E6F0EA", inkHex: "#47725F"),
            right: PactBinaryChoiceOption(id: "coffee", titleKey: "quiz.q0.right.title", subtitleKey: "quiz.q0.right.sub", symbolName: "cup.and.saucer.fill", glyph: "c", tintHex: "#F7ECDD", inkHex: "#97693A"),
            effectKey: "quiz.q0.effect"
        ),
        PactBinaryQuestion(
            id: 1,
            promptKey: "quiz.q1.prompt",
            left: PactBinaryChoiceOption(id: "pilates", titleKey: "quiz.q1.left.title", subtitleKey: "quiz.q1.left.sub", symbolName: "figure.pilates", glyph: "p", tintHex: "#F9E6E9", inkHex: "#B04459"),
            right: PactBinaryChoiceOption(id: "gym", titleKey: "quiz.q1.right.title", subtitleKey: "quiz.q1.right.sub", symbolName: "dumbbell.fill", glyph: "g", tintHex: "#F5EDE7", inkHex: "#6E5F5A"),
            effectKey: "quiz.q1.effect"
        ),
        PactBinaryQuestion(
            id: 2,
            promptKey: "quiz.q2.prompt",
            left: PactBinaryChoiceOption(id: "morning_pages", titleKey: "quiz.q2.left.title", subtitleKey: "quiz.q2.left.sub", symbolName: "sunrise.fill", glyph: "a", tintHex: "#F7ECDD", inkHex: "#97693A"),
            right: PactBinaryChoiceOption(id: "night_journal", titleKey: "quiz.q2.right.title", subtitleKey: "quiz.q2.right.sub", symbolName: "moon.stars.fill", glyph: "n", tintHex: "#E9E4F2", inkHex: "#6A5A8C"),
            effectKey: "quiz.q2.effect"
        ),
        PactBinaryQuestion(
            id: 3,
            promptKey: "quiz.q3.prompt",
            left: PactBinaryChoiceOption(id: "softly", titleKey: "quiz.q3.left.title", subtitleKey: "quiz.q3.left.sub", symbolName: "feather", glyph: "s", tintHex: "#E6F0EA", inkHex: "#47725F"),
            right: PactBinaryChoiceOption(id: "loudly", titleKey: "quiz.q3.right.title", subtitleKey: "quiz.q3.right.sub", symbolName: "bolt.fill", glyph: "L", tintHex: "#F9E6E9", inkHex: "#B04459"),
            effectKey: "quiz.q3.effect"
        ),
        PactBinaryQuestion(
            id: 4,
            promptKey: "quiz.q4.prompt",
            left: PactBinaryChoiceOption(id: "solo", titleKey: "quiz.q4.left.title", subtitleKey: "quiz.q4.left.sub", symbolName: "person.fill", glyph: "i", tintHex: "#F5EDE7", inkHex: "#6E5F5A"),
            right: PactBinaryChoiceOption(id: "friend", titleKey: "quiz.q4.right.title", subtitleKey: "quiz.q4.right.sub", symbolName: "person.2.fill", glyph: "w", tintHex: "#F9E6E9", inkHex: "#B04459"),
            effectKey: "quiz.q4.effect"
        ),
        PactBinaryQuestion(
            id: 5,
            promptKey: "quiz.q5.prompt",
            left: PactBinaryChoiceOption(id: "photo", titleKey: "quiz.q5.left.title", subtitleKey: "quiz.q5.left.sub", symbolName: "camera.fill", glyph: "f", tintHex: "#E9E4F2", inkHex: "#6A5A8C"),
            right: PactBinaryChoiceOption(id: "tick", titleKey: "quiz.q5.right.title", subtitleKey: "quiz.q5.right.sub", symbolName: "checkmark.seal.fill", glyph: "t", tintHex: "#E6F0EA", inkHex: "#47725F"),
            effectKey: "quiz.q5.effect"
        )
    ]
}

struct PactQuizAnswers: Equatable {
    var morningPour: String = "matcha"
    var movementStyle: String = "pilates"
    var journalTiming: String = "night_journal"
    var tone: PactTone = .softly
    var accountability: String = "solo"
    var memoryStyle: String = "photo"

    var prefersMorningReminder: Bool { journalTiming == "morning_pages" }
    var defaultReminderHour: Int { prefersMorningReminder ? 8 : 21 }
    var defaultReminderMinute: Int { prefersMorningReminder ? 0 : 30 }
    var defaultReminderTimeString: String { String(format: "%02d:%02d", defaultReminderHour, defaultReminderMinute) }
    var prefersWitness: Bool { accountability == "friend" }
    var photoSlotEnabled: Bool { memoryStyle == "photo" }
}

enum PactTaskLibrary {
    static let maxCommitmentsPerPact = 7

    /// 25 curated self-care & habit tasks across 5 categories & 5 task types (Check / Count / Timer / Photo / Avoid).
    /// Strictly zero calories/weight/diet tasks.
    static let allTasks: [PactLibraryTask] = [
        // Move (5)
        PactLibraryTask(id: "move.pilates", category: .move, titleKey: "task.move.pilates", kind: .minutes, targetValue: 30, stepValue: 15, symbolName: "figure.pilates"),
        PactLibraryTask(id: "move.workout", category: .move, titleKey: "task.move.workout", kind: .minutes, targetValue: 45, stepValue: 15, symbolName: "dumbbell.fill"),
        PactLibraryTask(id: "move.walk", category: .move, titleKey: "task.move.walk", kind: .minutes, targetValue: 30, stepValue: 15, symbolName: "figure.walk"),
        PactLibraryTask(id: "move.steps", category: .move, titleKey: "task.move.steps", kind: .check, targetValue: 1, stepValue: 1, symbolName: "shoeprints.fill"),
        PactLibraryTask(id: "move.stretch", category: .move, titleKey: "task.move.stretch", kind: .minutes, targetValue: 10, stepValue: 5, symbolName: "figure.cooldown"),

        // Nourish (5)
        PactLibraryTask(id: "nourish.water", category: .nourish, titleKey: "task.nourish.water", kind: .water, targetValue: 64, stepValue: 8, symbolName: "drop.fill"),
        PactLibraryTask(id: "nourish.veg", category: .nourish, titleKey: "task.nourish.veg", kind: .check, targetValue: 1, stepValue: 1, symbolName: "leaf.fill"),
        PactLibraryTask(id: "nourish.cook", category: .nourish, titleKey: "task.nourish.cook", kind: .check, targetValue: 1, stepValue: 1, symbolName: "fork.knife"),
        PactLibraryTask(id: "nourish.nosugar", category: .nourish, titleKey: "task.nourish.nosugar", kind: .avoid, targetValue: 1, stepValue: 1, symbolName: "cup.and.saucer"),
        PactLibraryTask(id: "nourish.noalcohol", category: .nourish, titleKey: "task.nourish.noalcohol", kind: .avoid, targetValue: 1, stepValue: 1, symbolName: "sparkles"),

        // Mind (5)
        PactLibraryTask(id: "mind.read", category: .mind, titleKey: "task.mind.read", kind: .pages, targetValue: 10, stepValue: 5, symbolName: "book.closed.fill"),
        PactLibraryTask(id: "mind.nightjournal", category: .mind, titleKey: "task.mind.nightjournal", kind: .check, targetValue: 1, stepValue: 1, symbolName: "moon.stars.fill"),
        PactLibraryTask(id: "mind.meditate", category: .mind, titleKey: "task.mind.meditate", kind: .minutes, targetValue: 10, stepValue: 5, symbolName: "wind"),
        PactLibraryTask(id: "mind.morningpages", category: .mind, titleKey: "task.mind.morningpages", kind: .check, targetValue: 1, stepValue: 1, symbolName: "sunrise.fill"),
        PactLibraryTask(id: "mind.gratitude", category: .mind, titleKey: "task.mind.gratitude", kind: .check, targetValue: 1, stepValue: 1, symbolName: "heart.text.square"),

        // Glow (5)
        PactLibraryTask(id: "glow.skincare", category: .glow, titleKey: "task.glow.skincare", kind: .check, targetValue: 1, stepValue: 1, symbolName: "drop.circle.fill"),
        PactLibraryTask(id: "glow.sleep", category: .glow, titleKey: "task.glow.sleep", kind: .check, targetValue: 1, stepValue: 1, symbolName: "bed.double.fill"),
        PactLibraryTask(id: "glow.photo", category: .glow, titleKey: "task.glow.photo", kind: .photo, targetValue: 1, stepValue: 1, symbolName: "camera.fill"),
        PactLibraryTask(id: "glow.outfit", category: .glow, titleKey: "task.glow.outfit", kind: .photo, targetValue: 1, stepValue: 1, symbolName: "hanger"),
        PactLibraryTask(id: "glow.spf", category: .glow, titleKey: "task.glow.spf", kind: .check, targetValue: 1, stepValue: 1, symbolName: "sun.max.fill"),

        // Digital (5)
        PactLibraryTask(id: "digital.nophone", category: .digital, titleKey: "task.digital.nophone", kind: .avoid, targetValue: 1, stepValue: 1, symbolName: "iphone.slash"),
        PactLibraryTask(id: "digital.social", category: .digital, titleKey: "task.digital.social", kind: .avoid, targetValue: 1, stepValue: 1, symbolName: "hourglass"),
        PactLibraryTask(id: "digital.meals", category: .digital, titleKey: "task.digital.meals", kind: .avoid, targetValue: 1, stepValue: 1, symbolName: "fork.knife.circle"),
        PactLibraryTask(id: "digital.inbox", category: .digital, titleKey: "task.digital.inbox", kind: .check, targetValue: 1, stepValue: 1, symbolName: "tray.full.fill"),
        PactLibraryTask(id: "digital.walk", category: .digital, titleKey: "task.digital.walk", kind: .minutes, targetValue: 20, stepValue: 10, symbolName: "figure.walk")
    ]

    /// Presentation only: keep raw titles for editing, persistence and picker duplicate checks.
    static func displayTitle(for draft: PactCommitmentDraft, in list: [PactCommitmentDraft]) -> String {
        displayTitle(title: draft.title, kind: draft.kind,
                     peers: list.filter { $0.id != draft.id }.map { ($0.title, $0.kind) })
    }

    static func displayTitle(for goal: PactCommitment, in list: [PactCommitment]) -> String {
        displayTitle(title: goal.title, kind: goal.kind,
                     peers: list.filter { $0.id != goal.id }.map { ($0.title, $0.kind) })
    }

    private static func displayTitle(title: String, kind: CommitmentKind,
                                     peers: [(title: String, kind: CommitmentKind)]) -> String {
        guard let candidate = presetShortDisplayTitle(title: title, kind: kind) else { return title }
        let hasCollision = peers.contains { other in
            let resolved = presetShortDisplayTitle(title: other.title, kind: other.kind) ?? other.title
            return other.title.caseInsensitiveCompare(candidate) == .orderedSame
                || resolved.caseInsensitiveCompare(candidate) == .orderedSame
        }
        return hasCollision ? title : candidate
    }

    private static func presetShortDisplayTitle(title: String, kind: CommitmentKind) -> String? {
        // Exact localized title + kind only; never strip numbers or infer from the current target.
        let presets: [(titleKey: String, kind: CommitmentKind, shortKey: String)] = [
            ("task.nourish.water", .water, "quick.default.water"),
            ("sample.task.water", .water, "quick.default.water"),
            ("task.mind.read", .pages, "quick.default.read"),
            ("sample.task.read", .pages, "quick.default.read"),
            ("task.move.walk", .minutes, "quick.default.walk"),
            ("sample.task.freshAir", .minutes, "quick.default.walk"),
            ("task.move.pilates", .minutes, "quiz.q1.left.title"),
            ("task.move.workout", .minutes, "task.short.workout"),
            ("sample.task.movement", .minutes, "task.short.workout"),
            ("task.move.stretch", .minutes, "task.short.stretch"),
            ("task.mind.meditate", .minutes, "task.short.meditate"),
            ("task.digital.walk", .minutes, "task.short.phoneFreeWalk")
        ]
        let matches = Set(presets.filter {
            $0.kind == kind && String(localized: String.LocalizationValue($0.titleKey)) == title
        }.map(\.shortKey))
        guard matches.count == 1, let key = matches.first else { return nil }
        return String(localized: String.LocalizationValue(key))
    }

    static func tasks(in category: PactTaskCategory) -> [PactLibraryTask] {
        allTasks.filter { $0.category == category }
    }

    static func task(id: String) -> PactLibraryTask {
        allTasks.first { $0.id == id } ?? allTasks[0]
    }

    static func category(for draft: PactCommitmentDraft) -> PactTaskCategory {
        if let match = allTasks.first(where: { $0.title == draft.title }) {
            return match.category
        }
        switch draft.kind {
        case .water: return .nourish
        case .pages: return .mind
        case .minutes: return .move
        case .photo: return .glow
        case .avoid: return .digital
        case .check: return .mind
        }
    }

    /// Deterministic offline persona mapping from the 6 binary answers + past quit reason (zero AI/network).
    static func resolvePersona(answers: PactQuizAnswers, quitReason: PactQuitReason) -> PactPersona {
        if answers.tone == .loudly || (answers.movementStyle == "gym" && answers.accountability == "friend") {
            return .mainCharacter
        }
        if answers.morningPour == "matcha" && (answers.memoryStyle == "photo" || answers.movementStyle == "pilates") {
            return .softRomantic
        }
        if quitReason == .tooBusy || quitReason == .missedOneDay {
            return .steadyGardener
        }
        return .quietAchiever
    }

    static func recommendedTemplate(intensity: PactIntensity, persona: PactPersona, quitReason: PactQuitReason) -> PactTemplateKind {
        if quitReason == .tooBusy && intensity == .soft {
            return .soft
        }
        switch intensity {
        case .soft: return .soft
        case .medium:
            return persona == .softRomantic ? .glowUp : .medium
        case .hard:
            return .hard
        }
    }

    /// Builds a tailored starter commitment list from template + binary quiz choices (up to seven).
    static func buildCommitments(template: PactTemplateKind, answers: PactQuizAnswers) -> [PactCommitmentDraft] {
        let moveTask = task(id: answers.movementStyle == "gym" ? "move.workout" : "move.pilates")
        let journalTask = task(id: answers.prefersMorningReminder ? "mind.morningpages" : "mind.nightjournal")
        let morningRitual = PactCommitmentDraft(
            title: answers.morningPour == "matcha"
                ? String(localized: "task.ritual.matcha")
                : String(localized: "task.ritual.coffee"),
            kind: .check,
            targetValue: 1,
            stepValue: 1,
            symbolName: answers.morningPour == "matcha" ? "leaf.fill" : "cup.and.saucer.fill"
        )

        let drafts: [PactCommitmentDraft]
        switch template {
        case .soft:
            drafts = [
                moveTask.toDraft(),
                task(id: "nourish.water").toDraft(),
                journalTask.toDraft()
            ]
        case .medium:
            drafts = [
                moveTask.toDraft(),
                task(id: "nourish.water").toDraft(),
                task(id: "mind.read").toDraft(),
                journalTask.toDraft()
            ]
        case .hard:
            drafts = [
                moveTask.toDraft(),
                task(id: "nourish.water").toDraft(),
                task(id: "mind.read").toDraft(),
                task(id: "move.walk").toDraft(),
                journalTask.toDraft()
            ]
        case .glowUp:
            drafts = [
                moveTask.toDraft(),
                task(id: "nourish.water").toDraft(),
                task(id: "glow.skincare").toDraft(),
                morningRitual
            ]
        case .mentalReset:
            drafts = [
                task(id: "mind.meditate").toDraft(),
                task(id: "digital.nophone").toDraft(),
                task(id: "mind.read").toDraft(),
                journalTask.toDraft()
            ]
        }
        return Array(drafts.prefix(maxCommitmentsPerPact))
    }

    static let attributionOptions: [String] = [
        "TikTok",
        "Instagram",
        "YouTube",
        "Pinterest",
        "App Store search",
        "A friend",
        "Lemon8",
        "Other"
    ]

    static func localizedAttributionLabel(for option: String) -> String {
        switch option {
        case "App Store search": return String(localized: "attribution.appStore")
        case "A friend": return String(localized: "attribution.friend")
        case "Other": return String(localized: "attribution.other")
        default: return option
        }
    }
}
