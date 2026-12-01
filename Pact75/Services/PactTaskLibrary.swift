import Foundation

// MARK: - 25-Task Curated Library Across 5 Categories (Zero calories, weight, or dieting tasks)

enum PactTaskCategory: String, CaseIterable, Identifiable {
    case move = "Move"
    case nourish = "Nourish"
    case mind = "Mind"
    case glow = "Glow"
    case digital = "Digital"

    var id: String { rawValue }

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
    let title: String
    let kind: CommitmentKind
    let targetValue: Double
    let stepValue: Double
    let symbolName: String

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
        case .soft: return "Soft"
        case .medium: return "Medium"
        case .hard: return "Bold"
        case .glowUp: return "Glow Up"
        case .mentalReset: return "Mental Reset"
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
        case .missedOneDay: return "I missed one day and felt like quitting"
        case .feltAlone: return "Doing it alone felt isolating"
        case .boredAfterTwoWeeks: return "It got repetitive after two weeks"
        case .tooBusy: return "Life got unexpectedly busy"
        }
    }

    var featureTitle: String {
        switch self {
        case .missedOneDay: return "Pause Day Shield"
        case .feltAlone: return "Optional Pact Witness"
        case .boredAfterTwoWeeks: return "Collectible Wax Seal Wall"
        case .tooBusy: return "Yesterday Backfill + Soft Mode"
        }
    }

    var featureDescription: String {
        switch self {
        case .missedOneDay: return "Freeze your day counter on sick or travel days without erasing your streak."
        case .feltAlone: return "Invite one trusted friend as your pact witness right after you seal Day 1."
        case .boredAfterTwoWeeks: return "Watch 75 hand-poured wax seals fill your journal wall day by day."
        case .tooBusy: return "Backfill yesterday effortlessly and start with 3 calm, repeatable habits."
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
        case .today: return "Today"
        case .nextMonday: return "Next Monday"
        case .janFirst: return "January 1"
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
    let title: String
    let subtitle: String
    let symbolName: String
}

struct PactBinaryQuestion: Identifiable {
    let id: Int
    let prompt: String
    let left: PactBinaryChoiceOption
    let right: PactBinaryChoiceOption
    let whatItChanges: String

    static let all: [PactBinaryQuestion] = [
        PactBinaryQuestion(
            id: 0,
            prompt: "Your ideal morning pour?",
            left: PactBinaryChoiceOption(id: "matcha", title: "Matcha", subtitle: "Slow green ritual", symbolName: "leaf.fill"),
            right: PactBinaryChoiceOption(id: "coffee", title: "Coffee", subtitle: "Crisp morning focus", symbolName: "cup.and.saucer.fill"),
            whatItChanges: "Shapes your morning ritual anchor in the starter pact."
        ),
        PactBinaryQuestion(
            id: 1,
            prompt: "How do you like to move?",
            left: PactBinaryChoiceOption(id: "pilates", title: "Pilates", subtitle: "30 min mindful flow", symbolName: "figure.pilates"),
            right: PactBinaryChoiceOption(id: "gym", title: "Gym", subtitle: "45 min training session", symbolName: "dumbbell.fill"),
            whatItChanges: "Picks 30 min Pilates or 45 min Workout as your movement habit."
        ),
        PactBinaryQuestion(
            id: 2,
            prompt: "When does your mind feel clearest?",
            left: PactBinaryChoiceOption(id: "morning_pages", title: "Morning pages", subtitle: "Reflect at 8:00 AM", symbolName: "sunrise.fill"),
            right: PactBinaryChoiceOption(id: "night_journal", title: "Night journal", subtitle: "Unwind at 9:30 PM", symbolName: "moon.stars.fill"),
            whatItChanges: "Presets your daily reminder (8:00 AM vs 9:30 PM) and journaling habit."
        ),
        PactBinaryQuestion(
            id: 3,
            prompt: "How should Pact75 speak to you?",
            left: PactBinaryChoiceOption(id: "softly", title: "Softly", subtitle: "Warm, calm journal tone", symbolName: "feather"),
            right: PactBinaryChoiceOption(id: "loudly", title: "Loudly", subtitle: "Bold, energizing momentum", symbolName: "bolt.fill"),
            whatItChanges: "Tunes the encouraging notes across your daily seals and reminders."
        ),
        PactBinaryQuestion(
            id: 4,
            prompt: "How do you keep promises best?",
            left: PactBinaryChoiceOption(id: "solo", title: "Solo", subtitle: "Private personal rhythm", symbolName: "person.fill"),
            right: PactBinaryChoiceOption(id: "friend", title: "With a friend", subtitle: "Share with one witness", symbolName: "person.2.fill"),
            whatItChanges: "Highlights the optional witness invite when you seal your pact."
        ),
        PactBinaryQuestion(
            id: 5,
            prompt: "How do you want to remember days?",
            left: PactBinaryChoiceOption(id: "photo", title: "A photo", subtitle: "Optional daily check-in snap", symbolName: "camera.fill"),
            right: PactBinaryChoiceOption(id: "tick", title: "Just a tick", subtitle: "Clean minimal check-off", symbolName: "checkmark.seal.fill"),
            whatItChanges: "Toggles the private on-device photo button on your Today page."
        )
    ]
}

struct PactQuizAnswers: Equatable {
    var morningPour: String = "matcha"       // matcha | coffee
    var movementStyle: String = "pilates"    // pilates | gym
    var journalTiming: String = "night_journal" // morning_pages | night_journal
    var tone: PactTone = .softly             // softly | loudly
    var accountability: String = "solo"      // solo | friend
    var memoryStyle: String = "photo"        // photo | tick

    var prefersMorningReminder: Bool { journalTiming == "morning_pages" }
    var defaultReminderHour: Int { prefersMorningReminder ? 8 : 21 }
    var defaultReminderMinute: Int { prefersMorningReminder ? 0 : 30 }
    var defaultReminderTimeString: String { String(format: "%02d:%02d", defaultReminderHour, defaultReminderMinute) }
    var prefersWitness: Bool { accountability == "friend" }
    var photoSlotEnabled: Bool { memoryStyle == "photo" }
}

enum PactTaskLibrary {
    static let maxCommitmentsPerPact = 6

    /// 25 curated self-care & habit tasks across 5 categories. Strictly zero calories/weight/diet tasks.
    static let allTasks: [PactLibraryTask] = [
        // Move (5)
        PactLibraryTask(id: "move.pilates", category: .move, title: "Pilates 30 min", kind: .minutes, targetValue: 30, stepValue: 15, symbolName: "figure.pilates"),
        PactLibraryTask(id: "move.workout", category: .move, title: "Workout 45 min", kind: .minutes, targetValue: 45, stepValue: 15, symbolName: "dumbbell.fill"),
        PactLibraryTask(id: "move.walk", category: .move, title: "Outdoor walk 30 min", kind: .minutes, targetValue: 30, stepValue: 15, symbolName: "figure.walk"),
        PactLibraryTask(id: "move.steps", category: .move, title: "10,000 steps", kind: .check, targetValue: 1, stepValue: 1, symbolName: "shoeprints.fill"),
        PactLibraryTask(id: "move.stretch", category: .move, title: "Stretch 10 min", kind: .minutes, targetValue: 10, stepValue: 5, symbolName: "figure.cooldown"),

        // Nourish (5)
        PactLibraryTask(id: "nourish.water", category: .nourish, title: "Water 64 oz", kind: .water, targetValue: 64, stepValue: 8, symbolName: "drop.fill"),
        PactLibraryTask(id: "nourish.veg", category: .nourish, title: "Two servings of veg", kind: .check, targetValue: 1, stepValue: 1, symbolName: "leaf.fill"),
        PactLibraryTask(id: "nourish.cook", category: .nourish, title: "Cook at home", kind: .check, targetValue: 1, stepValue: 1, symbolName: "fork.knife"),
        PactLibraryTask(id: "nourish.nosugar", category: .nourish, title: "No sugary drinks", kind: .check, targetValue: 1, stepValue: 1, symbolName: "cup.and.saucer"),
        PactLibraryTask(id: "nourish.noalcohol", category: .nourish, title: "No alcohol", kind: .check, targetValue: 1, stepValue: 1, symbolName: "sparkles"),

        // Mind (5)
        PactLibraryTask(id: "mind.read", category: .mind, title: "Read 10 pages", kind: .pages, targetValue: 10, stepValue: 5, symbolName: "book.closed.fill"),
        PactLibraryTask(id: "mind.nightjournal", category: .mind, title: "Night journal", kind: .check, targetValue: 1, stepValue: 1, symbolName: "moon.stars.fill"),
        PactLibraryTask(id: "mind.meditate", category: .mind, title: "Meditate 10 min", kind: .minutes, targetValue: 10, stepValue: 5, symbolName: "wind"),
        PactLibraryTask(id: "mind.morningpages", category: .mind, title: "Morning pages", kind: .check, targetValue: 1, stepValue: 1, symbolName: "sunrise.fill"),
        PactLibraryTask(id: "mind.gratitude", category: .mind, title: "Gratitude ×3", kind: .check, targetValue: 1, stepValue: 1, symbolName: "heart.text.square"),

        // Glow (5)
        PactLibraryTask(id: "glow.skincare", category: .glow, title: "Skincare routine", kind: .check, targetValue: 1, stepValue: 1, symbolName: "drop.circle.fill"),
        PactLibraryTask(id: "glow.sleep", category: .glow, title: "In bed by 11", kind: .check, targetValue: 1, stepValue: 1, symbolName: "bed.double.fill"),
        PactLibraryTask(id: "glow.photo", category: .glow, title: "Daily journal snapshot", kind: .check, targetValue: 1, stepValue: 1, symbolName: "camera.fill"),
        PactLibraryTask(id: "glow.outfit", category: .glow, title: "Outfit I love", kind: .check, targetValue: 1, stepValue: 1, symbolName: "hanger"),
        PactLibraryTask(id: "glow.spf", category: .glow, title: "Morning SPF", kind: .check, targetValue: 1, stepValue: 1, symbolName: "sun.max.fill"),

        // Digital (5)
        PactLibraryTask(id: "digital.nophone", category: .digital, title: "No phone last hour", kind: .check, targetValue: 1, stepValue: 1, symbolName: "iphone.slash"),
        PactLibraryTask(id: "digital.social", category: .digital, title: "Social apps < 30 min", kind: .check, targetValue: 1, stepValue: 1, symbolName: "hourglass"),
        PactLibraryTask(id: "digital.meals", category: .digital, title: "No phone at meals", kind: .check, targetValue: 1, stepValue: 1, symbolName: "fork.knife.circle"),
        PactLibraryTask(id: "digital.inbox", category: .digital, title: "Inbox zero", kind: .check, targetValue: 1, stepValue: 1, symbolName: "tray.full.fill"),
        PactLibraryTask(id: "digital.walk", category: .digital, title: "Screen-free walk 20 min", kind: .minutes, targetValue: 20, stepValue: 10, symbolName: "figure.walk")
    ]

    static func tasks(in category: PactTaskCategory) -> [PactLibraryTask] {
        allTasks.filter { $0.category == category }
    }

    static func task(id: String) -> PactLibraryTask {
        allTasks.first { $0.id == id } ?? allTasks[0]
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

    /// Builds a tailored starter commitment list from template + binary quiz choices (capped at 6).
    static func buildCommitments(template: PactTemplateKind, answers: PactQuizAnswers) -> [PactCommitmentDraft] {
        let moveTask = task(id: answers.movementStyle == "gym" ? "move.workout" : "move.pilates")
        let journalTask = task(id: answers.prefersMorningReminder ? "mind.morningpages" : "mind.nightjournal")
        let morningRitual = PactCommitmentDraft(
            title: answers.morningPour == "matcha" ? "Mindful matcha ritual" : "Mindful coffee ritual",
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
}
