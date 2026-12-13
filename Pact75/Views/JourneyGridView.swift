import SwiftUI
import SwiftData

/// Tab 2 — 75-Day Soft Journal Wax Seal Collection Wall (1:1 Journey.dc.html),
/// Keepsake history, weekly reflection and private search.
struct JourneyGridView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var pact: Pact
    let theme: PactVisualTheme
    let onOpenShareCard: () -> Void
    let onOpenPaywall: () -> Void
    let onOpenPhotoAlbum: () -> Void
    let onOpenClosingPage: () -> Void

    @State private var showingJournal = false
    @State private var inspectedCell: PactDayCell?

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    private var sealColor: Color {
        theme == .softGirl ? PactPalette.softBerry : PactPalette.color(forHex: pact.sealColorHex)
    }

    private var photoItems: [PactPhotoAlbumItem] {
        PactPhotoAlbumBuilder.items(for: pact, snapshot: snapshot)
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    var body: some View {
        ZStack {
            PactCanvasBackground(theme: theme)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    editorialHeader
                    VStack(spacing: 0) {
                        Button {
                            PactHaptics.tick()
                            showingJournal = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "book")
                                    .foregroundStyle(PactPalette.waxTerracotta)
                                Text(String(localized: "journal.browse"))
                                    .font(PactFonts.interSemiBold(15))
                                    .foregroundStyle(PactPalette.inkPrimary)
                                Spacer()
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(PactPalette.waxTerracotta)
                            }
                            .frame(minHeight: 48)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("browseJournal")

                        Divider().overlay(PactPalette.paperRule)

                        Button {
                            PactHaptics.tick()
                            onOpenPhotoAlbum()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "photo.on.rectangle.angled")
                                    .foregroundStyle(PactPalette.waxTerracotta)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(String(localized: "album.memoryAlbumRow"))
                                        .font(PactFonts.interSemiBold(15))
                                        .foregroundStyle(PactPalette.inkPrimary)
                                    Text(photoItems.isEmpty
                                         ? String(localized: "album.rowEmptySubtitle")
                                         : (photoItems.count == 1
                                            ? String(localized: "album.savedPageSingle")
                                            : String(format: String(localized: "album.savedPagesCountFormat"), photoItems.count)))
                                        .font(PactFonts.interRegular(12))
                                        .foregroundStyle(PactPalette.inkSecondary)
                                        .monospacedDigit()
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(PactPalette.inkMuted)
                            }
                            .frame(minHeight: 52)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("openPhotoAlbumButton")

                        if pact.isArchived || snapshot.isEligibleToArchive {
                            Divider().overlay(PactPalette.paperRule)

                            Button {
                                PactHaptics.tick()
                                onOpenClosingPage()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "book.closed.fill")
                                        .foregroundStyle(PactPalette.waxTerracotta)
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
                                .frame(minHeight: 52)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("journeyClosingPageButton")
                        }
                    }
                    WeeklyCueView(pactID: pact.id, day: snapshot.currentDayNumber, editing: pact.isActive)
                    sealCollectionWall
                    if snapshot.pausedDaysCount > 0 {
                        pauseSummaryNote
                    }
                    privatePhotosStrip
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 140)
            }
        }
        .sheet(isPresented: $showingJournal) {
            JournalBrowser(
                pact: pact,
                snapshot: snapshot,
                onOpenPaywall: {
                    showingJournal = false
                    onOpenPaywall()
                },
                onOpenClosingPage: {
                    showingJournal = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        onOpenClosingPage()
                    }
                }
            )
        }
        .sheet(item: $inspectedCell) { cell in
            DayDetailSheetView(
                pact: pact,
                cell: cell,
                snapshot: snapshot,
                onOpenPaywall: {
                    inspectedCell = nil
                    onOpenPaywall()
                }
            )
            .presentationDetents([.medium, .large])
        }
    }

    // MARK: - Minimal Airy Header (Journey.dc.html)

    private var editorialHeader: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                let endLabel = PactCalendarEngine.shortLabel(for: snapshot.projectedEndDateKey)
                if theme == .softGirl {
                    Text("\(pact.title.lowercased()) · \(String(format: String(localized: "journey.endsFormat"), endLabel).lowercased())")
                        .font(PactFonts.caveatBold(22))
                        .foregroundStyle(PactPalette.softRoseText)
                } else {
                    Text("\(pact.title) · \(String(format: String(localized: "journey.endsFormat"), endLabel))")
                        .font(PactFonts.interRegular(13))
                        .foregroundStyle(PactPalette.inkSecondary)
                }

                let countPart = String(format: String(localized: "journey.sealsCountPartFormat"), snapshot.completedDaysCount)
                let collectedWord = String(localized: "journey.collectedWord")
                (Text(countPart)
                    .font(PactFonts.frauncesBold(30))
                    .foregroundStyle(theme == .softGirl ? PactPalette.softInkPrimary : PactPalette.inkPrimary)
                 + Text(" ")
                 + Text(collectedWord)
                    .font(PactFonts.frauncesItalic(30))
                    .foregroundStyle(theme == .softGirl ? PactPalette.softInkMuted : PactPalette.inkSecondary))
                .monospacedDigit()
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Button {
                PactHaptics.tap()
                onOpenShareCard()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                    Text(String(localized: "common.share"))
                        .font(PactFonts.interSemiBold(13))
                }
                .foregroundStyle(sealColor)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .fixedSize(horizontal: true, vertical: false)
                .background(theme == .softGirl ? Color.white.opacity(0.84) : PactPalette.paperCard, in: Capsule())
                .overlay(Capsule().strokeBorder(theme == .softGirl ? Color.white : PactPalette.paperRule, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("journeyShareCardButton")
        }
    }

    // MARK: - 5-Column Wax Seal Collection Wall (Journey.dc.html: 58pt cells, 14pt radius)

    private var sealCollectionWall: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(snapshot.cells) { cell in
                Button {
                    PactHaptics.tick()
                    inspectedCell = cell
                } label: {
                    stampCellView(cell)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("journeyCell_\(cell.dayNumber)")
            }
        }
        .accessibilityIdentifier("journeyStampGrid")
    }

    private func stampCellView(_ cell: PactDayCell) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(cellBackground(cell.state))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(cellBorder(cell.state), lineWidth: cell.state == .todayOpen ? 2 : 1)
                )

            if cell.state == .completed {
                WaxSealView(
                    size: 46,
                    color: PactPalette.color(forHex: pact.sealColorHex),
                    label: theme == .softGirl ? nil : "\(cell.dayNumber)",
                    systemImage: theme == .softGirl ? "heart.fill" : nil,
                    isSoftGirl: theme == .softGirl,
                    seed: cell.dayNumber
                )
            } else if cell.state == .paused {
                Text("II")
                    .font(PactFonts.frauncesBold(16))
                    .foregroundStyle(PactPalette.pauseAmber)
            } else {
                VStack(spacing: 2) {
                    Text("\(cell.dayNumber)")
                        .font(PactFonts.frauncesMedium(16))
                        .monospacedDigit()
                        .foregroundStyle(cellForeground(cell.state))

                    if cell.hasNote || cell.hasPhoto {
                        Circle()
                            .fill(sealColor)
                            .frame(width: 4, height: 4)
                    }
                }
            }
        }
        .frame(height: 58)
        .accessibilityLabel(Text("\(cell.dayNumber)"))
    }

    private func cellBackground(_ state: PactDayCellState) -> Color {
        switch state {
        case .completed:
            return theme == .softGirl ? Color.white.opacity(0.85) : PactPalette.paperCard
        case .paused:
            return PactPalette.pauseSoft
        case .todayOpen:
            return theme == .softGirl ? Color(pactHex: "#FFD9E2") : PactPalette.waxTerracottaSoft
        case .missed:
            return theme == .softGirl ? Color.white.opacity(0.55) : PactPalette.paperElevated
        case .upcoming:
            return theme == .softGirl ? Color.white.opacity(0.45) : PactPalette.paperElevated
        }
    }

    private func cellBorder(_ state: PactDayCellState) -> Color {
        switch state {
        case .completed:
            return theme == .softGirl ? Color.white.opacity(0.9) : PactPalette.paperRule
        case .paused:
            return PactPalette.pauseAmber
        case .todayOpen:
            return sealColor
        case .missed:
            return theme == .softGirl ? Color.white.opacity(0.6) : PactPalette.paperRule
        case .upcoming:
            return theme == .softGirl ? Color.white.opacity(0.5) : PactPalette.paperRule
        }
    }

    private func cellForeground(_ state: PactDayCellState) -> Color {
        switch state {
        case .completed: return .white
        case .paused: return PactPalette.pauseAmber
        case .todayOpen: return sealColor
        case .missed: return PactPalette.inkMuted
        case .upcoming: return theme == .softGirl ? PactPalette.softInkMuted : PactPalette.inkMuted
        }
    }

    // MARK: - Pause Day Shield Summary

    private var pauseSummaryNote: some View {
        HStack(spacing: 10) {
            Image(systemName: "shield.lefthalf.filled")
                .foregroundStyle(PactPalette.pauseAmber)
            Text(String(format: String(localized: "journey.pauseUsedFormat"), snapshot.pausedDaysCount))
                .font(PactFonts.interRegular(13))
                .foregroundStyle(PactPalette.inkSecondary)
            Spacer()
        }
        .paperSheet(fill: PactPalette.pauseSoft, border: PactPalette.pauseAmber.opacity(0.35), cornerRadius: 14, padding: 12)
    }

    // MARK: - Private Photos Strip

    @ViewBuilder
    private var privatePhotosStrip: some View {
        if !photoItems.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(String(localized: "journey.privatePhotosHeading"))
                        .font(PactTypography.sectionHeading)
                        .foregroundStyle(theme == .softGirl ? PactPalette.softInkPrimary : PactPalette.inkPrimary)
                    Spacer()
                    Button {
                        PactHaptics.tick()
                        onOpenPhotoAlbum()
                    } label: {
                        Text(String(localized: "album.seeAll"))
                            .font(PactFonts.interSemiBold(13))
                            .foregroundStyle(PactPalette.waxTerracotta)
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(photoItems) { item in
                            Button {
                                PactHaptics.tick()
                                inspectedCell = item.cell
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    if !item.isMissingFile, let img = PactPhotoStore.loadImage(named: item.filename) {
                                        Image(uiImage: img)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 84, height: 84)
                                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                                            )
                                    } else {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(PactPalette.paperElevated)
                                                .frame(width: 84, height: 84)
                                            Image(systemName: "photo.badge.exclamationmark")
                                                .foregroundStyle(PactPalette.inkMuted)
                                        }
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .strokeBorder(PactPalette.paperRule, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                        )
                                    }
                                    Text(PactCalendarEngine.shortLabel(for: item.dateKey))
                                        .font(PactFonts.interRegular(11))
                                        .foregroundStyle(PactPalette.inkSecondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Day Detail Inspection Sheet (Enforces Day 8 Pro Gate & Today/Yesterday Editable Window)

struct DayDetailSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store

    @Bindable var pact: Pact
    let cell: PactDayCell
    let snapshot: PactSnapshot
    let onOpenPaywall: () -> Void

    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue

    private var waterUnit: WaterUnit {
        WaterUnit(rawValue: waterUnitRaw) ?? .oz
    }

    private var sealColor: Color {
        PactPalette.color(forHex: pact.sealColorHex)
    }

    private var log: PactDayLog? {
        pact.dayLog(for: cell.dateKey)
    }

    private var isWithinEditableWindow: Bool {
        snapshot.isWithinEditableWindow(dateKey: cell.dateKey)
    }

    private var isBlockedByDayEightPaywall: Bool {
        !pact.isSample && snapshot.requiresProToLog(dateKey: cell.dateKey, isPro: store.isPro)
    }

    private var canEdit: Bool {
        snapshot.canEditDate(dateKey: cell.dateKey, isPro: store.isPro, isSample: pact.isSample, isActive: pact.isActive)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerCard

                    if pact.isArchived {
                        archivedReadOnlyNotice
                    } else if isWithinEditableWindow && isBlockedByDayEightPaywall {
                        proGateBanner
                    } else if !isWithinEditableWindow {
                        readOnlyNotice
                    }

                    commitmentsBreakdown

                    if let note = log?.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(localized: "today.journalHeading"))
                                .font(PactFonts.interSemiBold(14))
                                .foregroundStyle(PactPalette.inkPrimary)
                            Text(note)
                                .font(PactFonts.interRegular(15))
                                .foregroundStyle(PactPalette.inkSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 14)
                    }

                    JournalMood(pactID: pact.id, date: cell.dateKey, readOnly: true)
                    if let fname = log?.photoFilename?.trimmingCharacters(in: .whitespacesAndNewlines), !fname.isEmpty {
                        if let img = PactPhotoStore.loadImage(named: fname) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .accessibilityIdentifier("dayDetailPhotoImage")
                        } else {
                            HStack(spacing: 10) {
                                Image(systemName: "photo.badge.exclamationmark")
                                    .foregroundStyle(PactPalette.pauseAmber)
                                Text(String(localized: "album.missingFileDetail"))
                                    .font(PactFonts.interRegular(13))
                                    .foregroundStyle(PactPalette.pauseInk)
                                Spacer()
                            }
                            .paperSheet(
                                fill: PactPalette.pauseSoft,
                                border: PactPalette.pauseAmber.opacity(0.35),
                                cornerRadius: 14,
                                padding: 12
                            )
                            .accessibilityIdentifier("dayDetailMissingPhoto")
                        }
                    }
                }
                .padding(20)
            }
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .navigationTitle(String(format: String(localized: "today.dayOfFormat"), cell.dayNumber, pact.targetDays))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.done")) {
                        dismiss()
                    }
                    .foregroundStyle(sealColor)
                    .accessibilityIdentifier("dayDetailCloseButton")
                }
            }
        }
    }

    private var liveState: PactDayCellState {
        if let log {
            if log.status == .paused { return .paused }
            if log.status == .completed { return .completed }
            if log.status == .open {
                return cell.dateKey == snapshot.todayDateKey ? .todayOpen : .missed
            }
        }
        return cell.state
    }

    private var headerCard: some View {
        HStack(spacing: 14) {
            if liveState == .completed {
                WaxSealView(size: 56, color: sealColor, label: "\(cell.dayNumber)", seed: cell.dayNumber)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(PactPalette.paperElevated)
                        .frame(width: 52, height: 52)
                    Text("\(cell.dayNumber)")
                        .font(PactFonts.frauncesBold(20))
                        .foregroundStyle(PactPalette.inkPrimary)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(PactCalendarEngine.weekdayFullDateLabel(for: cell.dateKey))
                    .font(PactFonts.interSemiBold(15))
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(stateBadgeText)
                    .font(PactFonts.interMedium(13))
                    .foregroundStyle(stateBadgeColor)
            }
            Spacer()
        }
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 14)
    }

    private var stateBadgeText: String {
        switch liveState {
        case .completed: return String(localized: "journey.legend.stamped")
        case .paused: return String(localized: "journey.legend.paused")
        case .todayOpen: return String(localized: "journey.legend.today")
        case .missed: return String(localized: "journey.legend.missed")
        case .upcoming: return String(localized: "journey.legend.upcoming")
        }
    }

    private var stateBadgeColor: Color {
        switch liveState {
        case .completed: return sealColor
        case .paused: return PactPalette.pauseAmber
        case .todayOpen: return sealColor
        case .missed, .upcoming: return PactPalette.inkSecondary
        }
    }

    private var proGateBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "today.dayEightTitle"))
                .font(PactFonts.interSemiBold(15))
                .foregroundStyle(PactPalette.inkPrimary)
            Text(String(localized: "today.dayEightBody"))
                .font(PactFonts.interRegular(13))
                .foregroundStyle(PactPalette.inkSecondary)
            Button {
                onOpenPaywall()
            } label: {
                Text(String(localized: "today.dayEightCTA"))
                    .font(PactFonts.interSemiBold(14))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 44)
                    .background(sealColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .paperSheet(fill: PactPalette.waxTerracottaSoft, border: sealColor.opacity(0.35), cornerRadius: 16, padding: 14)
    }

    private var archivedReadOnlyNotice: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.caption)
                .foregroundStyle(PactPalette.inkMuted)
            Text(String(localized: "archived.readOnlyNotice"))
                .font(PactFonts.interRegular(12))
                .foregroundStyle(PactPalette.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
        .accessibilityIdentifier("dayDetailArchivedNotice")
    }

    private var readOnlyNotice: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.caption)
                .foregroundStyle(PactPalette.inkMuted)
            Text(String(localized: "journey.historyReadOnlyNotice"))
                .font(PactFonts.interRegular(12))
                .foregroundStyle(PactPalette.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }

    private var commitmentsBreakdown: some View {
        VStack(spacing: 0) {
            ForEach(Array(pact.goalsByDate()(cell.dateKey).enumerated()), id: \.element.id) { idx, c in
                let val = log?.value(for: c.id) ?? 0
                let done = PactCalendarEngine.isCommitmentComplete(c, progress: val)

                Button {
                    guard canEdit else { return }
                    toggleCommitmentInSheet(c)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: done ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(done ? PactPalette.sageForest : PactPalette.inkMuted)

                        Text(PactTaskLibrary.displayTitle(for: c, in: pact.goalsByDate()(cell.dateKey)))
                            .font(PactFonts.interRegular(15))
                            .foregroundStyle(PactPalette.inkPrimary)

                        Spacer()

                        Text(detailValueLabel(c, progress: val))
                            .font(PactFonts.interRegular(13))
                            .monospacedDigit()
                            .foregroundStyle(PactPalette.inkSecondary)
                    }
                    .padding(14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!canEdit)

                if idx < pact.goalsByDate()(cell.dateKey).count - 1 {
                    Divider().overlay(PactPalette.paperElevated)
                }
            }
        }
        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(PactPalette.paperRule, lineWidth: 1)
        )
    }

    private func detailValueLabel(_ c: PactCommitment, progress: Double) -> String {
        switch c.kind {
        case .check, .photo:
            return progress + 0.001 >= c.targetValue ? String(localized: "common.done") : "—"
        case .avoid:
            return progress < 0.5 ? String(localized: "today.avoidKeptLabel") : String(localized: "today.avoidSlippedLabel")
        case .water:
            return "\(waterUnit.formatAmount(fromOz: progress)) / \(waterUnit.formatAmount(fromOz: c.targetValue))"
        case .pages:
            return "\(Int(progress.rounded()))/\(Int(c.targetValue.rounded())) \(String(localized: "unit.pagesShort"))"
        case .minutes:
            return "\(Int(progress.rounded()))/\(Int(c.targetValue.rounded())) \(String(localized: "unit.minutesShort"))"
        }
    }

    private func toggleCommitmentInSheet(_ c: PactCommitment) {
        guard pact.isActive, canEdit else { return }
        let targetLog: PactDayLog
        if let existing = pact.dayLog(for: cell.dateKey) {
            targetLog = existing
        } else {
            let fresh = PactDayLog(dateKey: cell.dateKey, status: .open, pact: pact)
            pact.dayLogs.append(fresh)
            modelContext.insert(fresh)
            targetLog = fresh
        }

        let current = targetLog.value(for: c.id)
        if c.kind == .avoid {
            targetLog.setValue(current < 0.5 ? 1 : 0, for: c.id)
        } else {
            let isDone = current + 0.001 >= c.targetValue
            targetLog.setValue(isDone ? 0 : c.targetValue, for: c.id)
        }
        PactCalendarEngine.syncStatus(for: targetLog, commitments: pact.goalsByDate()(cell.dateKey))
        try? modelContext.save()
        PactHaptics.tick()
    }
}

