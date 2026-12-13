import SwiftUI
import SwiftData

/// Keepsake v1 Native Onboarding:
/// - Default fast route: Welcome -> Duration -> 3–7 Editable Daily Promises -> Review & Tap Sign -> Day 1 directly.
/// - Optional skippable secondary quiz (content recommendations only, Skip throughout, last step "See my match").
/// - Preserves rose & sage editorial paper theme throughout (no style selector) and optional sealed letter to final day.
struct PactOnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue

    var isModalCreation: Bool = false
    var initialStepOverride: Int? = nil
    var onComplete: (Pact) -> Void
    var onCancel: (() -> Void)? = nil

    private enum OnboardingStep: Equatable {
        case welcome
        case duration
        case promises
        case review
        case guidedQuiz(Int)
        case guidedMatch

        var telemetryName: String {
            switch self {
            case .welcome: return "welcome"
            case .duration: return "duration"
            case .promises: return "promises"
            case .review: return "review"
            case .guidedQuiz(let idx): return "quiz_\(idx)"
            case .guidedMatch: return "match"
            }
        }
    }

    private let minPromises = 3
    private let maxPromises = PactTaskLibrary.maxCommitmentsPerPact
    private let durationChoices = [30, 60, 75, 90]
    private let quizQuestions = [
        String(localized: "fit.why"), String(localized: "fit.progress"),
        String(localized: "fit.busy"), String(localized: "fit.time")
    ]
    private let choices = [
        [String(localized: "fit.love"), String(localized: "fit.measure"), String(localized: "fit.room")],
        [String(localized: "fit.memories"), String(localized: "fit.number"), String(localized: "fit.small")],
        [String(localized: "fit.reason"), String(localized: "fit.list"), String(localized: "fit.breath")],
        [String(localized: "fit.breakfast"), String(localized: "fit.lunch"), String(localized: "fit.bed"), String(localized: "common.off")]
    ]

    @State private var step: OnboardingStep = .welcome

    // Core Pact Draft State
    @State private var targetDays: Int = 75
    @State private var startOption: PactStartOption = .today
    @State private var drafts: [PactCommitmentDraft] = PactOnboardingView.defaultPromises()
    @State private var displayName: String = ""
    @State private var initialBounce: CGFloat = 1.0
    @State private var letterText: String = ""
    @State private var showOptionalLetter: Bool = false
    @State private var showingPromiseLibrary: Bool = false
    @State private var didCompletePact: Bool = false

    // Optional Secondary Quiz State (content recommendations only)
    @State private var picks = [0, 0, 0, 2]
    @State private var usedGuidedMatch: Bool = false
    @State private var enteredFromGuidedMatch: Bool = false

    private let activeSealColor: Color = PactPalette.waxTerracotta

    private var waterUnit: WaterUnit {
        WaterUnit(rawValue: waterUnitRaw) ?? .oz
    }

    // Majority wins. A three-way tie follows the progress preference.
    private var match: Int {
        picks[0] == picks[2] ? picks[0] : picks[1]
    }

    private var resolvedPersona: PactPersona {
        [PactPersona.softRomantic, .mainCharacter, .quietAchiever][match]
    }

    private var recommendedPromises: [PactCommitmentDraft] {
        var goals = Self.defaultPromises()
        if match == 0 {
            goals[2] = PactCommitmentDraft(title: String(localized: "fit.line"), kind: .check, symbolName: "pencil")
        } else if match == 2 {
            goals[0] = PactCommitmentDraft(title: String(localized: "fit.tea"), kind: .check, symbolName: "cup.and.saucer")
            goals[2] = PactCommitmentDraft(title: String(localized: "fit.phone"), kind: .check, symbolName: "moon")
        }
        return goals
    }

    private var initialLetter: String {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.first.map { String($0).uppercased() } ?? "P"
    }

    private var startDateKey: String {
        startOption.resolveStartDateKey()
    }

    private var endDateKey: String {
        PactCalendarEngine.addingDays(targetDays - 1, to: startDateKey)
    }

    private var pactTitle: String {
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            return String(format: String(localized: "onboarding.pactTitle.unnamedFormat"), targetDays)
        }
        return String(format: String(localized: "onboarding.pactTitle.namedFormat"), name, targetDays)
    }

    private var canContinueFromPromises: Bool {
        drafts.count >= minPromises
            && drafts.count <= maxPromises
            && drafts.allSatisfy { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private var hasNonDefaultPromises: Bool {
        let defaults = Self.defaultPromises()
        guard drafts.count == defaults.count else { return true }
        return zip(drafts, defaults).contains { a, b in
            a.title != b.title || a.kind != b.kind || abs(a.targetValue - b.targetValue) > 0.01
        }
    }

    static func defaultPromises() -> [PactCommitmentDraft] {
        [
            PactCommitmentDraft(
                title: String(localized: "quick.default.walk"),
                kind: .minutes,
                targetValue: 20,
                stepValue: 5,
                symbolName: "figure.walk"
            ),
            PactCommitmentDraft(
                title: String(localized: "quick.default.read"),
                kind: .pages,
                targetValue: 10,
                stepValue: 5,
                symbolName: "book.closed.fill"
            ),
            PactCommitmentDraft(
                title: String(localized: "quick.default.water"),
                kind: .water,
                targetValue: 64,
                stepValue: 8,
                symbolName: "drop.fill"
            )
        ]
    }

    var body: some View {
        ZStack {
            PactPalette.paperCanvas.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        stepContent
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, step == .welcome ? 8 : 10)
                    .padding(.bottom, 24)
                }
                .scrollDismissesKeyboard(.interactively)

                bottomActionBar
            }
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: $showingPromiseLibrary) {
            QuickPromiseLibrarySheet(drafts: $drafts, maxPromises: maxPromises)
        }
        .onAppear {
            applyStepOverride(initialStepOverride)
            PactTelemetry.track("onboarding_step_viewed", properties: ["step": step.telemetryName])
        }
        .onChange(of: initialStepOverride) { _, newOverride in
            applyStepOverride(newOverride)
        }
        .onChange(of: step) { _, newStep in
            PactTelemetry.track("onboarding_step_viewed", properties: ["step": newStep.telemetryName])
        }
    }

    // MARK: - Top Navigation Bar

    @ViewBuilder
    private var headerBar: some View {
        if step == .welcome {
            if isModalCreation, let onCancel {
                HStack {
                    Button {
                        onCancel()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(PactPalette.inkPrimary)
                            .frame(width: 44, height: 44, alignment: .leading)
                    }
                    .accessibilityLabel(String(localized: "common.close"))
                    .accessibilityIdentifier("onboardingCloseButton")
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
            }
        } else {
            HStack(spacing: 12) {
                Button {
                    PactHaptics.tick()
                    goBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .frame(width: 44, height: 44, alignment: .leading)
                }
                .accessibilityLabel(String(localized: "common.back"))
                .accessibilityIdentifier("onboardingBackButton")

                Spacer()

                progressIndicator

                Spacer()

                if isGuidedRouteStep {
                    Button {
                        PactHaptics.tick()
                        skipGuidedRoute()
                    } label: {
                        Text(String(localized: "common.skip"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(PactPalette.inkSecondary)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                    }
                    .accessibilityIdentifier("onboardingSkipButton")
                } else {
                    Spacer().frame(width: 44, height: 44)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 4)
        }
    }

    private var isGuidedRouteStep: Bool {
        switch step {
        case .guidedQuiz, .guidedMatch:
            return true
        case .welcome, .duration, .promises, .review:
            return false
        }
    }

    @ViewBuilder
    private var progressIndicator: some View {
        switch step {
        case .duration:
            stepProgressBar(current: 1, total: 3)
        case .promises:
            stepProgressBar(current: 2, total: 3)
        case .review:
            stepProgressBar(current: 3, total: 3)
        case .guidedQuiz(let index):
            stepProgressBar(current: index + 1, total: quizQuestions.count)
        case .guidedMatch:
            stepProgressBar(current: quizQuestions.count, total: quizQuestions.count)
        case .welcome:
            EmptyView()
        }
    }

    private func stepProgressBar(current: Int, total: Int) -> some View {
        let ratio = max(0, min(1, CGFloat(current) / CGFloat(max(1, total))))
        return VStack(spacing: 4) {
            Text("\(current) / \(total)")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(PactPalette.inkSecondary)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(PactPalette.paperRule)
                    Capsule()
                        .fill(activeSealColor)
                        .frame(width: geo.size.width * ratio)
                        .animation(
                            PactMotion.transition(reduceMotion: reduceMotion, standard: .snappy(duration: 0.22)),
                            value: current
                        )
                }
            }
            .frame(width: 120, height: 5)
        }
    }

    // MARK: - Step Router

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case .welcome:
            welcomeScreen
        case .duration:
            durationScreen
        case .promises:
            promisesScreen
        case .review:
            reviewAndSignScreen
        case .guidedQuiz(let index):
            let clamped = max(0, min(quizQuestions.count - 1, index))
            guidedQuestion(clamped)
        case .guidedMatch:
            guidedMatchScreen
        }
    }

    // MARK: - Welcome Screen

    private var welcomeScreen: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 8) {
                WaxSealView(size: 30, color: activeSealColor, label: "75", seed: 75)
                Text("Pact75")
                    .font(PactFonts.frauncesBold(17))
                    .foregroundStyle(activeSealColor)
            }
            .padding(.top, isModalCreation ? 4 : 12)

            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .background(PactPalette.paperElevated)
                .overlay {
                    Image("JournalCoast")
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "quick.welcome.title"))
                    .font(PactFonts.frauncesBold(34))
                    .foregroundStyle(PactPalette.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(String(localized: "quick.welcome.subtitle"))
                    .font(PactFonts.interRegular(15))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Step 1: Duration & Start Date

    private var durationScreen: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "quick.duration.title"))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(String(localized: "quick.duration.subtitle"))
                    .font(PactFonts.interRegular(15))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(durationChoices, id: \.self) { days in
                    let selected = targetDays == days
                    Button {
                        PactHaptics.selection()
                        targetDays = days
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .top) {
                                Text("\(days)")
                                    .font(PactFonts.frauncesBold(30))
                                    .monospacedDigit()
                                    .foregroundStyle(selected ? activeSealColor : PactPalette.inkPrimary)
                                Spacer()
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .font(.body)
                                    .foregroundStyle(selected ? activeSealColor : PactPalette.paperRule)
                            }

                            Text(String(format: String(localized: "quick.duration.daysLabelFormat"), days))
                                .font(PactFonts.interSemiBold(14))
                                .foregroundStyle(PactPalette.inkPrimary)

                            Text(durationNote(for: days))
                                .font(PactFonts.interRegular(12))
                                .foregroundStyle(PactPalette.inkSecondary)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .paperSheet(
                            fill: selected ? PactPalette.waxTerracottaSoft : PactPalette.paperCard,
                            border: selected ? activeSealColor : PactPalette.paperRule,
                            cornerRadius: 16,
                            padding: 14
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("durationOption_\(days)")
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "onboarding.schedule.startLabel"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)

                HStack(spacing: 8) {
                    ForEach(PactStartOption.allCases) { opt in
                        let selected = startOption == opt
                        Button {
                            PactHaptics.selection()
                            startOption = opt
                        } label: {
                            Text(opt.title)
                                .font(PactFonts.interSemiBold(14))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .foregroundStyle(selected ? .white : PactPalette.inkPrimary)
                                .padding(.horizontal, 6)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 44)
                                .background(
                                    selected ? PactPalette.inkPrimary : PactPalette.paperCard,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(selected ? Color.clear : PactPalette.paperRule, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("startOption_\(opt.rawValue)")
                    }
                }

                Text(
                    String(
                        format: String(localized: "onboarding.dateSpanFormat"),
                        targetDays,
                        PactCalendarEngine.shortLabel(for: startDateKey),
                        PactCalendarEngine.shortLabel(for: endDateKey)
                    )
                )
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(PactPalette.inkSecondary)
            }
        }
    }

    private func durationNote(for days: Int) -> String {
        switch days {
        case 30: return String(localized: "quick.duration.30.note")
        case 60: return String(localized: "quick.duration.60.note")
        case 75: return String(localized: "quick.duration.75.note")
        default: return String(localized: "quick.duration.90.note")
        }
    }

    // MARK: - Step 2: 3–7 Editable Daily Promises

    private var promisesScreen: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "quick.promises.title"))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)

                Text(String(localized: "quick.promises.subtitle"))
                    .font(PactFonts.interRegular(15))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Text(String(format: String(localized: "quick.promises.countFormat"), drafts.count))
                    .font(PactFonts.interSemiBold(13))
                    .monospacedDigit()
                    .foregroundStyle(PactPalette.inkSecondary)

                Spacer()

                if hasNonDefaultPromises {
                    Button {
                        PactHaptics.tick()
                        usedGuidedMatch = false
                        drafts = Self.defaultPromises()
                    } label: {
                        Text(String(localized: "quick.promises.resetDefaults"))
                            .font(PactFonts.interSemiBold(13))
                            .foregroundStyle(activeSealColor)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("resetDefaultPromisesButton")
                }
            }

            if drafts.count >= maxPromises {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(PactPalette.pauseAmber)
                    Text(String(localized: "quick.promises.maxHint"))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(PactPalette.inkPrimary)
                }
                .paperSheet(fill: PactPalette.pauseSoft, border: PactPalette.pauseAmber.opacity(0.35), cornerRadius: 12, padding: 10)
            } else if drafts.count <= minPromises {
                Text(String(localized: "quick.promises.minHint"))
                    .font(PactFonts.interRegular(12))
                    .foregroundStyle(PactPalette.inkMuted)
            }

            VStack(spacing: 0) {
                ForEach(Array(drafts.enumerated()), id: \.element.id) { idx, item in
                    promiseRow(item: item, index: idx)

                    if idx < drafts.count - 1 {
                        Divider().overlay(PactPalette.paperRule).padding(.leading, 62)
                    }
                }
            }
            .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
            )

            if drafts.count < maxPromises {
                Button {
                    PactHaptics.tick()
                    showingPromiseLibrary = true
                } label: {
                    Label(String(localized: "quick.promises.addCTA"), systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(activeSealColor)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 48)
                        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(activeSealColor.opacity(0.45), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("openTaskLibraryButton")
            }
        }
    }

    private func promiseRow(item: PactCommitmentDraft, index: Int) -> some View {
        let cat = PactTaskLibrary.category(for: item)
        return HStack(spacing: 12) {
            Text(cat.shortBadge)
                .font(PactFonts.interBold(10))
                .foregroundStyle(Color(pactHex: cat.badgeInkHex))
                .frame(width: 36, height: 34)
                .background(Color(pactHex: cat.badgeTintHex), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                TextField(String(localized: "quick.promises.namePlaceholder"), text: titleBinding(for: item.id))
                    .font(PactFonts.interMedium(15))
                    .foregroundStyle(PactPalette.inkPrimary)
                    .submitLabel(.done)
                    .accessibilityIdentifier("promiseTitleField_\(index)")

                Text(commitmentMetaLabel(item))
                    .font(PactFonts.interRegular(12))
                    .monospacedDigit()
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 4)

            if item.kind == .water || item.kind == .pages || item.kind == .minutes {
                HStack(spacing: 6) {
                    Button {
                        adjustTarget(id: item.id, delta: -item.stepValue)
                    } label: {
                        Image(systemName: "minus")
                            .font(.caption.weight(.bold))
                            .frame(width: 30, height: 30)
                            .background(PactPalette.paperElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("promiseMinus_\(index)")

                    Button {
                        adjustTarget(id: item.id, delta: item.stepValue)
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption.weight(.bold))
                            .frame(width: 30, height: 30)
                            .background(PactPalette.paperElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("promisePlus_\(index)")
                }
                .foregroundStyle(PactPalette.inkPrimary)
                .fixedSize(horizontal: true, vertical: false)
            }

            if drafts.count > minPromises {
                Button {
                    removePromise(id: item.id)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(PactPalette.inkMuted.opacity(0.75))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "common.remove"))
                .accessibilityIdentifier("promiseRemove_\(index)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    // MARK: - Step 3: Review & Tap Sign -> Day 1

    private var reviewAndSignScreen: some View {
        let trimmedLetter = letterText.trimmingCharacters(in: .whitespacesAndNewlines)
        let openDateLabel = PactCalendarEngine.shortLabel(for: endDateKey)

        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "quick.review.title"))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)

                Text(String(localized: "quick.review.subtitle"))
                    .font(PactFonts.interRegular(15))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Contract Summary Card (single flat paper sheet, zero nested cards)
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    WaxSealView(
                        size: 54,
                        color: activeSealColor,
                        label: initialLetter,
                        italicLabel: true,
                        seed: initialLetter.hashValue
                    )
                    .scaleEffect(initialBounce)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(pactTitle)
                            .font(PactTypography.sectionHeading)
                            .foregroundStyle(PactPalette.inkPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(
                            String(
                                format: String(localized: "onboarding.dateSpanFormat"),
                                targetDays,
                                PactCalendarEngine.shortLabel(for: startDateKey),
                                openDateLabel
                            )
                        )
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(PactPalette.inkSecondary)
                    }
                }

                Divider().overlay(PactPalette.paperRule)

                VStack(alignment: .leading, spacing: 9) {
                    ForEach(drafts) { item in
                        HStack(spacing: 10) {
                            Image(systemName: item.symbolName)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(PactPalette.sageForest)
                                .frame(width: 18)
                            Text(item.title)
                                .font(PactFonts.interMedium(14))
                                .foregroundStyle(PactPalette.inkPrimary)
                            Spacer(minLength: 8)
                            Text(commitmentMetaLabel(item))
                                .font(PactFonts.interRegular(12))
                                .monospacedDigit()
                                .foregroundStyle(PactPalette.inkSecondary)
                        }
                    }
                }

                Divider().overlay(PactPalette.paperRule)

                VStack(alignment: .leading, spacing: 6) {
                    Text(String(localized: "quick.review.nameLabel"))
                        .font(PactFonts.interSemiBold(12))
                        .foregroundStyle(PactPalette.inkSecondary)

                    TextField(String(localized: "onboarding.name.placeholder"), text: $displayName)
                        .font(PactFonts.frauncesMedium(19))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(PactPalette.paperCanvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                        )
                        .accessibilityIdentifier("onboardingNameField")
                        .onChange(of: displayName) { _, _ in
                            guard !reduceMotion else { return }
                            initialBounce = 0.90
                            withAnimation(PactMotion.initialBounceSpring) {
                                initialBounce = 1.0
                            }
                        }
                }
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 16)

            // Optional Letter to Future You (preserved cleanly as a sibling paper sheet)
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    PactHaptics.tick()
                    withAnimation(PactMotion.transition(reduceMotion: reduceMotion, standard: .snappy(duration: 0.22))) {
                        showOptionalLetter.toggle()
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "envelope")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(activeSealColor)

                        Text(String(format: String(localized: "quick.review.letterToggleFormat"), targetDays))
                            .font(PactFonts.interSemiBold(14))
                            .foregroundStyle(PactPalette.inkPrimary)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: 6)

                        if !trimmedLetter.isEmpty {
                            Text(String(localized: "quick.review.letterSavedBadge"))
                                .font(PactFonts.interSemiBold(11))
                                .foregroundStyle(PactPalette.sageForest)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(PactPalette.sageSoft, in: Capsule())
                        }

                        Image(systemName: showOptionalLetter ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(PactPalette.inkMuted)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("onboardingLetterToggleButton")

                if showOptionalLetter {
                    Divider().overlay(PactPalette.paperRule)

                    TextField(String(localized: "onboarding.letter.placeholder"), text: $letterText, axis: .vertical)
                        .lineLimit(3...6)
                        .font(PactFonts.interRegular(15))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .padding(12)
                        .background(PactPalette.paperCanvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                        )
                        .accessibilityIdentifier("onboardingLetterField")

                    Text(String(format: String(localized: "onboarding.letter.opensFormat"), openDateLabel))
                        .font(PactFonts.interRegular(12))
                        .foregroundStyle(PactPalette.inkMuted)
                }
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 14)
        }
    }

    // MARK: - Optional Secondary Quiz (Content Recommendations Only)

    private func guidedQuestion(_ index: Int) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(quizQuestions[index]).font(PactTypography.onboardingTitle)
                .foregroundStyle(PactPalette.inkPrimary).fixedSize(horizontal: false, vertical: true)
            Color.clear.frame(height: 120)
                .overlay {
                    Image(["JournalCafe", "JournalCoast", "JournalTrail", "JournalBook"][index])
                        .resizable().scaledToFill()
                }.clipped().accessibilityHidden(true)
            ForEach(choices[index].indices, id: \.self) { option in
                let selected = picks[index] == option
                Button {
                    picks[index] = option
                    PactHaptics.selection()
                } label: {
                    HStack(spacing: 12) {
                        Text(choices[index][option])
                            .font(.body.weight(.medium)).multilineTextAlignment(.leading)
                            .foregroundStyle(PactPalette.inkPrimary)
                        Spacer()
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(selected ? activeSealColor : PactPalette.inkMuted)
                    }
                    .frame(minHeight: 48).padding(.horizontal, 14).padding(.vertical, 4)
                    .background(selected ? PactPalette.waxTerracottaSoft : PactPalette.paperCard,
                                in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("fitChoice_\(index)_\(option)")
            }
        }
    }

    private var guidedMatchScreen: some View {
        let matched = recommendedPromises
        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "quick.match.title"))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(String(localized: "quick.match.subtitle"))
                    .font(PactFonts.interRegular(15))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            PactPersonaCardCanvas(
                displayName: displayName,
                persona: resolvedPersona,
                sealColor: activeSealColor
            )
            .accessibilityIdentifier("onboardingPersonaCard")

            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "quick.match.promisesHeading"))
                    .font(PactFonts.interSemiBold(13))
                    .foregroundStyle(PactPalette.inkSecondary)

                VStack(spacing: 0) {
                    ForEach(Array(matched.enumerated()), id: \.element.id) { idx, item in
                        HStack(spacing: 10) {
                            Image(systemName: item.symbolName)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(PactPalette.sageForest)
                                .frame(width: 20)
                            Text(item.title)
                                .font(PactFonts.interMedium(14))
                                .foregroundStyle(PactPalette.inkPrimary)
                            Spacer(minLength: 6)
                            Text(commitmentMetaLabel(item))
                                .font(PactFonts.interRegular(12))
                                .monospacedDigit()
                                .foregroundStyle(PactPalette.inkSecondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)

                        if idx < matched.count - 1 {
                            Divider().overlay(PactPalette.paperRule).padding(.leading, 44)
                        }
                    }
                }
                .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                )
            }
        }
    }

    // MARK: - Sticky Bottom Action Bar

    private var bottomActionBar: some View {
        VStack(spacing: 0) {
            Divider().overlay(PactPalette.paperRule)

            switch step {
            case .welcome:
                VStack(spacing: 10) {
                    Button {
                        PactHaptics.tap()
                        enteredFromGuidedMatch = false
                        goTo(.duration)
                    } label: {
                        Text(String(localized: "quick.welcome.primaryCTA"))
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 54)
                            .background(activeSealColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("onboardingQuickStartButton")

                    Button {
                        PactHaptics.tick()
                        goTo(.guidedQuiz(0))
                    } label: {
                        Text(String(localized: "quick.welcome.secondaryQuizCTA"))
                            .font(PactFonts.interSemiBold(15))
                            .foregroundStyle(PactPalette.inkPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 48)
                            .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("onboardingStartQuizButton")

                    Text(String(localized: "quick.welcome.footnote"))
                        .font(PactFonts.interRegular(12))
                        .foregroundStyle(PactPalette.inkMuted)
                        .multilineTextAlignment(.center)
                        .padding(.top, 2)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)

            case .duration:
                primaryBottomButton(
                    title: String(localized: "common.continue"),
                    identifier: "onboardingNextButton",
                    isEnabled: true
                ) {
                    PactHaptics.tap()
                    goTo(.promises)
                }

            case .promises:
                primaryBottomButton(
                    title: String(localized: "common.continue"),
                    identifier: "onboardingNextButton",
                    isEnabled: canContinueFromPromises
                ) {
                    PactHaptics.tap()
                    goTo(.review)
                }

            case .review:
                Button {
                    finalizeAndCreatePact()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "seal.fill")
                            .font(.subheadline.weight(.semibold))
                        Text(String(localized: "quick.review.signCTA"))
                            .font(.headline)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 54)
                    .background(activeSealColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(didCompletePact)
                .accessibilityIdentifier("onboardingSignPactButton")
                .padding(.horizontal, 20)
                .padding(.vertical, 14)

            case .guidedQuiz(let index):
                let isLast = index >= quizQuestions.count - 1
                primaryBottomButton(
                    title: isLast ? String(localized: "quick.quiz.seeMyMatch") : String(localized: "common.continue"),
                    identifier: isLast ? "onboardingSeeMyMatchButton" : "onboardingNextButton",
                    isEnabled: true
                ) {
                    PactHaptics.tap()
                    if isLast {
                        goTo(.guidedMatch)
                    } else {
                        goTo(.guidedQuiz(index + 1))
                    }
                }

            case .guidedMatch:
                VStack(spacing: 8) {
                    Button {
                        PactHaptics.tap()
                        drafts = recommendedPromises
                        usedGuidedMatch = true
                        enteredFromGuidedMatch = true
                        goTo(.duration)
                    } label: {
                        Text(String(localized: "quick.match.useCTA"))
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 52)
                            .background(activeSealColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("onboardingUseMatchButton")

                    Button {
                        PactHaptics.tick()
                        drafts = Self.defaultPromises()
                        usedGuidedMatch = false
                        enteredFromGuidedMatch = true
                        goTo(.duration)
                    } label: {
                        Text(String(localized: "quick.match.keepSimpleCTA"))
                            .font(PactFonts.interMedium(14))
                            .foregroundStyle(PactPalette.inkSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 40)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("onboardingKeepDefaultsButton")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
        }
        .background(PactPalette.paperCanvas)
    }

    private func primaryBottomButton(
        title: String,
        identifier: String,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 52)
                .background(
                    isEnabled ? activeSealColor : PactPalette.inkMuted.opacity(0.45),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityIdentifier(identifier)
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    // MARK: - Navigation & Helpers

    private func applyStepOverride(_ override: Int?) {
        guard let override else { return }
        switch override {
        case 0:
            step = .welcome
        case 1...4:
            step = .guidedQuiz(min(quizQuestions.count - 1, override - 1))
        case 7:
            step = .guidedQuiz(quizQuestions.count - 1)
        case 8:
            step = .duration
        case 9:
            step = .guidedMatch
        case 10:
            step = .promises
        case 14:
            showOptionalLetter = true
            step = .review
        default:
            step = .review
        }
    }

    private func goTo(_ next: OnboardingStep) {
        withAnimation(PactMotion.transition(reduceMotion: reduceMotion, standard: .snappy(duration: 0.22))) {
            step = next
        }
    }

    private func goBack() {
        switch step {
        case .welcome:
            break
        case .duration:
            goTo(enteredFromGuidedMatch ? .guidedMatch : .welcome)
        case .promises:
            goTo(.duration)
        case .review:
            goTo(.promises)
        case .guidedQuiz(let index):
            if index <= 0 {
                goTo(.welcome)
            } else {
                goTo(.guidedQuiz(index - 1))
            }
        case .guidedMatch:
            goTo(.guidedQuiz(quizQuestions.count - 1))
        }
    }

    private func skipGuidedRoute() {
        enteredFromGuidedMatch = false
        usedGuidedMatch = false
        drafts = Self.defaultPromises()
        goTo(.duration)
    }

    private func titleBinding(for id: UUID) -> Binding<String> {
        Binding(
            get: { drafts.first(where: { $0.id == id })?.title ?? "" },
            set: { newValue in
                if let idx = drafts.firstIndex(where: { $0.id == id }) {
                    drafts[idx].title = newValue
                }
            }
        )
    }

    private func adjustTarget(id: UUID, delta: Double) {
        guard let idx = drafts.firstIndex(where: { $0.id == id }) else { return }
        PactHaptics.tick()
        let next = max(drafts[idx].stepValue, drafts[idx].targetValue + delta)
        drafts[idx].targetValue = next
    }

    private func removePromise(id: UUID) {
        guard drafts.count > minPromises,
              let idx = drafts.firstIndex(where: { $0.id == id }) else { return }
        PactHaptics.tick()
        drafts.remove(at: idx)
    }

    private func commitmentMetaLabel(_ draft: PactCommitmentDraft) -> String {
        switch draft.kind {
        case .check:
            return String(localized: "commitment.kind.check")
        case .water:
            if waterUnit == .oz {
                return String(format: String(localized: "quick.unit.flOzFormat"), Int(draft.targetValue.rounded()))
            }
            return waterUnit.formatAmount(fromOz: draft.targetValue)
        case .pages:
            return String(format: String(localized: "commitment.pagesTargetFormat"), Int(draft.targetValue.rounded()))
        case .minutes:
            return String(format: String(localized: "commitment.minutesTargetFormat"), Int(draft.targetValue.rounded()))
        case .photo:
            return String(localized: "commitment.kind.photo")
        case .avoid:
            return String(localized: "commitment.kind.avoid")
        }
    }

    private func finalizeAndCreatePact() {
        guard !didCompletePact else { return }
        didCompletePact = true
        PactHaptics.waxSealStamp()

        let cleanedDrafts = drafts.compactMap { draft -> PactCommitmentDraft? in
            let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { return nil }
            var copy = draft
            copy.title = title
            return copy
        }
        let finalDrafts = cleanedDrafts.count >= minPromises
            ? Array(cleanedDrafts.prefix(maxPromises))
            : Self.defaultPromises()

        let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLetter = letterText.trimmingCharacters(in: .whitespacesAndNewlines)

        let pact = Pact(
            title: pactTitle,
            targetDays: targetDays,
            startDateKey: startDateKey,
            isActive: true,
            isSample: false,
            displayName: trimmedName,
            persona: usedGuidedMatch ? resolvedPersona.rawValue : "",
            sealColorHex: PactSealColor.rose.rawValue,
            sealEmblem: PactSealEmblem.initial.rawValue,
            signatureData: nil,
            whyNote: String(localized: "today.defaultWhyQuote"),
            letterToDay75: trimmedLetter,
            letterOpenDateKey: trimmedLetter.isEmpty ? "" : endDateKey,
            reminderTime: usedGuidedMatch ? ["08:00", "13:00", "20:30", ""][picks[3]] : "21:30",
            photoSlotEnabled: true,
            intensity: finalDrafts.count <= 3 ? PactIntensity.soft.rawValue : (finalDrafts.count >= 5 ? PactIntensity.hard.rawValue : PactIntensity.medium.rawValue),
            tone: PactTone.softly.rawValue,
            attributionSource: ""
        )

        let models = finalDrafts.enumerated().map { idx, draft in
            PactCommitment(
                title: draft.title,
                kind: draft.kind,
                targetValue: draft.targetValue,
                stepValue: draft.stepValue,
                symbolName: draft.symbolName,
                sortOrder: idx,
                pact: pact
            )
        }
        pact.commitments = models
        modelContext.insert(pact)
        try? modelContext.save()

        PactTelemetry.track("pact_signed", properties: [
            "target_days": targetDays,
            "commitments_count": models.count,
            "used_guided_quiz": usedGuidedMatch,
            "has_letter": !trimmedLetter.isEmpty,
            "is_modal_creation": isModalCreation
        ])

        if usedGuidedMatch && !isModalCreation && picks[3] < 3 {
            // Suggest a time. Authorization is only requested if the person switches reminders on.
            UserDefaults.standard.set([8, 13, 20][picks[3]], forKey: "dailyReminderHour")
            UserDefaults.standard.set(picks[3] == 2 ? 30 : 0, forKey: "dailyReminderMinute")
        }
        onComplete(pact)
    }
}

// MARK: - Curated & Custom Promise Picker Sheet (Supports up to 7 Promises)

private struct QuickPromiseLibrarySheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var drafts: [PactCommitmentDraft]
    let maxPromises: Int

    @State private var selectedCategory: PactTaskCategory = .move
    @State private var customTitle: String = ""
    @State private var customKind: CommitmentKind = .check

    private var atMaxLimit: Bool {
        drafts.count >= maxPromises
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if atMaxLimit {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(PactPalette.pauseAmber)
                            Text(String(localized: "quick.promises.maxHint"))
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(PactPalette.inkPrimary)
                        }
                        .paperSheet(fill: PactPalette.pauseSoft, border: PactPalette.pauseAmber.opacity(0.4), cornerRadius: 12, padding: 12)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(PactTaskCategory.allCases) { cat in
                                let active = selectedCategory == cat
                                Button {
                                    PactHaptics.selection()
                                    selectedCategory = cat
                                } label: {
                                    Label(cat.localizedTitle, systemImage: cat.symbolName)
                                        .font(PactFonts.interSemiBold(13))
                                        .foregroundStyle(active ? .white : PactPalette.inkPrimary)
                                        .padding(.horizontal, 14)
                                        .frame(minHeight: 38)
                                        .background(active ? PactPalette.inkPrimary : PactPalette.paperElevated, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    VStack(spacing: 0) {
                        let tasks = PactTaskLibrary.tasks(in: selectedCategory)
                        ForEach(Array(tasks.enumerated()), id: \.element.id) { idx, task in
                            let alreadyAdded = drafts.contains { $0.title.caseInsensitiveCompare(task.title) == .orderedSame }
                            Button {
                                guard !alreadyAdded, !atMaxLimit else { return }
                                PactHaptics.tick()
                                drafts.append(task.toDraft())
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: task.symbolName)
                                        .foregroundStyle(alreadyAdded ? PactPalette.sageForest : PactPalette.inkSecondary)
                                        .frame(width: 26)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(task.title)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(PactPalette.inkPrimary)
                                        Text(task.kind.displayLabel)
                                            .font(.caption)
                                            .foregroundStyle(PactPalette.inkSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: alreadyAdded ? "checkmark.circle.fill" : "plus.circle")
                                        .font(.title3)
                                        .foregroundStyle(alreadyAdded ? PactPalette.sageForest : (atMaxLimit ? PactPalette.inkMuted : PactPalette.waxTerracotta))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(alreadyAdded || atMaxLimit)
                            .accessibilityIdentifier("libraryTask_\(task.id)")

                            if idx < tasks.count - 1 {
                                Divider().overlay(PactPalette.paperRule).padding(.leading, 52)
                            }
                        }
                    }
                    .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 10) {
                        Text(String(localized: "onboarding.addCustomHeader"))
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(PactPalette.inkSecondary)

                        HStack(spacing: 10) {
                            TextField(String(localized: "onboarding.addCustomPlaceholder"), text: $customTitle)
                                .font(.body)
                                .foregroundStyle(PactPalette.inkPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                                )
                                .accessibilityIdentifier("onboardingAddCustomField")

                            Button {
                                addCustomTask()
                            } label: {
                                Text(String(localized: "common.add"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 16)
                                    .frame(minHeight: 44)
                                    .background(
                                        (customTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || atMaxLimit)
                                            ? PactPalette.inkMuted
                                            : PactPalette.sageForest,
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                            }
                            .disabled(customTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || atMaxLimit)
                            .accessibilityIdentifier("onboardingAddCustomButton")
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(CommitmentKind.allCases) { kind in
                                    let selected = customKind == kind
                                    Button {
                                        PactHaptics.selection()
                                        customKind = kind
                                    } label: {
                                        Text(kind.displayLabel)
                                            .font(PactFonts.interSemiBold(12))
                                            .foregroundStyle(selected ? .white : PactPalette.inkPrimary)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .background(selected ? PactPalette.inkPrimary : PactPalette.paperElevated, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .paperSheet(fill: PactPalette.paperElevated, border: PactPalette.paperRule)
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .navigationTitle(String(localized: "onboarding.library.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.done")) {
                        dismiss()
                    }
                    .foregroundStyle(PactPalette.waxTerracotta)
                    .accessibilityIdentifier("taskLibraryDoneButton")
                }
            }
        }
        .preferredColorScheme(.light)
    }

    private func addCustomTask() {
        let trimmed = customTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !atMaxLimit else { return }
        PactHaptics.tick()
        let target: Double
        let step: Double
        switch customKind {
        case .check, .photo, .avoid:
            target = 1; step = 1
        case .water:
            target = 64; step = 8
        case .pages:
            target = 10; step = 5
        case .minutes:
            target = 20; step = 5
        }
        drafts.append(PactCommitmentDraft(title: trimmed, kind: customKind, targetValue: target, stepValue: step))
        customTitle = ""
    }
}
