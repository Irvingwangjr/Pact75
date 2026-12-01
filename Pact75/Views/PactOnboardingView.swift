import SwiftUI
import SwiftData

/// 16-Screen Personalized Onboarding Quiz + Task Editor + Seal Picker + PencilKit Long-Press Wax Seal (UX Spec v2).
/// - All P0 & P1 screens implemented cleanly (zero paywall in onboarding, zero body metrics, zero fake analyzing).
/// - Every screen after Screen 1 has Back & Skip; normal path <= 90s, full-skip path <= 30s.
struct PactOnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(StoreManager.self) private var store
    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue
    @AppStorage("dailyReminderEnabled") private var reminderEnabled: Bool = false
    @AppStorage("dailyReminderHour") private var reminderHour: Int = 21
    @AppStorage("dailyReminderMinute") private var reminderMinute: Int = 30

    var isModalCreation: Bool = false
    var initialStepOverride: Int? = nil
    var onComplete: (Pact) -> Void
    var onCancel: (() -> Void)? = nil

    // 0: Name | 1..6: Binary x6 | 7: Quit Reason | 8: Start + Intensity | 9: Persona Card
    // 10: Commitments Editor | 11: Seal Picker | 12: Sign + Long-Press Seal | 13: Reminder | 14: Day 75 Letter | 15: Attribution
    @State private var step: Int = 0

    // Quiz & Pact Draft State
    @State private var displayName: String = ""
    @State private var initialBounce: CGFloat = 1.0
    @State private var answers = PactQuizAnswers()
    @State private var quitReason: PactQuitReason = .missedOneDay
    @State private var startOption: PactStartOption = .today
    @State private var intensity: PactIntensity = .medium
    @State private var targetDays: Int = 75
    @State private var selectedTemplate: PactTemplateKind = .medium
    @State private var drafts: [PactCommitmentDraft] = PactTaskLibrary.buildCommitments(template: .medium, answers: PactQuizAnswers())
    @State private var showingTaskLibrary: Bool = false

    // Seal Customization (P1)
    @State private var selectedSealColor: PactSealColor = .rose
    @State private var hasCustomizedSealColor: Bool = false
    @State private var hasCustomizedDrafts: Bool = false
    @State private var selectedEmblem: PactSealEmblem = .initial
    @State private var sealPreviewScale: CGFloat = 1.0
    @State private var sealPreviewTwist: Double = 0
    @State private var showingProEmblemNote: Bool = false

    // Binary Card Fly-Out Motion ⭐ & Cancellable Transitions
    @State private var flyingSide: String? = nil // "left" or "right"
    @State private var quizCardRiseOffset: CGFloat = 0
    @State private var pendingTransitionWorkItem: DispatchWorkItem? = nil

    // Persona Share Render
    @State private var renderedPersonaImage: UIImage?

    // Signature & Seal State ⭐
    @State private var hasSignature: Bool = false
    @State private var signatureClearToken: Int = 0
    @State private var signatureData: Data? = nil
    @State private var pactAlreadySealed: Bool = false

    // Letter to Day 75 (P1) ⭐
    @State private var letterText: String = ""
    @State private var isLetterSealed: Bool = false

    // Attribution
    @State private var selectedAttribution: String = ""

    private let totalSteps = 16

    private var waterUnit: WaterUnit {
        WaterUnit(rawValue: waterUnitRaw) ?? .oz
    }

    private var resolvedPersona: PactPersona {
        PactTaskLibrary.resolvePersona(answers: answers, quitReason: quitReason)
    }

    private var initialLetter: String {
        let t = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.first.map { String($0).uppercased() } ?? "P"
    }

    private var startDateKey: String {
        startOption.resolveStartDateKey()
    }

    private var endDateKey: String {
        PactCalendarEngine.addingDays(targetDays - 1, to: startDateKey)
    }

    private var activeSealColor: Color {
        PactPalette.color(for: selectedSealColor)
    }

    private var pactTitle: String {
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            return String(format: String(localized: "onboarding.pactTitle.unnamedFormat"), targetDays)
        }
        return String(format: String(localized: "onboarding.pactTitle.namedFormat"), name, targetDays)
    }

    var body: some View {
        ZStack {
            PactPalette.paperCanvas.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        stepContent
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }

                if shouldShowPrimaryBottomBar {
                    bottomActionBar
                }
            }
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: $showingTaskLibrary) {
            TaskLibraryPickerSheet(drafts: $drafts)
        }
        .onAppear {
            if let override = initialStepOverride {
                step = max(0, min(totalSteps - 1, override))
            }
            PactTelemetry.track("onboarding_step_viewed", properties: ["step": step])
        }
        .onChange(of: initialStepOverride) { _, newOverride in
            if let newOverride {
                step = max(0, min(totalSteps - 1, newOverride))
            }
        }
        .onDisappear {
            pendingTransitionWorkItem?.cancel()
            pendingTransitionWorkItem = nil
        }
        .onChange(of: step) { oldStep, newStep in
            PactTelemetry.track("onboarding_step_viewed", properties: ["step": newStep])
            if newStep == 9 {
                if oldStep < newStep && !hasCustomizedSealColor {
                    selectedSealColor = resolvedPersona.defaultSealColor
                }
                renderPersonaShareCard()
            } else if newStep == 10 && oldStep < newStep && !hasCustomizedDrafts {
                let rec = PactTaskLibrary.recommendedTemplate(intensity: intensity, persona: resolvedPersona, quitReason: quitReason)
                selectedTemplate = rec
                drafts = PactTaskLibrary.buildCommitments(template: rec, answers: answers)
            }
        }
    }

    // MARK: - Top Navigation Bar (Back + Progress + Skip on steps 1..15)

    private var headerBar: some View {
        HStack(spacing: 12) {
            if step > 0 {
                Button {
                    PactHaptics.tick()
                    goToStep(step - 1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .frame(width: 44, height: 44, alignment: .leading)
                }
                .accessibilityLabel(String(localized: "common.back"))
                .accessibilityIdentifier("onboardingBackButton")
            } else if isModalCreation, let onCancel {
                Button {
                    onCancel()
                } label: {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .frame(width: 44, height: 44, alignment: .leading)
                }
                .accessibilityLabel(String(localized: "common.close"))
            } else {
                Spacer().frame(width: 44, height: 44)
            }

            Spacer()

            if (1...6).contains(step) {
                VStack(spacing: 4) {
                    Text("\(step) / 6")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(PactPalette.inkSecondary)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(PactPalette.paperRule)
                            Capsule()
                                .fill(activeSealColor)
                                .frame(width: geo.size.width * CGFloat(step) / 6.0)
                                .animation(.snappy(duration: 0.22), value: step)
                        }
                    }
                    .frame(width: 120, height: 5)
                }
            } else {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(PactPalette.paperRule)
                        Capsule()
                            .fill(activeSealColor)
                            .frame(width: geo.size.width * CGFloat(step + 1) / CGFloat(totalSteps))
                            .animation(.snappy(duration: 0.22), value: step)
                    }
                }
                .frame(width: 120, height: 5)
            }

            Spacer()

            if step > 0 {
                Button {
                    PactHaptics.tick()
                    handleSkip()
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

    // MARK: - Step Router (16 Screens)

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 0:
            nameScreen
        case 1...6:
            binaryQuizScreen(question: PactBinaryQuestion.all[step - 1])
        case 7:
            quitReasonScreen
        case 8:
            startAndIntensityScreen
        case 9:
            personaCardScreen
        case 10:
            commitmentsEditorScreen
        case 11:
            sealPickerScreen
        case 12:
            signAndSealScreen
        case 13:
            reminderExplainerScreen
        case 14:
            letterToDay75Screen
        default:
            attributionScreen
        }
    }

    // MARK: - Screen 1 (step 0): Name + Live Initial Wax Seal (QName.dc.html)

    private var nameScreen: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("Pact75")
                .font(PactFonts.frauncesBold(15))
                .foregroundStyle(activeSealColor)
                .padding(.top, 12)

            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "onboarding.name.title"))
                    .font(PactFonts.frauncesBold(36))
                    .foregroundStyle(PactPalette.inkPrimary)

                Text(String(localized: "onboarding.name.subtitle"))
                    .font(PactFonts.interRegular(16))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineSpacing(3)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "onboarding.name.fieldLabel"))
                    .font(PactFonts.interSemiBold(13))
                    .foregroundStyle(PactPalette.inkSecondary)

                TextField(String(localized: "onboarding.name.placeholder"), text: $displayName)
                    .font(PactFonts.frauncesMedium(22))
                    .foregroundStyle(PactPalette.inkPrimary)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 18)
                    .frame(minHeight: 56)
                    .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(activeSealColor, lineWidth: 1.5)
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

            // Horizontal compact live seal preview matching QName.dc.html
            HStack(spacing: 12) {
                WaxSealView(size: 48, color: activeSealColor, label: initialLetter, italicLabel: true, seed: initialLetter.hashValue)
                    .scaleEffect(initialBounce)

                Text(String(format: String(localized: "onboarding.name.sealCarryFormat"), initialLetter))
                    .font(PactFonts.interRegular(14))
                    .foregroundStyle(PactPalette.inkSecondary)
                Spacer()
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 12)

            Text(String(localized: "onboarding.name.footer"))
                .font(PactFonts.interRegular(13))
                .foregroundStyle(PactPalette.inkMuted)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 8)
        }
    }

    // MARK: - Screens 2–7 (steps 1..6): 2-Column Editorial Binary Choice Cards (Q1Swipe.dc.html + M3Fly.dc.html) ⭐

    private func binaryQuizScreen(question: PactBinaryQuestion) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                (Text(String(localized: "quiz.thisWord"))
                    .font(PactFonts.frauncesBold(34))
                    .foregroundStyle(PactPalette.inkPrimary)
                 + Text(" ")
                 + Text(String(localized: "quiz.orWord"))
                    .font(PactFonts.frauncesItalic(34))
                    .foregroundStyle(activeSealColor)
                 + Text(" ")
                 + Text(String(localized: "quiz.thatWord"))
                    .font(PactFonts.frauncesBold(34))
                    .foregroundStyle(PactPalette.inkPrimary))
                .lineLimit(2)
                .minimumScaleFactor(0.75)

                Text(question.prompt)
                    .font(PactFonts.interRegular(15))
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            HStack(spacing: 12) {
                binaryChoiceCard(option: question.left, side: "left", questionIndex: question.id)
                binaryChoiceCard(option: question.right, side: "right", questionIndex: question.id)
            }
            .offset(y: reduceMotion ? 0 : quizCardRiseOffset)

            Text(question.whatItChanges)
                .font(PactFonts.interRegular(13))
                .foregroundStyle(PactPalette.waxDeep)
                .lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(PactPalette.waxTerracottaSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func binaryChoiceCard(option: PactBinaryChoiceOption, side: String, questionIndex: Int) -> some View {
        let isFlying = flyingSide == side
        let isOtherFading = flyingSide != nil && flyingSide != side
        let flyX: CGFloat = side == "left" ? -PactMotion.binaryFlyOutDistance : PactMotion.binaryFlyOutDistance
        let flyTilt: Double = side == "left" ? -PactMotion.binaryFlyOutTiltDegrees : PactMotion.binaryFlyOutTiltDegrees

        return Button {
            selectBinaryChoice(questionIndex: questionIndex, optionID: option.id, side: side)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                ZStack {
                    Color(pactHex: option.tintHex)
                    Text(option.glyph)
                        .font(PactFonts.latinItalic(60))
                        .foregroundStyle(Color(pactHex: option.inkHex))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 172)

                VStack(alignment: .leading, spacing: 3) {
                    Text(option.title)
                        .font(PactFonts.frauncesBold(19))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    Text(option.subtitle)
                        .font(PactFonts.interRegular(13))
                        .foregroundStyle(PactPalette.inkSecondary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                }
                .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
                .padding(14)
                .background(PactPalette.paperCard)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(isFlying ? activeSealColor : PactPalette.paperRule, lineWidth: isFlying ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .scaleEffect(isFlying ? (reduceMotion ? 1.0 : 1.05) : (isOtherFading ? 0.92 : 1.0))
        .rotationEffect(.degrees(isFlying && !reduceMotion ? flyTilt : 0))
        .offset(x: isFlying && !reduceMotion ? flyX : 0)
        .opacity(isOtherFading || (isFlying && reduceMotion) ? 0.0 : 1.0)
        .accessibilityIdentifier("binaryChoice_\(questionIndex)_\(side)")
    }

    private func selectBinaryChoice(questionIndex: Int, optionID: String, side: String) {
        guard flyingSide == nil else { return }
        PactHaptics.selection()

        switch questionIndex {
        case 0: answers.morningPour = optionID
        case 1: answers.movementStyle = optionID
        case 2: answers.journalTiming = optionID
        case 3: answers.tone = (optionID == "loudly") ? .loudly : .softly
        case 4: answers.accountability = optionID
        case 5: answers.memoryStyle = optionID
        default: break
        }

        withAnimation(PactMotion.transition(reduceMotion: reduceMotion, standard: .easeInOut(duration: PactMotion.binaryFlyOutDuration))) {
            flyingSide = side
        }

        let expectedStep = step
        let delay = reduceMotion ? 0.18 : PactMotion.binaryFlyOutDuration
        pendingTransitionWorkItem?.cancel()
        let work = DispatchWorkItem {
            flyingSide = nil
            guard step == expectedStep else { return }
            quizCardRiseOffset = reduceMotion ? 0 : PactMotion.binaryRiseInOffset
            step = expectedStep + 1
            withAnimation(PactMotion.transition(reduceMotion: reduceMotion, standard: .easeOut(duration: PactMotion.binaryRiseInDuration))) {
                quizCardRiseOffset = 0
            }
        }
        pendingTransitionWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    // MARK: - Screen 8 (step 7): Why Past Attempts Faded + Matched Feature Card

    private var quitReasonScreen: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(String(localized: "onboarding.quit.title"))
                .font(PactTypography.onboardingTitle)
                .foregroundStyle(PactPalette.inkPrimary)

            VStack(spacing: 10) {
                ForEach(PactQuitReason.allCases) { reason in
                    let selected = quitReason == reason
                    Button {
                        PactHaptics.selection()
                        quitReason = reason
                        if reason == .tooBusy {
                            intensity = .soft
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(selected ? activeSealColor : PactPalette.paperRule)
                            Text(reason.title)
                                .font(.body.weight(.medium))
                                .foregroundStyle(PactPalette.inkPrimary)
                                .multilineTextAlignment(.leading)
                            Spacer()
                        }
                        .paperSheet(
                            fill: PactPalette.paperCard,
                            border: selected ? activeSealColor : PactPalette.paperRule,
                            cornerRadius: 14,
                            padding: 15
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("quitReason_\(reason.rawValue)")
                }
            }

            // Matched feature reassurance card
            HStack(spacing: 14) {
                Image(systemName: quitReason.featureSymbol)
                    .font(.title2)
                    .foregroundStyle(activeSealColor)
                    .frame(width: 34)
                VStack(alignment: .leading, spacing: 3) {
                    Text(quitReason.featureTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(PactPalette.inkPrimary)
                    Text(quitReason.featureDescription)
                        .font(.footnote)
                        .foregroundStyle(PactPalette.inkSecondary)
                }
                Spacer()
            }
            .paperSheet(fill: PactPalette.waxTerracottaSoft, border: activeSealColor.opacity(0.35), cornerRadius: 14, padding: 14)
        }
    }

    // MARK: - Screen 9 (step 8): Start Date + Intensity + Horizon

    private var startAndIntensityScreen: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(String(localized: "onboarding.schedule.title"))
                .font(PactTypography.onboardingTitle)
                .foregroundStyle(PactPalette.inkPrimary)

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
                                .background(selected ? PactPalette.inkPrimary : PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(selected ? Color.clear : PactPalette.paperRule, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("startOption_\(opt.rawValue)")
                    }
                }

                Text(String(format: String(localized: "onboarding.dateSpanFormat"), targetDays, PactCalendarEngine.shortLabel(for: startDateKey), PactCalendarEngine.shortLabel(for: endDateKey)))
                    .font(.footnote)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "onboarding.schedule.durationLabel"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)

                HStack(spacing: 8) {
                    ForEach([30, 60, 75, 90], id: \.self) { days in
                        let selected = targetDays == days
                        Button {
                            PactHaptics.selection()
                            targetDays = days
                        } label: {
                            Text(String(format: String(localized: "onboarding.daysShortFormat"), days))
                                .font(PactFonts.interSemiBold(14))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .monospacedDigit()
                                .foregroundStyle(selected ? .white : PactPalette.inkPrimary)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 42)
                                .background(selected ? activeSealColor : PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(selected ? Color.clear : PactPalette.paperRule, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "onboarding.schedule.intensityLabel"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)

                ForEach(PactIntensity.allCases) { level in
                    let selected = intensity == level
                    Button {
                        PactHaptics.selection()
                        intensity = level
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(selected ? activeSealColor : PactPalette.paperRule)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 8) {
                                    Text(level.title)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(PactPalette.inkPrimary)
                                    Text(level.taskRangeLabel)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(PactPalette.inkSecondary)
                                }
                                Text(level.effectSummary)
                                    .font(.caption)
                                    .foregroundStyle(PactPalette.inkSecondary)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                        }
                        .paperSheet(
                            fill: PactPalette.paperCard,
                            border: selected ? activeSealColor : PactPalette.paperRule,
                            cornerRadius: 14,
                            padding: 14
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("intensity_\(level.rawValue)")
                }
            }
        }
    }

    // MARK: - Screen 10 (step 9, P1): Deterministic Pact Persona Card

    private var personaCardScreen: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(String(localized: "onboarding.persona.title"))
                .font(PactTypography.onboardingTitle)
                .foregroundStyle(PactPalette.inkPrimary)

            PactPersonaCardCanvas(
                displayName: displayName,
                persona: resolvedPersona,
                sealColor: activeSealColor
            )
            .aspectRatio(4.0 / 5.0, contentMode: .fit)
            .accessibilityIdentifier("onboardingPersonaCard")

            if let renderedPersonaImage {
                ShareLink(
                    item: Image(uiImage: renderedPersonaImage),
                    preview: SharePreview(resolvedPersona.title, image: Image(uiImage: renderedPersonaImage))
                ) {
                    Label(String(localized: "onboarding.persona.shareCTA"), systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(activeSealColor)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 46)
                        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(activeSealColor.opacity(0.45), lineWidth: 1)
                        )
                }
                .simultaneousGesture(TapGesture().onEnded {
                    PactTelemetry.track("persona_shared", properties: ["persona": resolvedPersona.rawValue])
                })
            }
        }
    }

    // MARK: - Screen 11 (step 10): Daily Commitments Editor + 5 Templates + 25-Task Library

    private var commitmentsEditorScreen: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "onboarding.step2.title"))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(localized: "onboarding.editor.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            // 5 template pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(PactTemplateKind.allCases) { tpl in
                        let selected = selectedTemplate == tpl
                        Button {
                            PactHaptics.selection()
                            selectedTemplate = tpl
                            hasCustomizedDrafts = true
                            drafts = PactTaskLibrary.buildCommitments(template: tpl, answers: answers)
                        } label: {
                            Text(tpl.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(selected ? .white : PactPalette.inkPrimary)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 38)
                                .background(selected ? PactPalette.inkPrimary : PactPalette.paperCard, in: Capsule())
                                .overlay(
                                    Capsule().strokeBorder(selected ? Color.clear : PactPalette.paperRule, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("templatePill_\(tpl.rawValue)")
                    }
                }
            }

            if drafts.count >= PactTaskLibrary.maxCommitmentsPerPact {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(PactPalette.pauseAmber)
                    Text(String(localized: "onboarding.editor.maxReachedHint"))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(PactPalette.inkPrimary)
                }
                .paperSheet(fill: PactPalette.pauseSoft, border: PactPalette.pauseAmber.opacity(0.35), cornerRadius: 12, padding: 10)
            }

            // Active commitments list with target adjuster & remove button
            VStack(spacing: 0) {
                ForEach(Array(drafts.enumerated()), id: \.element.id) { idx, item in
                    HStack(spacing: 12) {
                        let cat = PactTaskLibrary.category(for: item)
                        Text(cat.shortBadge)
                            .font(PactFonts.interBold(10))
                            .foregroundStyle(Color(pactHex: cat.badgeInkHex))
                            .frame(width: 36, height: 34)
                            .background(Color(pactHex: cat.badgeTintHex), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(PactFonts.interMedium(15))
                                .foregroundStyle(PactPalette.inkPrimary)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(commitmentMetaLabel(item))
                                .font(PactFonts.interRegular(12))
                                .foregroundStyle(PactPalette.inkSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }

                        Spacer(minLength: 6)

                        if item.kind == .water || item.kind == .pages || item.kind == .minutes {
                            HStack(spacing: 6) {
                                Button {
                                    adjustTarget(at: idx, delta: -item.stepValue)
                                } label: {
                                    Image(systemName: "minus")
                                        .font(.caption.weight(.bold))
                                        .frame(width: 28, height: 28)
                                        .background(PactPalette.paperElevated, in: Circle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    adjustTarget(at: idx, delta: item.stepValue)
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.caption.weight(.bold))
                                        .frame(width: 28, height: 28)
                                        .background(PactPalette.paperElevated, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .foregroundStyle(PactPalette.inkPrimary)
                            .fixedSize(horizontal: true, vertical: false)
                        }

                        if drafts.count > 1 {
                            Button {
                                PactHaptics.tick()
                                hasCustomizedDrafts = true
                                drafts.remove(at: idx)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(PactPalette.inkMuted.opacity(0.75))
                                    .frame(width: 28, height: 28)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)

                    if idx < drafts.count - 1 {
                        Divider().overlay(PactPalette.paperRule).padding(.leading, 50)
                    }
                }
            }
            .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
            )

            Button {
                PactHaptics.tick()
                hasCustomizedDrafts = true
                showingTaskLibrary = true
            } label: {
                Label(String(localized: "onboarding.editor.openLibrary"), systemImage: "plus.circle.fill")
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

    // MARK: - Screen 12 (step 11, P1): Choose Your Wax Seal (4 Colors + 4 Emblems)

    private var sealPickerScreen: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "onboarding.seal.title"))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(localized: "onboarding.seal.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            VStack(spacing: 10) {
                WaxSealView(
                    size: 132,
                    color: activeSealColor,
                    label: selectedEmblem == .initial ? initialLetter : nil,
                    systemImage: selectedEmblem.systemImage,
                    seed: 75
                )
                .scaleEffect(sealPreviewScale)
                .rotationEffect(.degrees(sealPreviewTwist))

                Text("\(selectedSealColor.displayName) • \(selectedEmblem.displayName)")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(PactPalette.inkSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 18, padding: 16)

            // 4 Wax Colors
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "onboarding.seal.colorLabel"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)

                HStack(spacing: 12) {
                    ForEach(PactSealColor.allCases) { col in
                        let selected = selectedSealColor == col
                        Button {
                            selectedSealColor = col
                            hasCustomizedSealColor = true
                            animateSealPreview()
                        } label: {
                            VStack(spacing: 6) {
                                Circle()
                                    .fill(PactPalette.color(for: col))
                                    .frame(width: 44, height: 44)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(.white, lineWidth: selected ? 3 : 0)
                                            .padding(2)
                                    )
                                    .overlay(
                                        Circle()
                                            .strokeBorder(selected ? PactPalette.inkPrimary : Color.clear, lineWidth: 2)
                                    )
                                Text(col.displayName)
                                    .font(PactFonts.interMedium(12))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                    .foregroundStyle(PactPalette.inkPrimary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("sealColor_\(col.stableKey)")
                    }
                }
            }

            // 4 Emblems (Flower marked Pro)
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "onboarding.seal.emblemLabel"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)

                HStack(spacing: 10) {
                    ForEach(PactSealEmblem.allCases) { emb in
                        let selected = selectedEmblem == emb
                        let isLockedPro = emb.isProOnly && !store.isPro
                        Button {
                            if isLockedPro {
                                PactHaptics.tick()
                                showingProEmblemNote = true
                            } else {
                                showingProEmblemNote = false
                                selectedEmblem = emb
                                animateSealPreview()
                            }
                        } label: {
                            VStack(spacing: 6) {
                                ZStack(alignment: .topTrailing) {
                                    Group {
                                        if let img = emb.systemImage {
                                            Image(systemName: img)
                                                .font(.title3)
                                        } else {
                                            Text(initialLetter)
                                                .font(PactFonts.numeralBold(20))
                                        }
                                    }
                                    .foregroundStyle(selected ? .white : PactPalette.inkPrimary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                                    .background(selected ? activeSealColor : PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(selected ? activeSealColor : PactPalette.paperRule, lineWidth: 1)
                                    )

                                    if isLockedPro {
                                        Text("Pro")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(PactPalette.inkPrimary, in: Capsule())
                                            .offset(x: -4, y: 4)
                                    }
                                }
                                Text(emb.displayName)
                                    .font(PactFonts.interMedium(12))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                    .foregroundStyle(PactPalette.inkPrimary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("sealEmblem_\(emb.rawValue)")
                    }
                }

                if showingProEmblemNote {
                    Text(String(localized: "onboarding.seal.proEmblemHint"))
                        .font(.caption)
                        .foregroundStyle(PactPalette.inkSecondary)
                }
            }
        }
    }

    // MARK: - Screen 13 (step 12): Sign + Long-Press Wax Seal ⭐

    private var signAndSealScreen: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "onboarding.step3.title"))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(localized: "onboarding.sign.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            // Contract Summary
            VStack(alignment: .leading, spacing: 12) {
                Text(pactTitle)
                    .font(PactTypography.sectionHeading)
                    .foregroundStyle(PactPalette.inkPrimary)

                Text(String(format: String(localized: "onboarding.dateSpanFormat"), targetDays, PactCalendarEngine.shortLabel(for: startDateKey), PactCalendarEngine.shortLabel(for: endDateKey)))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(PactPalette.inkSecondary)

                Divider().overlay(PactPalette.paperRule)

                VStack(alignment: .leading, spacing: 7) {
                    ForEach(drafts) { item in
                        HStack(spacing: 8) {
                            Image(systemName: item.symbolName)
                                .font(.caption)
                                .foregroundStyle(PactPalette.sageForest)
                                .frame(width: 18)
                            Text(item.title)
                                .font(.subheadline)
                                .foregroundStyle(PactPalette.inkPrimary)
                            Spacer()
                        }
                    }
                }

                Divider().overlay(PactPalette.paperRule)

                // PencilKit Finger Signature Pad
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(String(localized: "onboarding.sign.signatureLabel"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(PactPalette.inkSecondary)
                        Spacer()
                        if hasSignature {
                            Button(String(localized: "onboarding.sign.clear")) {
                                signatureClearToken += 1
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(activeSealColor)
                        }
                    }

                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(PactPalette.paperCanvas)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(PactPalette.paperRule, style: StrokeStyle(lineWidth: 1, dash: [4]))
                            )
                        if !hasSignature {
                            Text(String(localized: "onboarding.sign.drawHint"))
                                .font(.caption)
                                .foregroundStyle(PactPalette.inkMuted)
                        }
                        SignatureCanvasView(
                            hasDrawing: $hasSignature,
                            clearToken: $signatureClearToken,
                            drawingData: $signatureData
                        )
                        .clipShape(.rect(cornerRadius: 10))
                    }
                    .frame(height: 92)
                }
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 16)

            // Long-press 1000ms Wax Seal ⭐
            LongPressWaxSealButton(
                sealColor: activeSealColor,
                label: selectedEmblem == .initial ? initialLetter : nil,
                systemImage: selectedEmblem.systemImage
            ) {
                guard step == 12 else { return }
                pactAlreadySealed = true
                goToStep(13)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 4)

            // Optional Witness invite (system share sheet)
            ShareLink(
                item: String(format: String(localized: "onboarding.sign.witnessShareBody"), pactTitle, targetDays)
            ) {
                HStack(spacing: 8) {
                    Image(systemName: "person.badge.plus")
                    Text(String(localized: "onboarding.sign.addWitness"))
                        .font(.footnote.weight(.semibold))
                }
                .foregroundStyle(answers.prefersWitness ? activeSealColor : PactPalette.inkSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
        }
    }

    // MARK: - Screen 14 (step 13): Reminder Explainer (Permission ONLY on tap)

    private var reminderExplainerScreen: some View {
        let person = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let previewName = person.isEmpty ? String(localized: "onboarding.name.defaultPreview") : person
        let timeLabel = answers.defaultReminderTimeString

        return VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "onboarding.reminder.title"))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(localized: "onboarding.reminder.subtitle"))
                    .font(.body)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            // Sample iOS Notification Preview Card
            HStack(spacing: 12) {
                WaxSealView(size: 42, color: activeSealColor, label: "75", seed: 14)
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Pact75")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Spacer()
                        Text(timeLabel)
                            .font(.caption)
                            .foregroundStyle(PactPalette.inkMuted)
                    }
                    Text(String(format: String(localized: "onboarding.reminder.sampleBodyFormat"), previewName))
                        .font(.footnote)
                        .foregroundStyle(PactPalette.inkSecondary)
                }
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 14)

            HStack(spacing: 10) {
                Image(systemName: "bell.badge")
                    .foregroundStyle(PactPalette.sageForest)
                Text(String(localized: "onboarding.reminder.promise"))
                    .font(.footnote)
                    .foregroundStyle(PactPalette.inkSecondary)
            }
            .padding(.top, 4)

            VStack(spacing: 10) {
                Button {
                    enableReminderAndContinue()
                } label: {
                    Text(String(format: String(localized: "onboarding.reminder.enableCTAFormat"), timeLabel))
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 52)
                        .background(activeSealColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .accessibilityIdentifier("onboardingEnableReminderButton")

                Button {
                    PactHaptics.tick()
                    PactTelemetry.track("notification_opt_in", properties: ["opted_in": false])
                    goToStep(14)
                } label: {
                    Text(String(localized: "onboarding.reminder.notNow"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(PactPalette.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                }
                .accessibilityIdentifier("onboardingReminderNotNowButton")
            }
            .padding(.top, 12)
        }
    }

    // MARK: - Screen 15 (step 14, P1): Letter to Day 75 ⭐

    private var letterToDay75Screen: some View {
        let openDateLabel = PactCalendarEngine.shortLabel(for: endDateKey)

        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(format: String(localized: "onboarding.letter.titleFormat"), targetDays))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(localized: "onboarding.letter.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            if isLetterSealed {
                Day75EnvelopeSealView(
                    sealColor: activeSealColor,
                    emblem: selectedEmblem,
                    initialLetter: initialLetter,
                    openDateLabel: openDateLabel,
                    isSealed: true
                )
                .padding(.vertical, 12)

                VStack(spacing: 10) {
                    Button {
                        PactHaptics.tap()
                        goToStep(15)
                    } label: {
                        Text(String(localized: "common.continue"))
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 52)
                            .background(activeSealColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .accessibilityIdentifier("onboardingLetterContinueButton")

                    Button {
                        PactHaptics.tick()
                        pendingTransitionWorkItem?.cancel()
                        pendingTransitionWorkItem = nil
                        isLetterSealed = false
                    } label: {
                        Text(String(localized: "onboarding.letter.editCTA"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(PactPalette.inkSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("onboardingLetterEditButton")
                }
            } else {
                TextField(String(localized: "onboarding.letter.placeholder"), text: $letterText, axis: .vertical)
                    .lineLimit(5...9)
                    .font(.body)
                    .foregroundStyle(PactPalette.inkPrimary)
                    .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 16)
                    .accessibilityIdentifier("onboardingLetterField")

                Button {
                    sealLetterAndContinue()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "envelope.fill")
                        Text(String(localized: "onboarding.letter.sealCTA"))
                            .font(.headline)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 52)
                    .background(
                        letterText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? PactPalette.inkPrimary : activeSealColor,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                }
                .accessibilityIdentifier("onboardingSealLetterButton")
            }
        }
    }

    // MARK: - Screen 16 (step 15): Attribution Source -> Start Day 1

    private var attributionScreen: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "onboarding.attribution.title"))
                    .font(PactTypography.onboardingTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(localized: "onboarding.attribution.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(PactTaskLibrary.attributionOptions, id: \.self) { source in
                    let selected = selectedAttribution == source
                    Button {
                        PactHaptics.selection()
                        selectedAttribution = source
                    } label: {
                        Text(PactTaskLibrary.localizedAttributionLabel(for: source))
                            .font(PactFonts.interSemiBold(14))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(selected ? .white : PactPalette.inkPrimary)
                            .padding(.horizontal, 8)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 48)
                            .background(selected ? activeSealColor : PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(selected ? activeSealColor : PactPalette.paperRule, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("attribution_\(source)")
                }
            }
        }
    }

    // MARK: - Bottom Bar

    private var shouldShowPrimaryBottomBar: Bool {
        // Binary quiz (1..6), Sign+LongPress (12), Reminder (13), and Letter (14) have dedicated in-page controls
        ![1, 2, 3, 4, 5, 6, 12, 13, 14].contains(step)
    }

    private var bottomActionBar: some View {
        VStack(spacing: 0) {
            Divider().overlay(PactPalette.paperRule)

            if step == 15 {
                Button {
                    finalizeAndCreatePact()
                } label: {
                    Text(String(localized: "onboarding.startDayOneCTA"))
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 54)
                        .background(activeSealColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .accessibilityIdentifier("onboardingStartDayOneButton")
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            } else {
                Button {
                    PactHaptics.tap()
                    goToStep(step + 1)
                } label: {
                    Text(step == 9 ? String(localized: "onboarding.persona.looksLikeMe") : String(localized: "common.continue"))
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 52)
                        .background(PactPalette.inkPrimary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .accessibilityIdentifier("onboardingNextButton")
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
        }
        .background(PactPalette.paperCanvas)
    }

    // MARK: - Actions & Helpers

    private func goToStep(_ next: Int) {
        pendingTransitionWorkItem?.cancel()
        pendingTransitionWorkItem = nil
        flyingSide = nil
        withAnimation(PactMotion.transition(reduceMotion: reduceMotion, standard: .snappy(duration: 0.24))) {
            step = max(0, min(totalSteps - 1, next))
        }
    }

    private func handleSkip() {
        if step == 15 {
            finalizeAndCreatePact()
        } else if (1...6).contains(step) {
            // Skipping binary quiz jumps smoothly to step + 1 with safe defaults
            goToStep(step + 1)
        } else if step == 12 {
            // Skip signature -> proceed to Reminder
            goToStep(13)
        } else {
            goToStep(step + 1)
        }
    }

    private func animateSealPreview() {
        PactHaptics.selection()
        guard !reduceMotion else { return }
        sealPreviewScale = 0.96
        sealPreviewTwist = 3.0
        withAnimation(PactMotion.emblemChangeSpring) {
            sealPreviewScale = 1.0
            sealPreviewTwist = 0
        }
    }

    private func enableReminderAndContinue() {
        PactHaptics.tap()
        reminderHour = answers.defaultReminderHour
        reminderMinute = answers.defaultReminderMinute
        reminderEnabled = true
        PactTelemetry.track("notification_opt_in", properties: [
            "opted_in": true,
            "time": answers.defaultReminderTimeString
        ])
        Task {
            await PactReminderScheduler.scheduleDailyReminder(
                enabled: true,
                hour: reminderHour,
                minute: reminderMinute
            )
        }
        goToStep(14)
    }

    private func sealLetterAndContinue() {
        let trimmed = letterText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            goToStep(15)
            return
        }
        PactHaptics.envelopeSeal()
        withAnimation(PactMotion.transition(reduceMotion: reduceMotion, standard: .easeInOut(duration: PactMotion.envelopeSealDuration))) {
            isLetterSealed = true
        }
        let expectedStep = step
        pendingTransitionWorkItem?.cancel()
        let work = DispatchWorkItem {
            guard step == expectedStep else { return }
            goToStep(15)
        }
        pendingTransitionWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.35 : PactMotion.envelopeSealDuration + 0.15), execute: work)
    }

    private func adjustTarget(at index: Int, delta: Double) {
        guard drafts.indices.contains(index) else { return }
        PactHaptics.tick()
        hasCustomizedDrafts = true
        let next = max(drafts[index].stepValue, drafts[index].targetValue + delta)
        drafts[index].targetValue = next
    }

    private func commitmentMetaLabel(_ draft: PactCommitmentDraft) -> String {
        switch draft.kind {
        case .check:
            return String(localized: "commitment.kind.check")
        case .water:
            return waterUnit.formatAmount(fromOz: draft.targetValue)
        case .pages:
            return String(format: String(localized: "commitment.pagesTargetFormat"), Int(draft.targetValue))
        case .minutes:
            return String(format: String(localized: "commitment.minutesTargetFormat"), Int(draft.targetValue))
        case .photo:
            return String(localized: "commitment.kind.photo")
        case .avoid:
            return String(localized: "commitment.kind.avoid")
        }
    }

    @MainActor
    private func renderPersonaShareCard() {
        let renderer = ImageRenderer(
            content: PactPersonaCardCanvas(
                displayName: displayName,
                persona: resolvedPersona,
                sealColor: activeSealColor
            )
            .frame(width: 360, height: 450)
            .padding(16)
            .background(PactPalette.paperCanvas)
        )
        renderer.scale = 3.0
        renderedPersonaImage = renderer.uiImage
    }

    private func finalizeAndCreatePact() {
        PactHaptics.waxSealStamp()

        let finalDrafts = drafts.isEmpty
            ? PactTaskLibrary.buildCommitments(template: .soft, answers: answers)
            : Array(drafts.prefix(PactTaskLibrary.maxCommitmentsPerPact))

        let pact = Pact(
            title: pactTitle,
            targetDays: targetDays,
            startDateKey: startDateKey,
            isActive: true,
            isSample: false,
            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines),
            persona: resolvedPersona.rawValue,
            sealColorHex: selectedSealColor.rawValue,
            sealEmblem: selectedEmblem.rawValue,
            signatureData: signatureData,
            whyNote: String(localized: "today.defaultWhyQuote"),
            letterToDay75: letterText.trimmingCharacters(in: .whitespacesAndNewlines),
            letterOpenDateKey: endDateKey,
            reminderTime: answers.defaultReminderTimeString,
            photoSlotEnabled: answers.photoSlotEnabled,
            intensity: intensity.rawValue,
            tone: answers.tone.rawValue,
            attributionSource: selectedAttribution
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

        if !selectedAttribution.isEmpty {
            PactTelemetry.track("attribution_source", properties: ["source": selectedAttribution])
        }
        PactTelemetry.track("pact_signed", properties: [
            "target_days": targetDays,
            "commitments_count": models.count,
            "persona": resolvedPersona.rawValue,
            "seal_color": selectedSealColor.stableKey,
            "intensity": intensity.rawValue,
            "has_letter": !pact.letterToDay75.isEmpty,
            "is_modal_creation": isModalCreation
        ])

        onComplete(pact)
    }
}