struct WeeklyCueView: View {
    let editing: Bool
    @AppStorage private var choice: Int

    init(pactID: UUID, day: Int, editing: Bool) {
        self.editing = editing
        // On a week's last day the review edits the next week.
        let week = max(0, day - (editing ? 0 : 1)) / 7
        _choice = AppStorage(wrappedValue: 0, "cue.\(pactID.uuidString).\(week)")
    }

    var body: some View {
        let labels = [String(localized: "journal.cueNone"), String(localized: "journal.book"),
                      String(localized: "journal.shoes"), String(localized: "journal.glass")]
        if editing {
            Picker(String(localized: "journal.cue"), selection: $choice) {
                ForEach(labels.indices, id: \.self) { i in Text(labels[i]).tag(i) }
            }
            .pickerStyle(.menu)
            .tint(PactPalette.sageForest)
        } else if labels.indices.contains(choice), choice > 0 {
            Label(labels[choice], systemImage: "bookmark")
                .font(.subheadline.weight(.medium)).foregroundStyle(PactPalette.sageForest)
        }
    }
}

private struct JournalBrowser: View {
    @Environment(\.dismiss) private var dismiss
    let pact: Pact
    let snapshot: PactSnapshot
    let onOpenPaywall: () -> Void
    let onOpenClosingPage: () -> Void
    @State private var query = ""
    @State private var photosOnly = false
    @State private var detail: PactDayCell?
    @State private var endOfWeek: Int?

