import SwiftUI
import SwiftData

/// Tab 3 — Active & Archived Pacts Switcher, Amend Pact (T4Amend), Keepsake cover chooser,
/// Sealed Letter Preview, Preferences, Export & Collapsible Developer / App Review Tools.
struct PactsLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store

    let pacts: [Pact]
    let theme: PactVisualTheme
    @Binding var selectedPactID: UUID?
    let onRequestNewPact: () -> Void
    let onOpenPaywall: () -> Void
    let onOpenClosingPage: () -> Void

    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue
    @AppStorage("dailyReminderEnabled") private var reminderEnabled: Bool = false
    @AppStorage("dailyReminderHour") private var reminderHour: Int = 21
    @AppStorage("dailyReminderMinute") private var reminderMinute: Int = 30
    @State private var showDataSection: Bool = false
    @State private var showDeveloperSection: Bool = false
    @State private var showingAmendSheet: Bool = false
    @State private var showingLetterSheet: Bool = false
    @State private var cachedCSVURL: URL? = nil

    private var activePacts: [Pact] {
        pacts.filter(\.isActive)
    }

    private var archivedPacts: [Pact] {
        pacts.filter(\.isArchived)
    }

    private var activePact: Pact? {
        pacts.first { $0.id == selectedPactID } ?? activePacts.first ?? pacts.first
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
                    if !archivedPacts.isEmpty {
                        archivedShelfSection
                    }
                    if let pact = activePact {
                        let snap = PactCalendarEngine.buildSnapshot(pact: pact)
                        if pact.isArchived || snap.isEligibleToArchive {
                            closingPageRow(pact)
                        }
                        if pact.isActive {
                            amendPactRow(pact, snapshot: snap)
                        } else {
                            archivedHistoryRow(pact)
                        }
                    }
                    if let pact = activePact, !pact.letterToDay75.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        sealedLetterCard(pact)
                    }
                    coverSection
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
                OpenedDayOneLetterSheet(pact: pact)
            }
        }
        .task(id: "\(activePact?.id.uuidString ?? "")-\(activePact?.dayLogs.count ?? 0)-\(activePact?.isActive ?? true)") {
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

            if !activePacts.isEmpty {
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
    }

    // MARK: - Active Pacts List

    private var pactsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !store.isPro && !activePacts.isEmpty {
                Text(String(localized: "pacts.freeOneActiveLabel"))
                    .font(PactFonts.interRegular(12))
                    .foregroundStyle(theme == .softGirl ? PactPalette.softInkSecondary : PactPalette.inkSecondary)
            }

            if activePacts.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text(String(localized: "pacts.emptyActiveTitle"))
                        .font(PactTypography.sectionHeading)
                        .foregroundStyle(PactPalette.inkPrimary)
                    Text(String(localized: "pacts.emptyActiveSubtitle"))
                        .font(PactFonts.interRegular(14))
                        .foregroundStyle(PactPalette.inkSecondary)
                    Button {
                        PactHaptics.tap()
                        onRequestNewPact()
                    } label: {
                        Text(String(localized: "closing.startNewPact"))
                            .font(PactFonts.interSemiBold(15))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 46)
                            .background(PactPalette.waxTerracotta, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("emptyActiveSlotNewPactButton")
                }
                .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 20, padding: 16)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(activePacts.enumerated()), id: \.element.id) { idx, pact in
                        let snap = PactCalendarEngine.buildSnapshot(pact: pact)
                        let isSelected = (pact.id == activePact?.id)
                        let color = PactPalette.color(forHex: pact.sealColorHex)

                        Button {
                            PactHaptics.tick()
                            selectedPactID = pact.id
                        } label: {
                            HStack(spacing: 12) {
                                if snap.cells.contains(where: { $0.dateKey == snap.todayDateKey && $0.state == .completed }) {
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
                                            .lineLimit(3)
                                            .multilineTextAlignment(.leading)
                                            .fixedSize(horizontal: false, vertical: true)
                                        if pact.isSample {
                                            Text(String(localized: "common.sampleBadge"))
                                                .font(PactFonts.interSemiBold(11))
                                                .foregroundStyle(PactPalette.pauseAmber)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .fixedSize(horizontal: true, vertical: true)
                                                .background(PactPalette.pauseSoft, in: Capsule())
                                        }
                                    }
                                    Text(String(format: String(localized: "pacts.rowMetaFormat"), snap.completedDaysCount, pact.targetDays, snap.currentStreak))
                                        .font(PactFonts.interRegular(12))
                                        .monospacedDigit()
                                        .foregroundStyle(PactPalette.inkSecondary)
                                }

                                Spacer(minLength: 0)

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(theme == .softGirl ? PactPalette.softStrawberry : PactPalette.sageForest)
                                        .fixedSize()
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < activePacts.count - 1 {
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
    }

    // MARK: - On the Shelf (Archived Pacts — Screen 41)

    private var archivedShelfSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "pacts.onTheShelfHeading"))
                .font(PactTypography.sectionHeading)
                .foregroundStyle(PactPalette.inkPrimary)

            VStack(spacing: 0) {
                ForEach(Array(archivedPacts.enumerated()), id: \.element.id) { idx, pact in
                    let snap = PactCalendarEngine.buildSnapshot(pact: pact)
                    let isSelected = (pact.id == activePact?.id)

                    Button {
                        PactHaptics.tick()
                        selectedPactID = pact.id
                    } label: {
                        HStack(spacing: 12) {
                            if snap.completedDaysCount > 0 {
                                WaxSealView(
                                    size: 40,
                                    color: PactPalette.waxTerracotta,
                                    label: "\(snap.completedDaysCount)",
                                    seed: snap.completedDaysCount
                                )
                            } else {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(PactPalette.paperElevated)
                                        .frame(width: 40, height: 40)
                                    Image(systemName: "book.closed.fill")
                                        .foregroundStyle(PactPalette.inkSecondary)
                                }
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(pact.title)
                                    .font(PactFonts.interSemiBold(15))
                                    .foregroundStyle(PactPalette.inkPrimary)
                                    .lineLimit(3)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(String(format: String(localized: "pacts.shelfMetaFormat"), pact.targetDays, snap.completedDaysCount))
                                    .font(PactFonts.interRegular(12))
                                    .monospacedDigit()
                                    .foregroundStyle(PactPalette.inkSecondary)
                            }

                            Spacer(minLength: 0)

                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(PactPalette.sageForest)
                                    .fixedSize()
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(PactPalette.inkMuted)
                                    .fixedSize()
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("archivedPactRow_\(idx)")

                    if idx < archivedPacts.count - 1 {
                        Divider().overlay(PactPalette.paperElevated).padding(.leading, 66)
                    }
                }
            }
            .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
            )
        }
        .accessibilityIdentifier("archivedShelfSection")
    }

    private func closingPageRow(_ pact: Pact) -> some View {
        Button {
            PactHaptics.tick()
            onOpenClosingPage()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "book.closed.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PactPalette.waxTerracotta)
                    .frame(width: 34, height: 34)
                    .background(PactPalette.waxTerracottaSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "journal.closing"))
                        .font(PactFonts.interSemiBold(15))
                        .foregroundStyle(PactPalette.inkPrimary)
                    Text(pact.isArchived
                         ? String(localized: "closing.archivedBanner")
                         : String(localized: "closing.readyBannerSubtitle"))
                        .font(PactFonts.interRegular(12))
                        .foregroundStyle(PactPalette.inkSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PactPalette.inkMuted)
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 18, padding: 14)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("openClosingPageButton")
    }

    private func archivedHistoryRow(_ pact: Pact) -> some View {
        Button {
            PactHaptics.tick()
            showingAmendSheet = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .frame(width: 34, height: 34)
                    .background(PactPalette.paperElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "amend.historyHeading"))
                        .font(PactFonts.interSemiBold(15))
                        .foregroundStyle(PactPalette.inkPrimary)
                    Text(String(localized: "archived.readOnlyNotice"))
                        .font(PactFonts.interRegular(12))
                        .foregroundStyle(PactPalette.inkSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PactPalette.inkMuted)
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 18, padding: 14)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("viewArchivedHistoryButton")
    }

    // MARK: - Amend Active Pact Entry (T4Amend)

    private func amendPactRow(_ pact: Pact, snapshot: PactSnapshot) -> some View {
        let canAmendNow = pact.canAmend(on: snapshot.todayDateKey)

        return Button {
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
                    if !canAmendNow {
                        Text(String(format: String(localized: "journal.nextEdit"), PactCalendarEngine.shortLabel(for: pact.nextAmendmentKey)))
                            .font(PactFonts.interRegular(12))
                            .foregroundStyle(PactPalette.inkSecondary)
                    }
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

    @AppStorage("journalCover") private var cover = 0

    private var coverSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "journal.cover")).font(PactTypography.sectionHeading)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                ForEach(0..<6, id: \.self) { index in
                    Button {
                        cover = index
                    } label: {
                        Color.clear.frame(height: 70)
                            .overlay { Image(keepsakeCovers[index]).resizable().scaledToFill() }
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(cover == index ? PactPalette.waxTerracotta : PactPalette.paperRule, lineWidth: cover == index ? 3 : 1)
                            }
                            .overlay(alignment: .topTrailing) {
                                if cover == index {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.white, PactPalette.waxTerracotta).padding(5)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(String(localized: "journal.cover") + " " + String(index + 1)))
                    .accessibilityAddTraits(cover == index ? .isSelected : [])
                    .accessibilityIdentifier("journalCover_\(index)")
                }
            }
        }
    }

    // MARK: - Sealed Letter to Day 75 Card

    private func sealedLetterCard(_ pact: Pact) -> some View {
        let snapshot = PactCalendarEngine.buildSnapshot(pact: pact)
        let isUnlocked = pact.isArchived || snapshot.isEligibleToArchive || snapshot.todayDateKey >= snapshot.projectedEndDateKey
        let openDateLabel = PactCalendarEngine.shortLabel(for: snapshot.projectedEndDateKey)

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

    // MARK: - Preferences (Hydration Unit + Daily Reminder)

    private var reminderTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderHour, minute: reminderMinute, second: 0, of: .now) ?? .now
        } set: { value in
            reminderHour = Calendar.current.component(.hour, from: value)
            reminderMinute = Calendar.current.component(.minute, from: value)
            if reminderEnabled {
                Task {
                    await PactReminderScheduler.scheduleDailyReminder(enabled: true, hour: reminderHour, minute: reminderMinute)
                }
            }
        }
    }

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
                    Label(String(localized: "pacts.reminderLabel"), systemImage: "bell")
                        .font(PactFonts.interRegular(15))
                        .foregroundStyle(PactPalette.inkPrimary)
                }
                .tint(theme == .softGirl ? PactPalette.softStrawberry : PactPalette.sageForest)
                .accessibilityIdentifier("dailyReminderToggle")
                .onChange(of: reminderEnabled) { _, newValue in
                    Task {
                        await PactReminderScheduler.scheduleDailyReminder(
                            enabled: newValue,
                            hour: reminderHour,
                            minute: reminderMinute
                        )
                    }
                }

                if reminderEnabled {
                    Divider().overlay(PactPalette.paperElevated)

                    DatePicker(selection: reminderTime, displayedComponents: .hourAndMinute) {
                        Text(String(localized: "pacts.reminderTime"))
                            .font(PactFonts.interRegular(15))
                            .foregroundStyle(PactPalette.inkPrimary)
                    }
                    .tint(PactPalette.waxTerracotta)
                    .accessibilityIdentifier("dailyReminderTimePicker")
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
            DisclosureGroup(isExpanded: $showDataSection) {
                VStack(alignment: .leading, spacing: 12) {
                    if let csvURL = cachedCSVURL {
                        Divider().overlay(PactPalette.paperElevated)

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
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("exportCSVLink")
                    }

                    Divider().overlay(PactPalette.paperElevated)

                    Text(String(localized: "journal.privacy"))
                        .font(PactFonts.interRegular(12))
                        .foregroundStyle(PactPalette.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("dataExportPrivacyNote")
                }
                .padding(.top, 8)
            } label: {
                Label(String(localized: "pacts.dataTitle"), systemImage: "externaldrive")
                    .font(PactFonts.interMedium(15))
                    .foregroundStyle(PactPalette.inkPrimary)
                    .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                    .contentShape(Rectangle())
                    .accessibilityIdentifier("dataAndExportDisclosure")
            }
            .tint(PactPalette.inkSecondary)
            .paperSheet(
                fill: theme == .softGirl ? Color.white.opacity(0.85) : PactPalette.paperCard,
                border: PactPalette.paperRule,
                cornerRadius: 18,
                padding: 14
            )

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
                    Label(String(localized: "pacts.developerSectionTitle"), systemImage: "book.closed")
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
        HStack(spacing: 16) {
            Link(String(localized: "legal.privacy"), destination: AppConfig.privacyPolicyURL)
                .accessibilityIdentifier("legalPrivacyLink")
            Link(String(localized: "legal.terms"), destination: AppConfig.termsOfServiceURL)
                .accessibilityIdentifier("legalTermsLink")
            Link(String(localized: "legal.support"), destination: AppConfig.supportURL)
                .accessibilityIdentifier("legalSupportLink")
        }
        .font(PactFonts.interMedium(13))
        .foregroundStyle(PactPalette.inkSecondary)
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
            if let fallback = pacts.first(where: { !$0.isSample && $0.isActive }) ?? pacts.first(where: { !$0.isSample }) {
                selectedPactID = fallback.id
            } else {
                selectedPactID = nil
            }
        }
    }
}
