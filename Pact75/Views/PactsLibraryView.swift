import SwiftUI
import SwiftData

/// Tab 3 — Active & Archived Pacts Switcher, Amend Pact (T4Amend), Dual Visual Theme Picker (Editorial A / Soft Girl B),
/// Sealed Letter Preview, Preferences, Export & Collapsible Developer / App Review Tools.
struct PactsLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store

    let pacts: [Pact]
    let theme: PactVisualTheme
    @Binding var selectedPactID: UUID?
    let onRequestNewPact: () -> Void
    let onOpenPaywall: () -> Void

    @AppStorage("pactVisualTheme") private var visualThemeRaw: String = PactVisualTheme.editorial.rawValue
    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue
    @AppStorage("dailyReminderEnabled") private var reminderEnabled: Bool = false
    @AppStorage("dailyReminderHour") private var reminderHour: Int = 21
    @AppStorage("dailyReminderMinute") private var reminderMinute: Int = 30
    @State private var showDeveloperSection: Bool = false
    @State private var showingAmendSheet: Bool = false
    @State private var showingLetterSheet: Bool = false
    @State private var cachedCSVURL: URL? = nil

    private var activePact: Pact? {
        pacts.first { $0.id == selectedPactID } ?? pacts.first
    }

    private var hasSamplePact: Bool {
        pacts.contains { $0.isSample }
    }

    private var sealColor: Color {
        theme == .softGirl ? PactPalette.softBerry : PactPalette.color(forHex: activePact?.sealColorHex ?? PactSealColor.rose.rawValue)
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
        ZStack {
            PactCanvasBackground(theme: theme)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    headerBar
                    pactsSection
                    if let pact = activePact {
                        amendPactRow(pact)
                    }
                    if let pact = activePact, !pact.letterToDay75.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        sealedLetterCard(pact)
                    }
                    themeSwitcherSection
                    preferencesSection
                    exportAndMembershipSection
                    developerToolsSection
                    legalFooterSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 148)
            }
        }
        .sheet(isPresented: $showingAmendSheet) {
            if let pact = activePact {
                AmendPactSheetView(pact: pact, theme: theme)
            }
        }
        .sheet(isPresented: $showingLetterSheet) {
            if let pact = activePact {
                openedLetterSheet(pact)
            }
        }
        .task(id: "\(activePact?.id.uuidString ?? "")-\(activePact?.dayLogs.count ?? 0)") {
            if let pact = activePact {
                cachedCSVURL = PactCSVExporter.exportURL(pact: pact)
            } else {
                cachedCSVURL = nil
            }
        }
    }

    // MARK: - Editorial / Soft Girl Header

    private var headerBar: some View {
        HStack(alignment: .center) {
            Text(theme == .softGirl ? String(localized: "tab.me") : String(localized: "pacts.yourPactsHeading"))
                .font(PactFonts.frauncesBold(30))
                .foregroundStyle(theme == .softGirl ? PactPalette.softInkPrimary : PactPalette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer()

            Button {
                PactHaptics.tap()
                onRequestNewPact()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                    Text(String(localized: "pacts.newPact"))
                        .font(PactFonts.interSemiBold(13))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(minHeight: 38)
                .background(sealColor, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("newPactButton")
        }
    }

    // MARK: - Active Pacts List

    private var pactsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !store.isPro {
                Text(String(localized: "pacts.freeOneActiveLabel"))
                    .font(PactFonts.interRegular(12))
                    .foregroundStyle(theme == .softGirl ? PactPalette.softInkSecondary : PactPalette.inkSecondary)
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
                                WaxSealView(
                                    size: 42,
                                    color: color,
                                    label: theme == .softGirl ? nil : "\(snap.currentDayNumber)",
                                    systemImage: theme == .softGirl ? "heart.fill" : nil,
                                    isSoftGirl: theme == .softGirl,
                                    seed: snap.currentDayNumber
                                )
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
                                        .font(PactFonts.interSemiBold(15))
                                        .foregroundStyle(PactPalette.inkPrimary)
                                        .lineLimit(1)
                                    if pact.isSample {
                                        Text(String(localized: "common.sampleBadge"))
                                            .font(PactFonts.interSemiBold(11))
                                            .foregroundStyle(PactPalette.pauseAmber)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(PactPalette.pauseSoft, in: Capsule())
                                    }
                                }
                                Text(String(format: String(localized: "pacts.rowMetaFormat"), snap.completedDaysCount, pact.targetDays, snap.currentStreak))
                                    .font(PactFonts.interRegular(12))
                                    .monospacedDigit()
                                    .foregroundStyle(PactPalette.inkSecondary)
                            }

                            Spacer()

                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(theme == .softGirl ? PactPalette.softStrawberry : PactPalette.sageForest)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if idx < pacts.count - 1 {
                        Divider().overlay(PactPalette.paperElevated).padding(.leading, 66)
                    }
                }
            }
            .background(theme == .softGirl ? Color.white.opacity(0.85) : PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
            )
        }
    }

    // MARK: - Amend Active Pact Entry (T4Amend)

    private func amendPactRow(_ pact: Pact) -> some View {
        Button {
            PactHaptics.tick()
            showingAmendSheet = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "slider.horizontal.3")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(sealColor)
                    .frame(width: 34, height: 34)
                    .background(PactPalette.waxTerracottaSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "pacts.amendTitle"))
                        .font(PactFonts.interSemiBold(15))
                        .foregroundStyle(PactPalette.inkPrimary)
                    Text(pact.amendments.isEmpty
                         ? String(localized: "pacts.amendSubtitle")
                         : String(format: String(localized: "pacts.amendCountFormat"), pact.amendments.count))
                        .font(PactFonts.interRegular(12))
                        .foregroundStyle(PactPalette.inkSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PactPalette.inkMuted)
            }
            .paperSheet(
                fill: theme == .softGirl ? Color.white.opacity(0.85) : PactPalette.paperCard,
                border: PactPalette.paperRule,
                cornerRadius: 18,
                padding: 14
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("amendPactButton")
    }

    // MARK: - Dual Theme Switcher (A · Editorial vs B · Soft Girl)

    private var themeSwitcherSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "theme.sectionHeading"))
                .font(PactTypography.sectionHeading)
                .foregroundStyle(theme == .softGirl ? PactPalette.softInkPrimary : PactPalette.inkPrimary)

            HStack(spacing: 10) {
                themeCard(.editorial)
                themeCard(.softGirl)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func themeCard(_ option: PactVisualTheme) -> some View {
        let isSelected = (theme == option)
        return Button {
            PactHaptics.selection()
            withAnimation(.snappy(duration: 0.25)) {
                visualThemeRaw = option.rawValue
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                // Mini aesthetic preview bar
                HStack(spacing: 5) {
                    if option == .editorial {
                        Circle().fill(PactPalette.paperCanvas).frame(width: 18, height: 18).overlay(Circle().strokeBorder(PactPalette.paperRule, lineWidth: 1))
                        Circle().fill(PactPalette.waxTerracotta).frame(width: 18, height: 18)
                        Circle().fill(PactPalette.sageForest).frame(width: 18, height: 18)
                    } else {
                        Circle().fill(Color(pactHex: "#FFD9E2")).frame(width: 18, height: 18)
                        Circle().fill(PactPalette.softStrawberry).frame(width: 18, height: 18)
                        Circle().fill(PactPalette.softGoldStar).frame(width: 18, height: 18)
                    }
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(option == .softGirl ? PactPalette.softStrawberry : PactPalette.waxTerracotta)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(option.localizedTitle)
                        .font(PactFonts.frauncesBold(17))
                        .foregroundStyle(option == .softGirl ? PactPalette.softInkPrimary : PactPalette.inkPrimary)
                    Text(option.localizedSubtitle)
                        .font(PactFonts.interRegular(12))
                        .foregroundStyle(option == .softGirl ? PactPalette.softInkSecondary : PactPalette.inkSecondary)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(14)
            .background(
                option == .softGirl
                    ? AnyShapeStyle(LinearGradient(colors: [Color(pactHex: "#FFE7EE"), Color(pactHex: "#FFF4EC")], startPoint: .topLeading, endPoint: .bottomTrailing))
                    : AnyShapeStyle(PactPalette.paperCard),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(
                        isSelected ? (option == .softGirl ? PactPalette.softStrawberry : PactPalette.waxTerracotta) : PactPalette.paperRule,
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("themeOption_\(option.rawValue)")
    }

    // MARK: - Sealed Letter to Day 75 Card

    private func sealedLetterCard(_ pact: Pact) -> some View {
        let todayKey = PactCalendarEngine.dateKey(from: Date())
        let isUnlocked = !pact.letterOpenDateKey.isEmpty && todayKey >= pact.letterOpenDateKey
        let openDateLabel = pact.letterOpenDateKey.isEmpty
            ? String(format: String(localized: "today.dayNumberOnlyFormat"), pact.targetDays)
            : PactCalendarEngine.shortLabel(for: pact.letterOpenDateKey)

        return Button {
            if isUnlocked {
                PactHaptics.letterOpen()
                showingLetterSheet = true
            } else {
                PactHaptics.tick()
            }
        } label: {
            HStack(spacing: 14) {
                WaxSealView(
                    size: 46,
                    color: PactPalette.color(forHex: pact.sealColorHex),
                    label: pact.resolvedEmblem == .initial ? pact.initialLetter : nil,
                    italicLabel: true,
                    systemImage: pact.resolvedEmblem.systemImage,
                    isSoftGirl: theme == .softGirl,
                    seed: 75
                )
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(localized: "pacts.sealedLetterTitle"))
                        .font(PactFonts.interSemiBold(14))
                        .foregroundStyle(PactPalette.inkPrimary)
                    Text(isUnlocked
                         ? String(localized: "pacts.sealedLetterUnlocked")
                         : String(format: String(localized: "pacts.sealedLetterOpensFormat"), openDateLabel))
                        .font(PactFonts.interRegular(12))
                        .foregroundStyle(isUnlocked ? sealColor : PactPalette.inkSecondary)
                }
                Spacer()
                Image(systemName: isUnlocked ? "envelope.open.fill" : "envelope.fill")
                    .foregroundStyle(isUnlocked ? sealColor : PactPalette.inkMuted)
            }
            .paperSheet(
                fill: theme == .softGirl ? Color.white.opacity(0.85) : PactPalette.paperCard,
                border: isUnlocked ? sealColor.opacity(0.45) : PactPalette.paperRule,
                cornerRadius: 18,
                padding: 14
            )
        }
        .buttonStyle(.plain)
        .accessibilityHint(isUnlocked ? Text(String(localized: "pacts.sealedLetterTapToOpen")) : Text(""))
        .accessibilityIdentifier("sealedLetterCardButton")
    }

    private func openedLetterSheet(_ pact: Pact) -> some View {
        NavigationStack {
            ZStack {
                PactCanvasBackground(theme: theme)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack {
                            WaxSealView(
                                size: 54,
                                color: PactPalette.color(forHex: pact.sealColorHex),
                                label: pact.resolvedEmblem == .initial ? pact.initialLetter : nil,
                                italicLabel: true,
                                systemImage: pact.resolvedEmblem.systemImage,
                                isSoftGirl: theme == .softGirl,
                                seed: 75
                            )
                            VStack(alignment: .leading, spacing: 3) {
                                Text(String(format: String(localized: "pacts.sealedLetterSheetTitle"), pact.targetDays))
                                    .font(PactFonts.frauncesBold(22))
                                    .foregroundStyle(PactPalette.inkPrimary)
                                Text(PactCalendarEngine.shortLabel(for: pact.startDateKey))
                                    .font(PactFonts.interRegular(13))
                                    .foregroundStyle(PactPalette.inkSecondary)
                            }
                            Spacer()
                        }

                        Text(pact.letterToDay75)
                            .font(PactFonts.frauncesItalic(18))
                            .foregroundStyle(PactPalette.inkPrimary)
                            .lineSpacing(6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 18, padding: 18)
                    }
                    .padding(20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.done")) {
                        showingLetterSheet = false
                    }
                    .foregroundStyle(sealColor)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Preferences (Hydration Unit + Daily Reminder)

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "pacts.preferencesHeading"))
                .font(PactTypography.sectionHeading)
                .foregroundStyle(theme == .softGirl ? PactPalette.softInkPrimary : PactPalette.inkPrimary)

            VStack(spacing: 14) {
                HStack {
                    Label(String(localized: "pacts.waterUnitLabel"), systemImage: "drop.fill")
                        .font(PactFonts.interRegular(15))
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

                Divider().overlay(PactPalette.paperElevated)

                Toggle(isOn: $reminderEnabled) {
                    Label(
                        String(format: String(localized: "pacts.reminderLabelFormat"), String(format: "%02d:%02d", reminderHour, reminderMinute)),
                        systemImage: "bell"
                    )
                    .font(PactFonts.interRegular(15))
                    .foregroundStyle(PactPalette.inkPrimary)
                }
                .tint(theme == .softGirl ? PactPalette.softStrawberry : PactPalette.sageForest)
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
            .paperSheet(
                fill: theme == .softGirl ? Color.white.opacity(0.85) : PactPalette.paperCard,
                border: PactPalette.paperRule,
                cornerRadius: 18,
                padding: 14
            )
        }
    }

    // MARK: - Membership & CSV Export

    private var exportAndMembershipSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let csvURL = cachedCSVURL {
                ShareLink(item: csvURL) {
                    HStack {
                        Label(String(localized: "pacts.exportCSV"), systemImage: "doc.plaintext")
                            .font(PactFonts.interMedium(15))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Spacer()
                        Image(systemName: "square.and.arrow.up")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(PactPalette.sageForest)
                    }
                    .paperSheet(
                        fill: theme == .softGirl ? Color.white.opacity(0.85) : PactPalette.paperCard,
                        border: PactPalette.paperRule,
                        cornerRadius: 18,
                        padding: 14
                    )
                }
                .accessibilityIdentifier("exportCSVLink")
            }

            Button {
                PactHaptics.tap()
                onOpenPaywall()
            } label: {
                HStack(spacing: 12) {
                    WaxSealView(size: 38, color: sealColor, label: theme == .softGirl ? nil : "75", systemImage: theme == .softGirl ? "heart.fill" : nil, isSoftGirl: theme == .softGirl, seed: 75)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.isPro ? String(localized: "pacts.proActiveTitle") : String(localized: "pacts.upgradeTitle"))
                            .font(PactFonts.interSemiBold(15))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Text(store.isPro ? String(localized: "pacts.proActiveCaption") : String(localized: "pacts.upgradeCaption"))
                            .font(PactFonts.interRegular(12))
                            .foregroundStyle(PactPalette.inkSecondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(PactPalette.inkMuted)
                }
                .paperSheet(
                    fill: store.isPro ? PactPalette.sageSoft : PactPalette.waxTerracottaSoft,
                    border: store.isPro ? PactPalette.sageForest.opacity(0.35) : sealColor.opacity(0.4),
                    cornerRadius: 18,
                    padding: 14
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("openPaywallButton")
        }
    }

    // MARK: - Collapsible Developer / App Review Section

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
                        .font(PactFonts.interMedium(14))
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
                Divider().overlay(PactPalette.paperElevated)
                Toggle(isOn: Binding(
                    get: { hasSamplePact },
                    set: { enabled in
                        toggleSamplePact(enabled: enabled)
                    }
                )) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(String(localized: "pacts.sampleToggleTitle"))
                            .font(PactFonts.interMedium(14))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Text(String(localized: "pacts.sampleToggleCaption"))
                            .font(PactFonts.interRegular(12))
                            .foregroundStyle(PactPalette.inkSecondary)
                    }
                }
                .tint(PactPalette.sageForest)
                .accessibilityIdentifier("samplePactToggle")
            }
        }
        .paperSheet(
            fill: theme == .softGirl ? Color.white.opacity(0.85) : PactPalette.paperCard,
            border: PactPalette.paperRule,
            cornerRadius: 18,
            padding: 14
        )
    }

    // MARK: - Legal & Privacy Footer

    private var legalFooterSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                Link(String(localized: "legal.privacy"), destination: AppConfig.privacyPolicyURL)
                Link(String(localized: "legal.terms"), destination: AppConfig.termsOfServiceURL)
                Link(String(localized: "legal.support"), destination: AppConfig.supportURL)
            }
            .font(PactFonts.interMedium(13))
            .foregroundStyle(PactPalette.inkSecondary)

            Text(String(localized: "legal.onDeviceNotice"))
                .font(PactFonts.interRegular(12))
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
