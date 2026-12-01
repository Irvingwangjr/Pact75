import SwiftUI
import SwiftData

/// 3-Step, 30-Second Onboarding & Custom Pact Creator.
/// Step 1: Pick duration preset (30 / 60 / 75 / 90 days)
/// Step 2: Tailor daily commitments & add custom anchors
/// Step 3: Sign Your Pact with the tactile Terracotta Wax Seal
struct PactOnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue

    var isModalCreation: Bool = false
    var onComplete: (Pact) -> Void
    var onCancel: (() -> Void)? = nil

    @State private var step: Int = 0
    @State private var selectedPresetID: String = PactPreset.all[0].id
    @State private var pactTitle: String = PactPreset.all[0].title
    @State private var targetDays: Int = PactPreset.all[0].targetDays
    @State private var drafts: [PactCommitmentDraft] = PactPreset.all[0].commitments
    @State private var newCommitmentTitle: String = ""
    @State private var newCommitmentKind: CommitmentKind = .check
    @State private var isStamping: Bool = false

    private var waterUnit: WaterUnit {
        WaterUnit(rawValue: waterUnitRaw) ?? .oz
    }

    private var activeDrafts: [PactCommitmentDraft] {
        drafts.filter { $0.isSelected }
    }

    var body: some View {
        ZStack {
            PactPalette.paperCanvas.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if step == 0 {
                            durationStep
                        } else if step == 1 {
                            commitmentsStep
                        } else {
                            sealStep
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }

                bottomActionBar
            }
        }
        .preferredColorScheme(.light)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 12) {
            if step > 0 {
                Button {
                    withAnimation(.snappy(duration: 0.22)) { step -= 1 }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .frame(width: 44, height: 44, alignment: .leading)
                }
                .accessibilityLabel(String(localized: "common.back"))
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

            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= step ? PactPalette.waxTerracotta : PactPalette.paperRule)
                        .frame(width: idx == step ? 26 : 10, height: 6)
                        .animation(.snappy(duration: 0.2), value: step)
                }
            }
            .accessibilityHidden(true)

            Spacer()

            Text("\(step + 1) / 3")
                .font(.footnote.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(PactPalette.inkSecondary)
                .frame(width: 44, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    // MARK: - Step 1: Choose Duration & Preset

    private var durationStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "onboarding.step1.title"))
                    .font(PactTypography.heroDay)
                    .foregroundStyle(PactPalette.inkPrimary)

                Text(String(localized: "onboarding.step1.subtitle"))
                    .font(.body)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            VStack(spacing: 12) {
                ForEach(PactPreset.all) { preset in
                    let isSelected = selectedPresetID == preset.id
                    Button {
                        PactHaptics.tick()
                        selectedPresetID = preset.id
                        pactTitle = preset.title
                        targetDays = preset.targetDays
                        drafts = preset.commitments
                    } label: {
                        HStack(alignment: .center, spacing: 14) {
                            Text("\(preset.targetDays)")
                                .font(.system(size: 24, weight: .bold, design: .serif))
                                .monospacedDigit()
                                .foregroundStyle(isSelected ? .white : PactPalette.inkPrimary)
                                .frame(width: 54, height: 54)
                                .background(
                                    isSelected ? PactPalette.waxTerracotta : PactPalette.paperElevated,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )

                            VStack(alignment: .leading, spacing: 4) {
                                Text(preset.title)
                                    .font(PactTypography.cardTitle)
                                    .foregroundStyle(PactPalette.inkPrimary)
                                Text(preset.subtitle)
                                    .font(.footnote)
                                    .foregroundStyle(PactPalette.inkSecondary)
                                    .multilineTextAlignment(.leading)
                            }

                            Spacer(minLength: 8)

                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(isSelected ? PactPalette.waxTerracotta : PactPalette.paperRule)
                        }
                        .paperSheet(
                            fill: PactPalette.paperCard,
                            border: isSelected ? PactPalette.waxTerracotta : PactPalette.paperRule
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("onboardingPreset_\(preset.id)")
                }
            }
        }
    }

    // MARK: - Step 2: Customize Commitments

    private var commitmentsStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "onboarding.step2.title"))
                    .font(PactTypography.heroDay)
                    .foregroundStyle(PactPalette.inkPrimary)

                Text(String(localized: "onboarding.step2.subtitle"))
                    .font(.body)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "onboarding.pactNameLabel"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)

                TextField(String(localized: "onboarding.pactNamePlaceholder"), text: $pactTitle)
                    .font(.body.weight(.medium))
                    .foregroundStyle(PactPalette.inkPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                    )
            }

            VStack(spacing: 0) {
                ForEach(Array(drafts.enumerated()), id: \.element.id) { index, draft in
                    Button {
                        PactHaptics.tick()
                        drafts[index].isSelected.toggle()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: draft.symbolName)
                                .font(.body.weight(.medium))
                                .foregroundStyle(draft.isSelected ? PactPalette.sageForest : PactPalette.inkMuted)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(draft.title)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(draft.isSelected ? PactPalette.inkPrimary : PactPalette.inkMuted)
                                Text(commitmentMetaLabel(draft))
                                    .font(.caption)
                                    .foregroundStyle(PactPalette.inkSecondary)
                            }

                            Spacer()

                            Image(systemName: draft.isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(draft.isSelected ? PactPalette.sageForest : PactPalette.paperRule)
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if index < drafts.count - 1 {
                        Divider()
                            .overlay(PactPalette.paperRule)
                            .padding(.leading, 56)
                    }
                }
            }
            .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
            )

            // Add custom commitment row
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "onboarding.addCustomHeader"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)

                HStack(spacing: 10) {
                    TextField(String(localized: "onboarding.addCustomPlaceholder"), text: $newCommitmentTitle)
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
                        addCustomCommitment()
                    } label: {
                        Text(String(localized: "common.add"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(
                                newCommitmentTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? PactPalette.inkMuted
                                    : PactPalette.sageForest,
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                    }
                    .disabled(newCommitmentTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("onboardingAddCustomButton")
                }

                Picker(String(localized: "onboarding.commitmentType"), selection: $newCommitmentKind) {
                    ForEach(CommitmentKind.allCases) { kind in
                        Text(kind.displayLabel).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
            }
            .paperSheet(fill: PactPalette.paperElevated, border: PactPalette.paperRule)
        }
    }

    // MARK: - Step 3: Sign & Wax Seal Contract

    private var sealStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "onboarding.step3.title"))
                    .font(PactTypography.heroDay)
                    .foregroundStyle(PactPalette.inkPrimary)

                Text(String(localized: "onboarding.step3.subtitle"))
                    .font(.body)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(pactTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "\(targetDays)-Day Personal Pact" : pactTitle)
                            .font(PactTypography.sectionHeading)
                            .foregroundStyle(PactPalette.inkPrimary)

                        let todayKey = PactCalendarEngine.dateKey(from: Date())
                        let endKey = PactCalendarEngine.addingDays(targetDays - 1, to: todayKey)
                        Text(String(format: String(localized: "onboarding.dateSpanFormat"), targetDays, PactCalendarEngine.shortLabel(for: todayKey), PactCalendarEngine.shortLabel(for: endKey)))
                            .font(.footnote)
                            .foregroundStyle(PactPalette.inkSecondary)
                    }

                    Spacer()

                    waxSealMark(dayText: "\(targetDays)")
                }

                Divider().overlay(PactPalette.paperRule)

                VStack(alignment: .leading, spacing: 10) {
                    ForEach(activeDrafts) { item in
                        HStack(spacing: 10) {
                            Image(systemName: item.symbolName)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(PactPalette.sageForest)
                                .frame(width: 22)
                            Text(item.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(PactPalette.inkPrimary)
                            Spacer()
                            Text(commitmentMetaLabel(item))
                                .font(.caption)
                                .foregroundStyle(PactPalette.inkSecondary)
                        }
                    }
                }

                Divider().overlay(PactPalette.paperRule)

                HStack(spacing: 10) {
                    Image(systemName: "shield.lefthalf.filled")
                        .foregroundStyle(PactPalette.pauseAmber)
                    Text(String(localized: "onboarding.fairPromise"))
                        .font(.caption)
                        .foregroundStyle(PactPalette.inkSecondary)
                }
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 20)
        }
    }

    private func waxSealMark(dayText: String) -> some View {
        ZStack {
            Circle()
                .fill(PactPalette.waxTerracotta)
                .frame(width: 62, height: 62)
            Circle()
                .strokeBorder(PactPalette.paperCanvas.opacity(0.45), lineWidth: 1.5)
                .frame(width: 50, height: 50)
            Text(dayText)
                .font(.system(size: 20, weight: .bold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(PactPalette.paperCanvas)
        }
        .scaleEffect(isStamping ? 0.92 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.65), value: isStamping)
    }

    // MARK: - Bottom Bar

    private var bottomActionBar: some View {
        VStack(spacing: 0) {
            Divider().overlay(PactPalette.paperRule)

            if step < 2 {
                Button {
                    PactHaptics.tap()
                    withAnimation(.snappy(duration: 0.24)) { step += 1 }
                } label: {
                    Text(String(localized: "common.continue"))
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 52)
                        .background(
                            (step == 1 && activeDrafts.isEmpty) ? PactPalette.inkMuted : PactPalette.inkPrimary,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                }
                .disabled(step == 1 && activeDrafts.isEmpty)
                .accessibilityIdentifier("onboardingNextButton")
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            } else {
                Button {
                    signAndCreatePact()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "seal.fill")
                        Text(String(localized: "onboarding.signPactCTA"))
                            .font(.headline)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 54)
                    .background(PactPalette.waxTerracotta, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .accessibilityIdentifier("onboardingSignPactButton")
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
        }
        .background(PactPalette.paperCanvas)
    }

    // MARK: - Helpers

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
        }
    }

    private func addCustomCommitment() {
        let trimmed = newCommitmentTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        PactHaptics.tick()
        let target: Double
        let stepVal: Double
        switch newCommitmentKind {
        case .check:
            target = 1; stepVal = 1
        case .water:
            target = 64; stepVal = 8
        case .pages:
            target = 10; stepVal = 5
        case .minutes:
            target = 30; stepVal = 15
        }
        drafts.append(PactCommitmentDraft(title: trimmed, kind: newCommitmentKind, targetValue: target, stepValue: stepVal))
        newCommitmentTitle = ""
    }

    private func signAndCreatePact() {
        isStamping = true
        PactHaptics.waxSealStamp()

        let finalTitle = pactTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let todayKey = PactCalendarEngine.dateKey(from: Date())
        let pact = Pact(
            title: finalTitle.isEmpty ? "\(targetDays)-Day Personal Reset" : finalTitle,
            targetDays: targetDays,
            startDateKey: todayKey,
            isActive: true,
            isSample: false
        )

        let chosen = activeDrafts.isEmpty ? Array(drafts.prefix(1)) : activeDrafts
        let models = chosen.enumerated().map { idx, draft in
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
        PactTelemetry.track("onboarding_signed", properties: [
            "target_days": targetDays,
            "commitments_count": models.count,
            "is_modal_creation": isModalCreation
        ])
        onComplete(pact)
    }
}
