import SwiftUI
import PencilKit

// MARK: - PencilKit Finger Signature Canvas (Issue #3 Screen 13)

struct SignatureCanvasView: UIViewRepresentable {
    @Binding var hasDrawing: Bool
    @Binding var clearToken: Int
    @Binding var drawingData: Data?

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawingPolicy = .anyInput
        canvas.isScrollEnabled = false
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.tool = PKInkingTool(.pen, color: UIColor(PactPalette.inkPrimary), width: 3.2)
        canvas.delegate = context.coordinator
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        if context.coordinator.lastClearToken != clearToken {
            context.coordinator.lastClearToken = clearToken
            uiView.drawing = PKDrawing()
            DispatchQueue.main.async {
                hasDrawing = false
                drawingData = nil
            }
        }
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: SignatureCanvasView
        var lastClearToken: Int = 0

        init(_ parent: SignatureCanvasView) {
            self.parent = parent
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            let strokes = !canvasView.drawing.strokes.isEmpty
            let data: Data?
            if strokes {
                let bounds = canvasView.bounds.isEmpty ? CGRect(x: 0, y: 0, width: 300, height: 110) : canvasView.bounds
                let img = canvasView.drawing.image(from: bounds, scale: 2.0)
                data = img.pngData()
            } else {
                data = nil
            }
            DispatchQueue.main.async {
                self.parent.hasDrawing = strokes
                self.parent.drawingData = data
            }
        }
    }
}

// MARK: - Long-Press Wax Seal Button ⭐ (1000ms Progress Ring + Staged Haptics + Bounce)

