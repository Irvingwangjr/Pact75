import SwiftUI
import SwiftData

/// Root 3-Tab Soft Journal Shell with Floating Capsule Dock (`Today` · `Journey`/`Seals` · `Pacts`/`Me`),
/// Keepsake journal, quick setup and QA routing.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store
    @Query(sort: \Pact.createdAt, order: .reverse) private var pacts: [Pact]

    @AppStorage("hasCompletedPactOnboarding") private var hasCompletedOnboarding: Bool = false

    @State private var selectedTab: PactRootTab = .today
    @State private var selectedPactID: UUID?
    @State private var showingPaywall: Bool = false
    @State private var showingShareCard: Bool = false
    @State private var shareCardInitialLayout: PactShareCardLayout = .sweetPromise
    @State private var showingPhotoAlbum: Bool = false
    @State private var showingClosingPage: Bool = false
    @State private var showingNewPactSheet: Bool = false
    @State private var showingCelebration: Bool = false
    @State private var qaInitialOnboardingStep: Int? = nil
    @State private var didApplyQAArgs: Bool = false

    private var visualTheme: PactVisualTheme {
        .editorial
    }

    private var activePact: Pact? {
        if let id = selectedPactID, let found = pacts.first(where: { $0.id == id }) {
            return found
        }
        return pacts.first(where: { $0.isActive }) ?? pacts.first
    }

    var body: some View {
        Group {
            if !hasCompletedOnboarding || pacts.isEmpty {
                PactOnboardingView(
                    isModalCreation: false,
                    initialStepOverride: qaInitialOnboardingStep
                ) { created in
                    selectedPactID = created.id
                    hasCompletedOnboarding = true
                    selectedTab = .today
                }
            } else if let pact = activePact {
                ZStack(alignment: .bottom) {
                    Group {
                        switch selectedTab {
                        case .today:
                            TodayPactView(
                                pact: pact,
                                theme: visualTheme,
                                showingCelebration: $showingCelebration,
                                onOpenPaywall: { openPaywall(trigger: "day_eight_gate") },
                                onOpenShareCard: { openShareCard(for: pact) },
                                onOpenClosingPage: { showingClosingPage = true },
                                onRequestNewPact: handleNewPactTap,
                                onNavigateToJourney: {
                                    showingCelebration = false
                                    withAnimation(.snappy(duration: 0.24)) {
                                        selectedTab = .journey
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                                        PactHaptics.wallNewSeal()
                                    }
                                }
                            )
                        case .journey:
                            JourneyGridView(
                                pact: pact,
                                theme: visualTheme,
                                onOpenShareCard: { openShareCard(for: pact) },
                                onOpenPaywall: { openPaywall(trigger: "journey_day_eight_gate") },
                                onOpenPhotoAlbum: { showingPhotoAlbum = true },
                                onOpenClosingPage: { showingClosingPage = true }
                            )
                        case .pacts:
                            PactsLibraryView(
                                pacts: pacts,
                                theme: visualTheme,
                                selectedPactID: $selectedPactID,
                                onRequestNewPact: handleNewPactTap,
                                onOpenPaywall: { openPaywall(trigger: "pacts_upgrade") },
                                onOpenClosingPage: { showingClosingPage = true }
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if !showingCelebration {
                        FloatingCapsuleTabBar(
                            selectedTab: $selectedTab,
                            theme: visualTheme,
                            accentColor: PactPalette.color(forHex: pact.sealColorHex)
                        )
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .tint(PactPalette.color(forHex: pact.sealColorHex))
                .sheet(isPresented: $showingPaywall) {
                    PaywallView()
                }
                .sheet(isPresented: $showingShareCard) {
                    PactShareCardSheet(pact: pact, initialLayout: shareCardInitialLayout)
                }
                .sheet(isPresented: $showingPhotoAlbum) {
                    PrivatePhotoAlbumView(pact: pact, onOpenPaywall: {
                        showingPhotoAlbum = false
                        openPaywall(trigger: "album_day_eight_gate")
                    })
                }
                .sheet(isPresented: $showingClosingPage) {
                    ClosingPageView(
                        pact: pact,
                        onOpenShareCard: { openShareCard(for: pact) },
                        onOpenPaywall: {
                            showingClosingPage = false
                            openPaywall(trigger: "closing_day_eight_gate")
                        },
                        onRequestNewPact: handleNewPactTap
                    )
                }
                .sheet(isPresented: $showingNewPactSheet) {
                    PactOnboardingView(
                        isModalCreation: true,
                        onComplete: { created in
                            selectedPactID = created.id
                            showingNewPactSheet = false
                            selectedTab = .today
                        },
                        onCancel: {
                            showingNewPactSheet = false
                        }
                    )
                }
            }
        }
        .preferredColorScheme(.light)
        .onAppear {
            if selectedPactID == nil {
                selectedPactID = (pacts.first(where: { $0.isActive }) ?? pacts.first)?.id
            }
            applyQALaunchArgumentsIfNeeded()
        }
    }

    private func handleNewPactTap() {
        let nonSampleActiveCount = pacts.filter { $0.isActive && !$0.isSample }.count
        if !store.isPro && nonSampleActiveCount >= 1 {
            openPaywall(trigger: "multi_pact")
        } else {
            showingNewPactSheet = true
        }
    }

    private func openPaywall(trigger: String) {
        PactTelemetry.track("paywall_shown", properties: ["trigger": trigger])
        showingPaywall = true
    }

    private func openShareCard(for pact: Pact, layout: PactShareCardLayout = .sweetPromise) {
        shareCardInitialLayout = layout
        if !pact.isSample {
            let snap = PactCalendarEngine.buildSnapshot(pact: pact)
            PactTelemetry.track("share_card_opened", properties: [
                "day_number": snap.currentDayNumber,
                "completed_days": snap.completedDaysCount
            ])
        }
        showingShareCard = true
    }

    /// Supports deterministic Simulator Visual QA & XCUITest launch arguments.
    private func applyQALaunchArgumentsIfNeeded() {
        guard !didApplyQAArgs else { return }
        didApplyQAArgs = true

        let args = ProcessInfo.processInfo.arguments
        let requestedScreen: String? = {
            guard let screenIdx = args.firstIndex(of: "-qaScreen"), args.indices.contains(screenIdx + 1) else {
                return nil
            }
            return args[screenIdx + 1].lowercased()
        }()

        if args.contains("-qaSeedSample") {
            #if targetEnvironment(simulator)
            if requestedScreen == "amend_editable" {
                let sample = makeEditableAmendQASamplePact()
                modelContext.insert(sample)
                try? modelContext.save()
                selectedPactID = sample.id
                hasCompletedOnboarding = true
                selectedTab = .pacts
                return
            }
            #endif

            let sample: Pact
            if requestedScreen == "closing" {
                sample = SamplePactData.createFinishedDay75SamplePact(isActive: true)
                SamplePactData.seedQASamplePhotos(for: sample)
                modelContext.insert(sample)
                try? modelContext.save()
            } else if requestedScreen == "archived" {
                sample = SamplePactData.createFinishedDay75SamplePact(isActive: false)
                SamplePactData.seedQASamplePhotos(for: sample)
                modelContext.insert(sample)
                try? modelContext.save()
            } else if let existing = pacts.first(where: { $0.isSample }) {
                sample = existing
                if requestedScreen == "album" {
                    SamplePactData.seedQASamplePhotos(for: sample)
                    try? modelContext.save()
                }
            } else {
                sample = SamplePactData.createDay14SamplePact()
                if requestedScreen == "album" {
                    SamplePactData.seedQASamplePhotos(for: sample)
                }
                modelContext.insert(sample)
                try? modelContext.save()
            }
            if requestedScreen == "sealcelebration" || requestedScreen == "sharecard_sweet" {
                let todayKey = PactCalendarEngine.dateKey(from: Date())
                if let log = sample.dayLog(for: todayKey) {
                    let goals = sample.goalsByDate()(todayKey)
                    for goal in goals {
                        log.setValue(goal.kind == .avoid ? 0 : goal.targetValue, for: goal.id)
                    }
                    PactCalendarEngine.syncStatus(for: log, commitments: goals)
                    try? modelContext.save()
                }
            }
            selectedPactID = sample.id
            hasCompletedOnboarding = true
        }

        if let screen = requestedScreen {
            switch screen {
            case "onboarding":
                qaInitialOnboardingStep = 0
                hasCompletedOnboarding = false
            case "onboarding_quiz":
                qaInitialOnboardingStep = 1
                hasCompletedOnboarding = false
            case "onboarding_persona":
                qaInitialOnboardingStep = 9
                hasCompletedOnboarding = false
            case "onboarding_editor":
                qaInitialOnboardingStep = 10
                hasCompletedOnboarding = false
            case "onboarding_duration":
                qaInitialOnboardingStep = 8
                hasCompletedOnboarding = false
            case "onboarding_sign":
                qaInitialOnboardingStep = 12
                hasCompletedOnboarding = false
            case "onboarding_last_question":
                qaInitialOnboardingStep = 7
                hasCompletedOnboarding = false
            case "onboarding_letter":
                qaInitialOnboardingStep = 14
                hasCompletedOnboarding = false
            case "today":
                selectedTab = .today
            case "sealcelebration":
                selectedTab = .today
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showingCelebration = true
                }
            case "journey":
                selectedTab = .journey
            case "album":
                selectedTab = .journey
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showingPhotoAlbum = true
                }
            case "closing":
                selectedTab = .journey
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showingClosingPage = true
                }
            case "archived":
                selectedTab = .pacts
            case "sharecard":
                selectedTab = .journey
                shareCardInitialLayout = .postcard
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showingShareCard = true
                }
            case "sharecard_blue":
                selectedTab = .journey
                shareCardInitialLayout = .seaBlue
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showingShareCard = true
                }
            case "sharecard_sweet":
                selectedTab = .journey
                shareCardInitialLayout = .sweetPromise
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showingShareCard = true
                }
            case "pacts":
                selectedTab = .pacts
            case "paywall":
                selectedTab = .pacts
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showingPaywall = true
                }
            default:
                break
            }
        }
    }

    #if targetEnvironment(simulator)
    /// Deterministic editable (non-cooldown) pact fixture for UI testing amendment copy cleanup:
    /// includes workout, water and reading presets, a checkbox, and a custom-numbered timer task.
    private func makeEditableAmendQASamplePact() -> Pact {
        let today = PactCalendarEngine.dateKey(from: Date())
        let start = PactCalendarEngine.addingDays(-6, to: today)
        let pact = Pact(
            title: String(localized: "sample.pact.title"),
            targetDays: 75,
            startDateKey: start,
            isActive: true,
            isSample: true,
            sealColorHex: PactSealColor.rose.rawValue
        )
        let workoutPreset = PactCommitment(
            title: String(localized: "task.move.workout"),
            kind: .minutes,
            targetValue: 45,
            stepValue: 15,
            symbolName: "dumbbell.fill",
            sortOrder: 0,
            pact: pact
        )
        let waterPreset = PactCommitment(
            title: String(localized: "task.nourish.water"),
            kind: .water,
            targetValue: 64,
            stepValue: 8,
            symbolName: "drop.fill",
            sortOrder: 1,
            pact: pact
        )
        let readingPreset = PactCommitment(
            title: String(localized: "task.mind.read"),
            kind: .pages,
            targetValue: 10,
            stepValue: 5,
            symbolName: "book.closed.fill",
            sortOrder: 2,
            pact: pact
        )
        let existingCheck = PactCommitment(
            title: String(localized: "task.mind.morningpages"),
            kind: .check,
            targetValue: 1,
            stepValue: 1,
            symbolName: "sunrise.fill",
            sortOrder: 3,
            pact: pact
        )
        let customMinutes = PactCommitment(
            title: "Custom 25 min run",
            kind: .minutes,
            targetValue: 25,
            stepValue: 5,
            symbolName: "figure.run",
            sortOrder: 4,
            pact: pact
        )
        pact.commitments = [workoutPreset, waterPreset, readingPreset, existingCheck, customMinutes]
        return pact
    }
    #endif
}