    private var visibleDays: [PactDayCell] {
        snapshot.cells.filter { day in
            guard day.dateKey <= snapshot.todayDateKey, !photosOnly || day.hasPhoto else { return false }
            let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
            return term.isEmpty || day.dateKey.contains(term)
                || PactCalendarEngine.weekdayFullDateLabel(for: day.dateKey).localizedStandardContains(term)
                || pact.dayLog(for: day.dateKey)?.note.localizedStandardContains(term) == true
        }.reversed()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    if query.isEmpty && !photosOnly {
                        if pact.isArchived || snapshot.isEligibleToArchive {
                            Button {
                                PactHaptics.tick()
                                onOpenClosingPage()
                            } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    Image("JournalLetter").resizable().scaledToFit()
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .accessibilityHidden(true)
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(String(localized: "journal.closing")).font(PactTypography.sectionHeading)
                                                .foregroundStyle(PactPalette.inkPrimary)
                                            Text(String(format: String(localized: "journey.sealsCountPartFormat"), snapshot.completedDaysCount)
                                                 + " " + String(localized: "journey.collectedWord"))
                                                .font(PactFonts.interRegular(13))
                                                .foregroundStyle(PactPalette.inkSecondary)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .foregroundStyle(PactPalette.waxTerracotta)
                                    }
                                }
                                .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 14)
                            }
                            .buttonStyle(.plain)
                        }
                        let weeks = snapshot.cells.filter {
                            $0.dayNumber.isMultiple(of: 7) && ($0.dateKey < snapshot.todayDateKey ||
                                ($0.dateKey == snapshot.todayDateKey && $0.state == .completed))
                        }
                        if let last = weeks.last {
                            let end = endOfWeek ?? last.dayNumber
                            Picker(String(localized: "journal.week"), selection: Binding(
                                get: { end }, set: { endOfWeek = $0 })) {
                                ForEach(weeks) { day in
                                    Text(PactCalendarEngine.shortLabel(for: day.dateKey)).tag(day.dayNumber)
                                }
                            }.pickerStyle(.menu)
                            WeekInJournal(pact: pact, days: Array(snapshot.cells.prefix(end).suffix(7)))
                                .id(end)
                        }
                    }
                    Toggle(String(localized: "journey.privatePhotosHeading"), isOn: $photosOnly)
                        .tint(PactPalette.sageForest)
                    if visibleDays.isEmpty {
                        ContentUnavailableView.search(text: query)
                    }
                    ForEach(visibleDays) { day in
                        Button { detail = day } label: {
                            HStack(spacing: 12) {
                                if let filename = pact.dayLog(for: day.dateKey)?.photoFilename?.trimmingCharacters(in: .whitespacesAndNewlines),
                                   !filename.isEmpty {
                                    if let photo = PactPhotoStore.loadImage(named: filename) {
                                        Image(uiImage: photo).resizable().scaledToFill()
                                            .frame(width: 62, height: 62).clipped()
                                    } else {
                                        Image(systemName: "photo.badge.exclamationmark")
                                            .foregroundStyle(PactPalette.pauseAmber)
                                            .frame(width: 62, height: 62)
                                            .background(PactPalette.paperElevated, in: RoundedRectangle(cornerRadius: 8))
                                    }
                                } else {
                                    Image(systemName: day.state == .completed ? "seal.fill" : "circle.dashed")
                                        .foregroundStyle(PactPalette.waxTerracotta)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(PactCalendarEngine.weekdayFullDateLabel(for: day.dateKey)).font(.headline)
                                    if let note = pact.dayLog(for: day.dateKey)?.note, !note.isEmpty {
                                        Text(note).font(.subheadline).lineLimit(2)
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                            }.frame(minHeight: 48)
                        }.buttonStyle(.plain)
                        Divider()
                    }
                }.padding(20)
            }
            .background(PactPalette.paperCanvas)
            .navigationTitle(String(localized: "journal.browse"))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done")) { dismiss() }
                        .accessibilityIdentifier("journalDone")
                }
            }
            .sheet(item: $detail) { cell in
                DayDetailSheetView(pact: pact, cell: cell, snapshot: snapshot, onOpenPaywall: {
                    detail = nil
                    onOpenPaywall()
                })
            }
        }.tint(PactPalette.waxTerracotta)
    }
}