struct LongPressWaxSealButton: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let sealColor: Color
    let label: String?
    let systemImage: String?
    var hintText: String? = String(localized: "onboarding.sign.holdHint")
    var sealedLabelText: String = String(localized: "onboarding.sign.sealedLabel")
    var accessibilityLabelText: String = String(localized: "onboarding.sign.holdToSeal")
    var accessibilityHintText: String? = nil
    var accessibilityID: String = "onboardingSignPactButton"
    let onSealed: () -> Void

    @State private var isPressing = false
    @GestureState private var isGestureActive = false
    @State private var didCancelCurrentDrag = false
    @State private var progress: CGFloat = 0
    @State private var isSealed = false
    @State private var bounceScale: CGFloat = 1.0
    @State private var pressTimer: Timer?
    @State private var completionWorkItem: DispatchWorkItem?
    @State private var firedMilestones: Set<Int> = []

    private let ringSize: CGFloat = 148
    private let sealSize: CGFloat = 114

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(PactPalette.paperRule, lineWidth: 5)
                    .frame(width: ringSize, height: ringSize)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(sealColor, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: ringSize, height: ringSize)

                WaxSealView(
                    size: sealSize,
                    color: sealColor,
                    label: label,
                    systemImage: systemImage,
                    seed: 75,
                    shadowScale: isPressing ? 0.35 : 1.0
                )
                .scaleEffect(isSealed ? bounceScale : (isPressing && !reduceMotion ? 0.94 : 1.0))
                .animation(
                    PactMotion.transition(reduceMotion: reduceMotion, standard: .easeOut(duration: 0.14)),
                    value: isPressing
                )
            }
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isGestureActive) { _, state, _ in
                        state = true
                    }
                    .onChanged { value in
                        let dist = hypot(value.translation.width, value.translation.height)
                        if dist > 24 {
                            didCancelCurrentDrag = true
                            if isPressing && !isSealed {
                                cancelHold()
                            }
                            return
                        }
                        if !didCancelCurrentDrag && !isPressing && !isSealed {
                            startHold()
                        }
                    }
                    .onEnded { _ in
                        didCancelCurrentDrag = false
                        if isPressing && !isSealed {
                            cancelHold()
                        }
                    }
            )
            .onChange(of: isGestureActive) { _, active in
                if !active {
                    didCancelCurrentDrag = false
                    if isPressing && !isSealed {
                        cancelHold()
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(accessibilityLabelText))
            .accessibilityHint(Text(accessibilityHintText ?? ""))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                completeSealImmediately()
            }
            .accessibilityIdentifier(accessibilityID)

            if let hintText {
                Text(isSealed ? sealedLabelText : hintText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isSealed ? sealColor : PactPalette.inkSecondary)
                    .opacity(isSealed ? 1.0 : 0.9)
                    .offset(y: isSealed ? 0 : 2)
                    .animation(PactMotion.transition(reduceMotion: reduceMotion, standard: PactMotion.sealSuccessSpring), value: isSealed)
            }
        }
        .onDisappear {
            pressTimer?.invalidate()
            pressTimer = nil
            completionWorkItem?.cancel()
            completionWorkItem = nil
            isPressing = false
            didCancelCurrentDrag = false
            PactHaptics.stopHoldToSeal()
        }
    }

    private func startHold() {
        isPressing = true
        firedMilestones.removeAll()
        PactHaptics.prepareForPress()
        let usingAHAP = PactHaptics.startHoldToSeal()

        let start = Date()
        let duration = PactMotion.longPressDuration
        pressTimer?.invalidate()
        pressTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { timer in
            // The timer is installed on the main run loop by the press gesture.
            MainActor.assumeIsolated {
                let elapsed = Date().timeIntervalSince(start)
                let pct = min(1.0, elapsed / duration)
                progress = CGFloat(pct)

                if !usingAHAP {
                    if pct >= 0.25 && !firedMilestones.contains(25) {
                        firedMilestones.insert(25)
                        PactHaptics.softTick()
                    } else if pct >= 0.50 && !firedMilestones.contains(50) {
                        firedMilestones.insert(50)
                        PactHaptics.softTick()
                    } else if pct >= 0.75 && !firedMilestones.contains(75) {
                        firedMilestones.insert(75)
                        PactHaptics.tap()
                    }
                }

                if pct >= 1.0 {
                    timer.invalidate()
                    pressTimer = nil
                    finishSeal()
                }
            }
        }
    }

    private func cancelHold() {
        pressTimer?.invalidate()
        pressTimer = nil
        isPressing = false
        PactHaptics.cancelHoldToSeal()
        withAnimation(PactMotion.transition(reduceMotion: reduceMotion, standard: PactMotion.sealResetSpring)) {
            progress = 0
        }
    }

    private func completeSealImmediately() {
        guard !isSealed else { return }
        progress = 1.0
        finishSeal()
    }

    private func finishSeal() {
        isPressing = false
        isSealed = true
        PactHaptics.waxSealStamp()

        if reduceMotion {
            bounceScale = 1.0
        } else {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) {
                bounceScale = 1.12
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(PactMotion.sealSuccessSpring) {
                    bounceScale = 1.0
                }
            }
        }

        completionWorkItem?.cancel()
        let work = DispatchWorkItem { onSealed() }
        completionWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.48, execute: work)
    }
}

// MARK: - 4:5 Shareable Persona Card (Issue #3 Screen 10, P1)

struct PactPersonaCardCanvas: View {
    let displayName: String
    let persona: PactPersona
    let sealColor: Color

    private var initial: String {
        let t = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.first.map { String($0).uppercased() } ?? "P"
    }

