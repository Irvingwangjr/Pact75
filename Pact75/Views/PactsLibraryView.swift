import SwiftUI
import SwiftData

/// Tab 3 — Active & Archived Pacts Switcher, Sealed Letter Preview, Preferences, Export & Collapsible Developer / App Review Tools.
struct PactsLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store

    let pacts: [Pact]
    @Binding var selectedPactID: UUID?
    let onRequestNewPact: () -> Void
    let onOpenPaywall: () -> Void

    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue
    @AppStorage("dailyReminderEnabled") private var reminderEnabled: Bool = false
    @AppStorage("dailyReminderHour") private var reminderHour: Int = 21
    @AppStorage("dailyReminderMinute") private var reminderMinute: Int = 30
    @State private var showDeveloperSection: Bool = false

    private var activePact: Pact? {
        pacts.first { $0.id == selectedPactID } ?? pacts.first
    }

    private var hasSamplePact: Bool {
        pacts.contains { $0.isSample }
    }

    private var waterUnitBinding: Binding<WaterUnit> {
        Binding(
            get: { WaterUnit(rawValue: waterUnitRaw) ?? .oz },
            set: {
                PactHaptics.tick()
                waterUnitRaw = $0.rawValue
            }
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    pactsSection
                    if let pact = activePact, !pact.letterToDay75.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        sealedLetterCard(pact)
                    }
                    preferencesSection
                    exportAndMembershipSection
                    developerToolsSection
                    legalFooterSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(String(localized: "tab.pacts"))
                        .font(.headline)
                        .foregroundStyle(PactPalette.inkPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        PactHaptics.tap()
                        onRequestNewPact()
                    } label: {
                        Label(String(localized: "pacts.newPact"), systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(PactPalette.waxTerracotta)
                    }
                    .accessibilityIdentifier("newPactButton")
                }
            }
        }
    }

    // MARK: - Active Pacts List

    private var pactsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String(localized: "pacts.yourPactsHeading"))
                    .font(PactTypography.sectionHeading)
                    .foregroundStyle(PactPalette.inkPrimary)
                Spacer()
                if !store.isPro {
                    Text(String(localized: "pacts.freeOneActiveLabel"))
                        .font(.caption)
                        .foregroundStyle(PactPalette.inkSecondary)
                }
            }

            VStack(spacing: 0) {
                ForEach(Array(pacts.enumerated()), id: \.element.id) { idx, pact in
                    let snap = PactCalendarEngine.buildSnapshot(pact: pact)
                    let isSelected = (pact.id == activePact?.id)
                    let color = PactPalette.color(forHex: pact.sealColorHex)

                    Button {
                        PactHaptics.tick()
                        selectedPactID = pact.id
                    } label: {
                        HStack(spacing: 12) {
                            if isSelected {
                                WaxSealView(size: 42, color: color, label: "\(snap.currentDayNumber)", seed: snap.currentDayNumber)
                            } else {
                                ZStack {
                                    Circle()
                                        .fill(PactPalette.paperElevated)
                                        .frame(width: 40, height: 40)
                                    Text("\(snap.currentDayNumber)")
                                        .font(PactTypography.sealNumber)
                                        .monospacedDigit()
                                        .foregroundStyle(PactPalette.inkPrimary)
                                }
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(pact.title)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(PactPalette.inkPrimary)
                                        .lineLimit(1)
                                    if pact.isSample {
                                        Text(String(localized: "common.sampleBadge"))
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(PactPalette.pauseAmber)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(PactPalette.pauseSoft, in: Capsule())
                                    }
                                }
                                Text(String(format: String(localized: "pacts.rowMetaFormat"), snap.completedDaysCount, pact.targetDays, snap.currentStreak))
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(PactPalette.inkSecondary)
                            }

                            Spacer()

                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(PactPalette.sageForest)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if idx < pacts.count - 1 {
                        Divider().overlay(PactPalette.paperRule).padding(.leading, 66)
                    }
                }
            }
            .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
            )
        }
    }

    // MARK: - Sealed Letter to Day 75 Card

    private func sealedLetterCard(_ pact: Pact) -> some View {
        let openDateLabel = pact.letterOpenDateKey.isEmpty
            ? "Day \(pact.targetDays)"
            : PactCalendarEngine.shortLabel(for: pact.letterOpenDateKey)
        return HStack(spacing: 14) {
            WaxSealView(
                size: 46,
                color: PactPalette.color(forHex: pact.sealColorHex),
                label: pact.resolvedEmblem == .initial ? pact.initialLetter : nil,
                systemImage: pact.resolvedEmblem.systemImage,
                seed: 75
            )
            VStack(alignment: .leading, spacing: 3) {
                Text(String(localized: "pacts.sealedLetterTitle"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(format: String(localized: "pacts.sealedLetterOpensFormat"), openDateLabel))
                    .font(.caption)
                    .foregroundStyle(PactPalette.inkSecondary)
            }
            Spacer()
            Image(systemName: "envelope.fill")
                .foregroundStyle(PactPalette.inkMuted)
        }
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 14, padding: 14)
    }

    // MARK: - Preferences (Hydration Unit + Daily Reminder)

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "pacts.preferencesHeading"))
                .font(PactTypography.sectionHeading)
                .foregroundStyle(PactPalette.inkPrimary)

            VStack(spacing: 14) {
                HStack {
                    Label(String(localized: "pacts.waterUnitLabel"), systemImage: "drop.fill")
                        .font(.body)
                        .foregroundStyle(PactPalette.inkPrimary)
                    Spacer()
                    Picker(String(localized: "pacts.waterUnitLabel"), selection: waterUnitBinding) {
                        ForEach(WaterUnit.allCases) { unit in
                            Text(unit.label).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 120)
                    .accessibilityIdentifier("waterUnitPicker")
                }

                Divider().overlay(PactPalette.paperRule)

                Toggle(isOn: $reminderEnabled) {
                    Label(
                        String(format: String(localized: "pacts.reminderLabelFormat"), String(format: "%02d:%02d", reminderHour, reminderMinute)),
                        systemImage: "bell"
                    )
                    .font(.body)
                    .foregroundStyle(PactPalette.inkPrimary)
                }
                .tint(PactPalette.sageForest)
                .onChange(of: reminderEnabled) { _, newValue in
                    Task {
                        await PactReminderScheduler.scheduleDailyReminder(
                            enabled: newValue,
                            hour: reminderHour,
                            minute: reminderMinute
                        )
                    }
                }
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 14, padding: 14)
        }
    }

    // MARK: - Membership & CSV Export

    private var exportAndMembershipSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let pact = activePact, let csvURL = PactCSVExporter.exportURL(pact: pact) {
                ShareLink(item: csvURL) {
                    HStack {
                        Label(String(localized: "pacts.exportCSV"), systemImage: "doc.plaintext")
                            .font(.body.weight(.medium))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Spacer()
                        Image(systemName: "square.and.arrow.up")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(PactPalette.sageForest)
                    }
                    .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 14, padding: 14)
                }
                .accessibilityIdentifier("exportCSVLink")
            }

            Button {
                PactHaptics.tap()
                onOpenPaywall()
            } label: {
                HStack(spacing: 12) {
                    WaxSealView(size: 38, label: "75", seed: 75)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.isPro ? String(localized: "pacts.proActiveTitle") : String(localized: "pacts.upgradeTitle"))
                            .font(.body.weight(.semibold))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Text(store.isPro ? String(localized: "pacts.proActiveCaption") : String(localized: "pacts.upgradeCaption"))
                            .font(.caption)
                            .foregroundStyle(PactPalette.inkSecondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(PactPalette.inkMuted)
                }
                .paperSheet(
                    fill: store.isPro ? PactPalette.sageSoft : PactPalette.waxTerracottaSoft,
                    border: store.isPro ? PactPalette.sageForest.opacity(0.35) : PactPalette.waxTerracotta.opacity(0.4),
                    cornerRadius: 14,
                    padding: 14
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("openPaywallButton")
        }
    }

    // MARK: - Collapsible Developer / App Review Section (Issue #2.4)

    private var developerToolsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                PactHaptics.tick()
                withAnimation(.snappy(duration: 0.2)) {
                    showDeveloperSection.toggle()
                }
            } label: {
                HStack {
                    Label(String(localized: "pacts.developerSectionTitle"), systemImage: "wrench.and.screwdriver")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(PactPalette.inkSecondary)
                    Spacer()
                    Image(systemName: showDeveloperSection ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PactPalette.inkMuted)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("developerToolsDisclosureButton")

            if showDeveloperSection {
                Divider().overlay(PactPalette.paperRule)
                Toggle(isOn: Binding(
                    get: { hasSamplePact },
                    set: { enabled in
                        toggleSamplePact(enabled: enabled)
                    }
                )) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(String(localized: "pacts.sampleToggleTitle"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Text(String(localized: "pacts.sampleToggleCaption"))
                            .font(.caption)
                            .foregroundStyle(PactPalette.inkSecondary)
                    }
                }
                .tint(PactPalette.sageForest)
                .accessibilityIdentifier("samplePactToggle")
            }
        }
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 14, padding: 14)
    }

    // MARK: - Legal & Privacy Footer

    private var legalFooterSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                Link(String(localized: "legal.privacy"), destination: AppConfig.privacyPolicyURL)
                Link(String(localized: "legal.terms"), destination: AppConfig.termsOfServiceURL)
                Link(String(localized: "legal.support"), destination: AppConfig.supportURL)
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(PactPalette.inkSecondary)

            Text(String(localized: "legal.onDeviceNotice"))
                .font(.caption)
                .foregroundStyle(PactPalette.inkMuted)
        }
        .padding(.top, 4)
    }

    // MARK: - Sample Pact Helper

    private func toggleSamplePact(enabled: Bool) {
        PactHaptics.tap()
        if enabled {
            guard !hasSamplePact else { return }
            let sample = SamplePactData.createDay14SamplePact()
            modelContext.insert(sample)
            try? modelContext.save()
            selectedPactID = sample.id
        } else {
            for sample in pacts where sample.isSample {
                modelContext.delete(sample)
            }
            try? modelContext.save()
            if let fallback = pacts.first(where: { !$0.isSample }) {
                selectedPactID = fallback.id
            } else {
                selectedPactID = nil
            }
        }
    }
}
