import SwiftUI
import SwiftData

/// Root 3-Tab Soft Journal Shell with Floating Capsule Dock (`Today` · `Journey`/`Seals` · `Pacts`/`Me`),
/// Dual Visual Theme (`A · Editorial` default / `B · Soft Girl`), 16-Screen Onboarding Gate & QA Routing.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store
    @Query(sort: \Pact.createdAt, order: .reverse) private var pacts: [Pact]

    @AppStorage("hasCompletedPactOnboarding") private var hasCompletedOnboarding: Bool = false
    @AppStorage("pactVisualTheme") private var visualThemeRaw: String = PactVisualTheme.editorial.rawValue

    @State private var selectedTab: PactRootTab = .today
    @State private var selectedPactID: UUID?
    @State private var showingPaywall: Bool = false
    @State private var showingShareCard: Bool = false
    @State private var showingNewPactSheet: Bool = false
    @State private var showingCelebration: Bool = false
    @State private var qaInitialOnboardingStep: Int? = nil
    @State private var didApplyQAArgs: Bool = false

    private var visualTheme: PactVisualTheme {
        PactVisualTheme(rawValue: visualThemeRaw) ?? .editorial
    }

    private var activePact: Pact? {
        if let id = selectedPactID, let found = pacts.first(where: { $0.id == id }) {
            return found
        }
        return pacts.first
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
                                onOpenPaywall: { openPaywall(trigger: "journey_day_eight_gate") }
                            )
                        case .pacts:
                            PactsLibraryView(
                                pacts: pacts,
                                theme: visualTheme,
                                selectedPactID: $selectedPactID,
                                onRequestNewPact: handleNewPactTap,
                                onOpenPaywall: { openPaywall(trigger: "pacts_upgrade") }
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
                    PactShareCardSheet(pact: pact)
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
                selectedPactID = pacts.first?.id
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

    private func openShareCard(for pact: Pact) {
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
        if let themeIdx = args.firstIndex(of: "-qaTheme"), args.indices.contains(themeIdx + 1) {
            let t = args[themeIdx + 1].lowercased()
            if t == "softgirl" || t == "b" {
                visualThemeRaw = PactVisualTheme.softGirl.rawValue
            } else if t == "editorial" || t == "a" {
                visualThemeRaw = PactVisualTheme.editorial.rawValue
            }
        }

        if args.contains("-qaSeedSample") {
            if !pacts.contains(where: { $0.isSample }) {
                let sample = SamplePactData.createDay14SamplePact()
                modelContext.insert(sample)
                try? modelContext.save()
                selectedPactID = sample.id
            } else {
                selectedPactID = pacts.first(where: { $0.isSample })?.id
            }
            hasCompletedOnboarding = true
        }

        if let screenIdx = args.firstIndex(of: "-qaScreen"), args.indices.contains(screenIdx + 1) {
            let screen = args[screenIdx + 1].lowercased()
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
            case "onboarding_sealpick":
                qaInitialOnboardingStep = 11
                hasCompletedOnboarding = false
            case "onboarding_sign":
                qaInitialOnboardingStep = 12
                hasCompletedOnboarding = false
            case "onboarding_reminder":
                qaInitialOnboardingStep = 13
                hasCompletedOnboarding = false
            case "onboarding_letter":
                qaInitialOnboardingStep = 14
                hasCompletedOnboarding = false
            case "onboarding_attribution":
                qaInitialOnboardingStep = 15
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
            case "sharecard":
                selectedTab = .journey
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
}