private struct WeekInJournal: View {
    let pact: Pact
    let days: [PactDayCell]
    @AppStorage private var reflection: String

    init(pact: Pact, days: [PactDayCell]) {
        self.pact = pact
        self.days = days
        _reflection = AppStorage(wrappedValue: "", "reflection.\(pact.id.uuidString).\(days.last?.dayNumber ?? 0)")
    }

    var body: some View {
        let goals = pact.goalsByDate()
        let pages = days.map { day in
            goals(day.dateKey).filter { $0.kind == .pages }.reduce(0) { sum, goal in
                sum + Int(pact.dayLog(for: day.dateKey)?.value(for: goal.id) ?? 0)
            }
        }
        let sealed = days.filter { $0.state == .completed }.count
        VStack(alignment: .leading, spacing: 14) {
            Text(String(format: String(localized: "journal.weekSeals"), sealed))
                .font(PactTypography.sectionHeading).monospacedDigit()
            HStack(spacing: 4) {
                ForEach(days) { day in
                    Group {
                        if day.state == .completed {
                            WaxSealView(size: 34, color: PactPalette.waxTerracotta,
                                        label: String(day.dayNumber), seed: day.dayNumber)
                        } else {
                            Circle().stroke(PactPalette.inkMuted, style: StrokeStyle(dash: [3, 3]))
                                .frame(width: 32, height: 32)
                        }
                    }.frame(maxWidth: .infinity)
                }
            }.accessibilityHidden(true)
            if pages.reduce(0, +) > 0 {
                DisclosureGroup(String(pages.reduce(0, +)) + " " + String(localized: "unit.pagesShort")) {
                    ForEach(days.indices, id: \.self) { i in
                        LabeledContent(PactCalendarEngine.shortLabel(for: days[i].dateKey),
                                       value: String(pages[i]))
                    }
                }
            }
            if pact.isActive {
                TextField(String(localized: "journal.reflect"), text: $reflection, axis: .vertical)
                    .lineLimit(2...6).textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("weekReflectionField")
            } else if !reflection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(reflection)
                    .font(PactFonts.interRegular(14))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 12, padding: 12)
                    .accessibilityIdentifier("weekReflectionReadOnly")
            }
            if let last = days.last, last.dayNumber < pact.targetDays {
                WeeklyCueView(pactID: pact.id, day: last.dayNumber, editing: pact.isActive)
            }
        }
    }
}