    var body: some View {
        VStack(spacing: 14) {
            WaxSealView(
                size: 96,
                color: sealColor,
                label: nil,
                systemImage: "drop",
                seed: persona.title.count
            )

            Text(String(localized: "onboarding.persona.youAre"))
                .font(PactFonts.interSemiBold(13))
                .foregroundStyle(PactPalette.waxDeep)

            Text(persona.title)
                .font(PactFonts.frauncesBold(34))
                .foregroundStyle(PactPalette.inkPrimary)
                .multilineTextAlignment(.center)

            Text(persona.tagline)
                .font(PactFonts.interRegular(15))
                .foregroundStyle(PactPalette.inkSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 8)

            PactFlowLayout(spacing: 8, lineSpacing: 8) {
                ForEach(persona.lifestyleTags, id: \.self) { tag in
                    Text(tag)
                        .font(PactFonts.interRegular(13))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .lineLimit(1)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(PactPalette.paperCard, in: Capsule())
                }
            }
            .frame(maxWidth: .infinity)

            Text("Pact75")
                .font(PactFonts.frauncesBold(13))
                .foregroundStyle(PactPalette.waxDeep)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 22)
        .padding(.vertical, 26)
        .background(PactPalette.waxTerracottaSoft, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

// MARK: - Day 75 Envelope Sealing Animation ⭐ (Issue #3 Screen 15, P1)

struct Day75EnvelopeSealView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let sealColor: Color
    let emblem: PactSealEmblem
    let initialLetter: String
    let openDateLabel: String
    let isSealed: Bool

    var body: some View {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(PactPalette.paperElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                    )
                    .frame(height: 190)

                // Crisp white V-flap matching Q6Letter.dc.html
                GeometryReader { geo in
                    Path { p in
                        p.move(to: CGPoint(x: 1, y: 1))
                        p.addLine(to: CGPoint(x: geo.size.width / 2, y: isSealed ? geo.size.height * 0.55 : geo.size.height * 0.30))
                        p.addLine(to: CGPoint(x: geo.size.width - 1, y: 1))
                        p.closeSubpath()
                    }
                    .fill(PactPalette.paperCard)
                    .overlay(
                        Path { p in
                            p.move(to: CGPoint(x: 1, y: 1))
                            p.addLine(to: CGPoint(x: geo.size.width / 2, y: isSealed ? geo.size.height * 0.55 : geo.size.height * 0.30))
                            p.addLine(to: CGPoint(x: geo.size.width - 1, y: 1))
                        }
                        .stroke(PactPalette.paperRule, lineWidth: 1)
                    )
                }
                .frame(height: 190)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(spacing: 12) {
                    WaxSealView(
                        size: 76,
                        color: sealColor,
                        label: emblem == .initial ? initialLetter : nil,
                        italicLabel: true,
                        systemImage: emblem.systemImage,
                        seed: 75
                    )
                    .offset(y: isSealed ? 4 : (reduceMotion ? 4 : -38))
                    .opacity(isSealed ? 1.0 : 0.30)
                    .scaleEffect(isSealed ? 1.0 : (reduceMotion ? 1.0 : 1.15))
                    .animation(
                        PactMotion.transition(reduceMotion: reduceMotion, standard: .spring(response: 0.45, dampingFraction: 0.68)),
                        value: isSealed
                    )

                    Text(String(format: String(localized: "onboarding.letter.opensFormat"), openDateLabel))
                        .font(PactFonts.frauncesItalic(14))
                        .foregroundStyle(PactPalette.inkSecondary)
                }
            }
    }
}

// MARK: - 25-Task Curated Library Picker Sheet (Issue #3 Screen 11)

struct TaskLibraryPickerSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var drafts: [PactCommitmentDraft]
    @State private var selectedCategory: PactTaskCategory = .move
    @State private var customTitle: String = ""
    @State private var customKind: CommitmentKind = .check

    private var atMaxLimit: Bool {
        drafts.count >= PactTaskLibrary.maxCommitmentsPerPact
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

                    // Category tabs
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

                    // 5 curated tasks in selected category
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

                    // Write your own custom habit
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

                        // 5 task types matching T2Library.dc.html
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
        case .check, .photo, .avoid: target = 1; step = 1
        case .water: target = 64; step = 8
        case .pages: target = 10; step = 5
        case .minutes: target = 30; step = 15
        }
        drafts.append(PactCommitmentDraft(title: trimmed, kind: customKind, targetValue: target, stepValue: step))
        customTitle = ""
    }
}
