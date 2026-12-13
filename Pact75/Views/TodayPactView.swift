import SwiftUI
import SwiftData
import PhotosUI
import StoreKit

/// Tab 1 — Keepsake daily journal,
/// all 5 Task Types (Check / Count / Timer / Photo / Avoid), journal entry point, Pause Shield & M2 Full-Screen Wax Seal Drop.
struct TodayPactView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.requestReview) private var requestReview
    @Environment(StoreManager.self) private var store

    @Bindable var pact: Pact
    let theme: PactVisualTheme
    @Binding var showingCelebration: Bool
    let onOpenPaywall: () -> Void
    let onOpenShareCard: () -> Void
    let onOpenClosingPage: () -> Void
    let onRequestNewPact: () -> Void
    let onNavigateToJourney: () -> Void

    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue
    @State private var selectedDateOffset: Int = 0 // 0 = Today, -1 = Yesterday
    @State private var logGoal: PactCommitment?
    @State private var pendingEntry: (id: UUID, key: String, delta: Double)?
    @AppStorage("journalCover") private var cover = 0
    @State private var noteDraft: String = ""
    @State private var showingNoteSheet: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var photoTargetCommitmentID: UUID? = nil
    @State private var celebrationQuote: String = ""

    private var waterUnit: WaterUnit {
        WaterUnit(rawValue: waterUnitRaw) ?? .oz
    }

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    private var sealColor: Color {
        PactPalette.waxTerracotta
    }

    private var selectedDateKey: String {
        if pact.isArchived || (snapshot.hasElapsed && selectedDateOffset == 0) {
            return snapshot.projectedEndDateKey
        }
        return selectedDateOffset == 0 ? snapshot.todayDateKey : snapshot.yesterdayDateKey
    }

    private var canShowYesterday: Bool {
        guard pact.isActive else { return false }
        return snapshot.yesterdayDateKey >= pact.startDateKey && snapshot.yesterdayDateKey <= snapshot.projectedEndDateKey
    }

    private var activeLog: PactDayLog? {
        pact.dayLog(for: selectedDateKey)
    }

    private var commitments: [PactCommitment] {
        pact.goalsByDate()(selectedDateKey)
    }

    private var completedTodayCount: Int {
        PactCalendarEngine.completedCount(for: commitments, log: activeLog)
    }

    private var isPausedDay: Bool {
        activeLog?.status == .paused
    }

    private var isStampedComplete: Bool {
        guard let log = activeLog, !isPausedDay else { return false }
        if log.status == .completed { return true }
        let hasNonAvoid = commitments.contains { $0.kind != .avoid }
        return hasNonAvoid && !commitments.isEmpty && completedTodayCount >= commitments.count
    }

    private var isLockedByFreeDayCap: Bool {
        guard pact.isActive && !pact.isSample else { return false }
        return snapshot.requiresProToLog(dateKey: selectedDateKey, isPro: store.isPro)
    }

    private var canMutateSelectedDate: Bool {
        guard pact.isActive && !isLockedByFreeDayCap && !isPausedDay else { return false }
        return snapshot.isWithinEditableWindow(dateKey: selectedDateKey)
    }

    private var displayDayNumber: Int {
        if let cell = snapshot.cells.first(where: { $0.dateKey == selectedDateKey }) {
            return cell.dayNumber
        }
        return selectedDateOffset == 0 ? snapshot.currentDayNumber : max(1, snapshot.currentDayNumber - 1)
    }

    private var legacyWhyText: String {
        pact.whyNote.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ZStack {
            PactCanvasBackground(theme: theme)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 15) {
                    editorialHeroHeader
                    Color.clear.frame(height: 122)
                        .overlay {
                            Image(keepsakeCovers[keepsakeCovers.indices.contains(cover) ? cover : 0])
                                .resizable().scaledToFill()
                        }
                        .clipped()
                        .padding(6)
                        .background(PactPalette.paperCard)
                        .overlay(Rectangle().stroke(PactPalette.paperRule))
                        .overlay(alignment: .top) {
                            Rectangle().fill(PactPalette.pauseAmber.opacity(0.28))
                                .frame(width: 74, height: 17).offset(y: -8).rotationEffect(.degrees(3))
                        }
                        .rotationEffect(.degrees(-1.5)).padding(.vertical, 6)
                        .accessibilityHidden(true)
                    WeeklyCueView(pactID: pact.id, day: displayDayNumber, editing: false)
                    if pact.isArchived {
                        archivedReadOnlyBanner
                        editorialCommitmentsList
                        yourWhyQuoteCard
                    } else if snapshot.isBeforeStartDate {
                        preStartCard
                    } else {
                        if snapshot.isEligibleToArchive {
                            closingReadyCard
                        }
                        dateSwitcher
                        if snapshot.hasElapsed && selectedDateOffset == 0 {
                            editorialCommitmentsList
                            yourWhyQuoteCard
                        } else if isLockedByFreeDayCap {
                            dayEightUpgradeCard
                        } else {
                            if isPausedDay {
                                pauseShieldBanner
                            } else if isStampedComplete {
                                waxSealBanner
                            }

                            editorialCommitmentsList
                            yourWhyQuoteCard
                            bottomQuickActionsRow
                            if !isPausedDay {
                                let end = PactCalendarEngine.addingDays(1, to: snapshot.projectedEndDateKey)
                                Text(String(format: String(localized: "journal.pauseEnd"), PactCalendarEngine.shortLabel(for: end)))
                                    .font(.footnote).foregroundStyle(PactPalette.inkSecondary)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 134)
            }
        }
        .fullScreenCover(isPresented: $showingCelebration) {
            WaxSealCelebrationOverlay(
                dayNumber: displayDayNumber,
                targetDays: pact.targetDays,
                completedDaysCount: snapshot.completedDaysCount,
                streakCount: max(snapshot.currentStreak, 1),
                dateLabel: PactCalendarEngine.weekdayFullDateLabel(for: selectedDateKey),
                sealColor: sealColor,
                theme: theme,
                quote: celebrationQuote.isEmpty ? Self.encouragingQuote(for: displayDayNumber) : celebrationQuote,
                onShare: {
                    showingCelebration = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        onOpenShareCard()
                    }
                },
                onSeeSealWall: {
                    onNavigateToJourney()
                },
                onDismiss: {
                    showingCelebration = false
                }
            )
        }
        .sheet(item: $logGoal, onDismiss: applyEntry) { goal in
            GoalEntrySheet(goal: goal, displayTitle: PactTaskLibrary.displayTitle(for: goal, in: commitments), progress: activeLog?.value(for: goal.id) ?? 0, waterUnit: waterUnit) { change in
                pendingEntry = (goal.id, selectedDateKey, change)
                logGoal = nil
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showingNoteSheet) {
            dailyReflectionSheet
                .presentationDetents([.large])
        }
        .onAppear {
            syncNoteFromLog()
            if celebrationQuote.isEmpty {
                celebrationQuote = Self.encouragingQuote(for: displayDayNumber)
            }
        }
        .onChange(of: selectedDateKey) { _, _ in
            syncNoteFromLog()
        }
        .onChange(of: pact.id) { _, _ in
            selectedDateOffset = 0
            syncNoteFromLog()
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem, canMutateSelectedDate else {
                photoTargetCommitmentID = nil
                selectedPhotoItem = nil
                return
            }
            let targetID = photoTargetCommitmentID
            let targetDateKey = selectedDateKey
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let filename = PactPhotoStore.saveImageData(data, for: targetDateKey) {
                    guard pact.isActive, !isLockedByFreeDayCap else {
                        PactPhotoStore.deleteImage(named: filename)
                        return
                    }
                    let wasComplete = isStampedComplete
                    let log = ensureLog(for: targetDateKey)
                    if let old = log.photoFilename {
                        PactPhotoStore.deleteImage(named: old)
                    }
                    log.photoFilename = filename
                    if let targetID {
                        log.setValue(1, for: targetID)
                        PactCalendarEngine.syncStatus(for: log, commitments: commitments)
                    }
                    try? modelContext.save()
                    if targetID != nil && targetDateKey == selectedDateKey {
                        checkCompletionTransition(wasComplete: wasComplete)
                    }
                }
                photoTargetCommitmentID = nil
                selectedPhotoItem = nil
            }
        }
    }

    // MARK: - Direction A · Editorial Hero Header (Today.dc.html)

    private var editorialHeroHeader: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(pact.title) · \(PactCalendarEngine.weekdayShortDateLabel(for: selectedDateKey))")
                    .font(PactFonts.interRegular(13))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineLimit(1)

                heroDayCompositeText(primarySize: 38, secondarySize: 26, primaryColor: PactPalette.inkPrimary, secondaryColor: PactPalette.inkSecondary)

                Text(String(format: String(localized: "today.sealsInRowFormat"), snapshot.currentStreak))
                    .font(PactFonts.interSemiBold(14))
                    .foregroundStyle(sealColor)
                    .monospacedDigit()
            }

            Spacer(minLength: 8)

            ZStack {
                if !isStampedComplete {
                    Circle().stroke(PactPalette.waxTerracotta.opacity(0.65),
                                    style: StrokeStyle(lineWidth: 1.5, dash: [4, 5]))
                }
                if isStampedComplete {
                    WaxSealView(size: 46, color: sealColor, label: "\(displayDayNumber)", seed: displayDayNumber)
                } else if isPausedDay {
                    Image(systemName: "pause.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(PactPalette.pauseAmber)
                } else {
                    Text("\(completedTodayCount)/\(commitments.count)")
                        .font(PactFonts.interSemiBold(14))
                        .monospacedDigit()
                        .foregroundStyle(PactPalette.inkPrimary)
                }
            }
            .frame(width: 64, height: 64)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(isStampedComplete ? "earnedSeal" : "pendingSeal")
        }
    }

    private func heroDayCompositeText(primarySize: CGFloat, secondarySize: CGFloat, primaryColor: Color, secondaryColor: Color) -> some View {
        let dayWord = String(format: String(localized: "today.dayNumberOnlyFormat"), displayDayNumber)
        let ofTotal = String(format: String(localized: "today.ofTotalFormat"), pact.targetDays)
        return (Text(dayWord)
            .font(PactFonts.frauncesBold(primarySize))
            .foregroundStyle(primaryColor)
         + Text(" ")
         + Text(ofTotal)
            .font(PactFonts.frauncesItalic(secondarySize))
            .foregroundStyle(secondaryColor))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.72)
        .contentTransition(.numericText())
        .accessibilityIdentifier("todayHeroDayTitle")
    }

    // MARK: - Clean Today / Yesterday Switcher (Today.dc.html)

    private var dateSwitcher: some View {
        HStack(spacing: 8) {
            datePill(
                title: String(localized: "today.pill.today"),
                isSelected: selectedDateOffset == 0,
                id: "todayDatePill"
            ) {
                PactHaptics.tick()
                selectedDateOffset = 0
            }

            if canShowYesterday {
                datePill(
                    title: String(localized: "today.pill.yesterday"),
                    isSelected: selectedDateOffset == -1,
                    id: "yesterdayDatePill"
                ) {
                    PactHaptics.tick()
                    selectedDateOffset = -1
                }
            }

            Spacer()

            Button {
                PactHaptics.tick()
                onOpenShareCard()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(theme == .softGirl ? PactPalette.softRoseText : PactPalette.inkSecondary)
                    .frame(width: 40, height: 40)
                    .background(
                        theme == .softGirl ? Color.white.opacity(0.75) : PactPalette.paperCard,
                        in: Circle()
                    )
                    .overlay(
                        Circle().strokeBorder(theme == .softGirl ? Color.white : PactPalette.paperRule, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "journey.shareCard"))
        }
    }

    private func datePill(title: String, isSelected: Bool, id: String, action: @escaping () -> Void) -> some View {
        let activeBG = theme == .softGirl ? PactPalette.softBerry : PactPalette.inkPrimary
        let idleBG = theme == .softGirl ? Color.white.opacity(0.75) : PactPalette.paperCard
        let idleInk = theme == .softGirl ? PactPalette.softInkPrimary : PactPalette.inkPrimary
        return Button(action: action) {
            Text(title)
                .font(isSelected ? PactFonts.interSemiBold(14) : PactFonts.interMedium(14))
                .foregroundStyle(isSelected ? .white : idleInk)
                .padding(.horizontal, 16)
                .frame(minHeight: 42)
                .background(isSelected ? activeBG : idleBG, in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(isSelected ? Color.clear : PactPalette.paperRule, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: - Banners (Wax Seal Complete, Pause Shield, Pre-Start, Day 8 Gate)

    private var waxSealBanner: some View {
        HStack(spacing: 14) {
            WaxSealView(
                size: 48,
                color: sealColor,
                label: theme == .softGirl ? nil : "\(displayDayNumber)",
                systemImage: theme == .softGirl ? "heart.fill" : nil,
                isSoftGirl: theme == .softGirl,
                seed: displayDayNumber
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(String(format: String(localized: "today.waxSealTitleFormat"), displayDayNumber))
                    .font(PactFonts.interSemiBold(15))
                    .foregroundStyle(theme == .softGirl ? PactPalette.softInkPrimary : PactPalette.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(String(localized: "today.waxSealSubtitle"))
                    .font(PactFonts.interRegular(13))
                    .foregroundStyle(theme == .softGirl ? PactPalette.softInkSecondary : PactPalette.inkSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 6)

            Button {
                PactHaptics.tap()
                showingCelebration = true
            } label: {
                Text(String(localized: "common.share"))
                    .font(PactFonts.interSemiBold(13))
                    .lineLimit(1)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .background(sealColor, in: Capsule())
            }
            .buttonStyle(.plain)
            .fixedSize(horizontal: true, vertical: false)
            .layoutPriority(1)
        }
        .paperSheet(
            fill: theme == .softGirl ? Color.white.opacity(0.85) : PactPalette.waxTerracottaSoft,
            border: sealColor.opacity(0.32),
            cornerRadius: 18,
            padding: 14
        )
        .accessibilityIdentifier("waxSealBanner")
    }

    private var pauseShieldBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.title2)
                .foregroundStyle(PactPalette.pauseAmber)

            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "today.pauseBannerTitle"))
                    .font(PactFonts.interSemiBold(15))
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(localized: "today.pauseBannerSubtitle") + " · " + PactCalendarEngine.shortLabel(for: snapshot.projectedEndDateKey))
                    .font(PactFonts.interRegular(13))
                    .foregroundStyle(PactPalette.inkSecondary)
            }
            Spacer()
        }
        .paperSheet(fill: PactPalette.pauseSoft, border: PactPalette.pauseAmber.opacity(0.4), cornerRadius: 16, padding: 14)
    }

    private var archivedReadOnlyBanner: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "books.vertical.fill")
                    .font(.title3)
                    .foregroundStyle(PactPalette.sageForest)
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "archived.bannerTitle"))
                        .font(PactFonts.interSemiBold(15))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .accessibilityIdentifier("todayArchivedBanner")
                    Text(String(localized: "archived.readOnlyNotice"))
                        .font(PactFonts.interRegular(13))
                        .foregroundStyle(PactPalette.inkSecondary)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Button {
                    PactHaptics.tick()
                    onOpenClosingPage()
                } label: {
                    Text(String(localized: "closing.openLastPage"))
                        .font(PactFonts.interSemiBold(13))
                        .foregroundStyle(PactPalette.waxTerracotta)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background(PactPalette.paperCard, in: Capsule())
                        .overlay(Capsule().strokeBorder(PactPalette.paperRule, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("todayOpenClosingPageButton")

                Button {
                    PactHaptics.tap()
                    onRequestNewPact()
                } label: {
                    Text(String(localized: "closing.startNewPact"))
                        .font(PactFonts.interSemiBold(13))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background(PactPalette.waxTerracotta, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("todayStartNewPactButton")
            }
        }
        .paperSheet(fill: PactPalette.sageSoft, border: PactPalette.sageForest.opacity(0.35), cornerRadius: 18, padding: 14)
    }

    private var closingReadyCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "book.closed.fill")
                .font(.title3)
                .foregroundStyle(PactPalette.waxTerracotta)
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "journal.closing"))
                    .font(PactFonts.interSemiBold(15))
                    .foregroundStyle(PactPalette.inkPrimary)
                    .accessibilityIdentifier("todayClosingReadyBanner")
                Text(String(localized: "closing.readyBannerSubtitle"))
                    .font(PactFonts.interRegular(13))
                    .foregroundStyle(PactPalette.inkSecondary)
            }
            Spacer(minLength: 6)
            Button {
                PactHaptics.tap()
                onOpenClosingPage()
            } label: {
                Text(String(localized: "closing.openLastPage"))
                    .font(PactFonts.interSemiBold(13))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(PactPalette.waxTerracotta, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("todayOpenClosingPageButton")
        }
        .paperSheet(fill: PactPalette.waxTerracottaSoft, border: PactPalette.waxTerracotta.opacity(0.32), cornerRadius: 18, padding: 14)
    }

    private var preStartCard: some View {
        let startLabel = PactCalendarEngine.shortLabel(for: pact.startDateKey)
        let daysUntil = max(1, PactCalendarEngine.calendarDaysBetween(snapshot.todayDateKey, pact.startDateKey))
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                WaxSealView(
                    size: 52,
                    color: sealColor,
                    label: pact.resolvedEmblem == .initial ? pact.initialLetter : nil,
                    italicLabel: true,
                    systemImage: pact.resolvedEmblem.systemImage,
                    isSoftGirl: theme == .softGirl,
                    seed: 1
                )
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(format: String(localized: "today.preStartTitleFormat"), startLabel))
                        .font(PactTypography.sectionHeading)
                        .foregroundStyle(PactPalette.inkPrimary)
                    Text(String(format: String(localized: "today.preStartSubtitleFormat"), daysUntil))
                        .font(PactFonts.interRegular(14))
                        .foregroundStyle(PactPalette.inkSecondary)
                }
            }

            Text(String(localized: "today.preStartBody"))
                .font(PactFonts.interRegular(13))
                .foregroundStyle(PactPalette.inkSecondary)

            Button {
                guard pact.isActive else { return }
                PactHaptics.tap()
                pact.startDateKey = snapshot.todayDateKey
                if !pact.letterToDay75.isEmpty {
                    pact.letterOpenDateKey = PactCalendarEngine.addingDays(pact.targetDays - 1, to: snapshot.todayDateKey)
                }
                try? modelContext.save()
            } label: {
                Text(String(localized: "today.preStartBeginTodayCTA"))
                    .font(PactFonts.interSemiBold(15))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
                    .background(sealColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .accessibilityIdentifier("startPactTodayButton")
        }
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 20, padding: 18)
    }

    private var dayEightUpgradeCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                WaxSealView(size: 44, color: sealColor, label: "7", isSoftGirl: theme == .softGirl, seed: 7)
                Text(String(localized: "today.dayEightTitle"))
                    .font(PactTypography.sectionHeading)
                    .foregroundStyle(PactPalette.inkPrimary)
            }

            Text(String(localized: "today.dayEightBody"))
                .font(PactFonts.interRegular(14))
                .foregroundStyle(PactPalette.inkSecondary)

            Button {
                onOpenPaywall()
            } label: {
                Text(String(localized: "today.dayEightCTA"))
                    .font(PactFonts.interSemiBold(16))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 52)
                    .background(sealColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .accessibilityIdentifier("dayEightUnlockButton")
        }
        .paperSheet(fill: PactPalette.paperCard, border: sealColor.opacity(0.45), cornerRadius: 20, padding: 18)
    }

    // MARK: - Direction A · Unified Editorial Task Card (Today.dc.html + T3Types.dc.html)

    private var editorialCommitmentsList: some View {
        VStack(spacing: 0) {
            ForEach(Array(commitments.enumerated()), id: \.element.id) { index, commitment in
                editorialCommitmentRow(commitment, index: index, isLast: index == commitments.count - 1)
                if index < commitments.count - 1 {
                    Divider().overlay(PactPalette.paperElevated)
                }
            }
        }
        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(PactPalette.paperRule, lineWidth: 1)
        )
        .disabled(isPausedDay || !canMutateSelectedDate)
        .opacity(isPausedDay ? 0.55 : 1.0)
    }

    @ViewBuilder
    private func editorialCommitmentRow(_ commitment: PactCommitment, index: Int, isLast: Bool) -> some View {
        let progress = activeLog?.value(for: commitment.id) ?? 0
        let isComplete = PactCalendarEngine.isCommitmentComplete(commitment, progress: progress)

        switch commitment.kind {
        case .check:
            Button {
                toggleCheck(commitment)
            } label: {
                HStack(spacing: 14) {
                    editorialCheckCircle(isComplete: isComplete)
                    Text(commitment.title)
                        .font(PactFonts.interRegular(16))
                        .foregroundStyle(isComplete ? PactPalette.inkSecondary : PactPalette.inkPrimary)
                    Spacer()
                }
                .padding(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("checkToggle_\(index)")

        case .water, .pages, .minutes:
            let water = commitment.kind == .water
            let pages = commitment.kind == .pages
            let unit = pages ? String(localized: "unit.pagesShort") : String(localized: "unit.minutesShort")
            let target = water ? waterUnit.formatAmount(fromOz: commitment.targetValue) : "\(Int(commitment.targetValue)) \(unit)"
            let amount = water ? waterUnit.formatAmount(fromOz: progress) : String(Int(progress))
            HStack(spacing: 8) {
                Button {
                    guard canMutateSelectedDate else { return }
                    logGoal = commitment
                } label: {
                    HStack(spacing: 12) {
                        Image(water ? "JournalWater" : pages ? "JournalRead" : "JournalWalk")
                            .resizable().scaledToFit().frame(width: 42, height: 42).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(PactTaskLibrary.displayTitle(for: commitment, in: commitments)).font(.body.weight(.semibold))
                            Text("\(amount) / \(target)").font(.footnote).monospacedDigit()
                                .foregroundStyle(PactPalette.inkSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("goalDetails_\(index)")
                if water && !isComplete {
                    Button {
                        adjustWater(commitment, deltaOz: waterUnit.ozValue(fromDisplay: waterUnit.quickStep))
                    } label: {
                        Text(waterUnit == .oz ? "+ 8 oz" : "+ 250 mL")
                            .font(.footnote.bold()).frame(minWidth: 64, minHeight: 44)
                    }
                    .accessibilityIdentifier("waterAddButton")
                } else {
                    Button {
                        let delta = isComplete ? -progress : commitment.targetValue - progress
                        if water { adjustWater(commitment, deltaOz: delta) }
                        else { adjustNumeric(commitment, delta: delta) }
                    } label: {
                        editorialCheckCircle(isComplete: isComplete).frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(Text(PactTaskLibrary.displayTitle(for: commitment, in: commitments)))
                    .accessibilityAddTraits(isComplete ? .isSelected : [])
                    .accessibilityIdentifier("goalCheck_\(index)")
                }
            }
            .padding(.horizontal, 13).padding(.vertical, 10)

        case .photo:
            HStack(spacing: 14) {
                editorialCheckCircle(isComplete: isComplete)
                VStack(alignment: .leading, spacing: 2) {
                    Text(commitment.title)
                        .font(PactFonts.interRegular(16))
                        .foregroundStyle(isComplete ? PactPalette.inkSecondary : PactPalette.inkPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(String(localized: "today.photoTaskSubtitle"))
                        .font(PactFonts.interRegular(12))
                        .foregroundStyle(PactPalette.inkMuted)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)

                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    if isComplete, let fname = activeLog?.photoFilename, let img = PactPhotoStore.loadImage(named: fname) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(PactPalette.sageForest, lineWidth: 2)
                            )
                    } else {
                        Text(String(localized: "today.photoSnapCTA"))
                            .font(PactFonts.interSemiBold(14))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(PactPalette.inkPrimary)
                            .padding(.horizontal, 12)
                            .frame(minWidth: 68, minHeight: 44)
                            .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                            )
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
                .simultaneousGesture(TapGesture().onEnded {
                    photoTargetCommitmentID = commitment.id
                })
                .accessibilityIdentifier("photoTask_\(index)")
            }
            .padding(16)

        case .avoid:
            let slipped = !isComplete
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(commitment.title)
                            .font(PactFonts.interRegular(16))
                            .foregroundStyle(PactPalette.inkPrimary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(String(localized: "today.avoidSubtitle"))
                            .font(PactFonts.interRegular(12))
                            .foregroundStyle(PactPalette.inkMuted)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 6)
                    Text(slipped ? String(localized: "today.avoidSlippedLabel") : String(localized: "today.avoidKeptLabel"))
                        .font(PactFonts.interSemiBold(13))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(slipped ? PactPalette.pauseAmber : PactPalette.sageForest)
                        .fixedSize(horizontal: true, vertical: false)
                        .layoutPriority(1)
                }

                Button {
                    toggleAvoid(commitment)
                } label: {
                    Text(slipped ? String(localized: "common.undo") : String(localized: "today.avoidSlipButton"))
                        .font(PactFonts.interMedium(13))
                        .foregroundStyle(PactPalette.inkSecondary)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(PactPalette.paperCard, in: Capsule())
                        .overlay(Capsule().strokeBorder(PactPalette.paperRule, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("avoidToggle_\(index)")
            }
            .padding(16)
            .background(
                slipped ? PactPalette.pauseSoft : Color.clear,
                in: UnevenRoundedRectangle(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: isLast ? 20 : 0,
                    bottomTrailingRadius: isLast ? 20 : 0,
                    topTrailingRadius: 0
                )
            )
        }
    }

    private func editorialCheckCircle(isComplete: Bool) -> some View {
        ZStack {
            if isComplete {
                Circle().fill(PactPalette.sageForest)
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
            } else {
                Circle().strokeBorder(PactPalette.paperRule, lineWidth: 2)
            }
        }
        .frame(width: 28, height: 28)
        .scaleEffect(isComplete ? 1.0 : 0.96)
        .animation(.easeOut(duration: 0.18), value: isComplete)
    }

    // MARK: - Compact Journal Entry Point

    private var yourWhyQuoteCard: some View {
        Button {
            PactHaptics.tick()
            showingNoteSheet = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "book.closed")
                    .foregroundStyle(PactPalette.waxTerracotta)
                    .accessibilityHidden(true)
                Text(String(localized: "today.journalHeading"))
                    .font(PactFonts.interMedium(14))
                    .foregroundStyle(PactPalette.inkPrimary)
                Spacer(minLength: 8)
                if !noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Image(systemName: "note.text")
                        .font(.caption)
                        .foregroundStyle(PactPalette.waxDeep.opacity(0.8))
                }
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .padding(.horizontal, 16)
            .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("yourWhyQuoteCard")
    }

    // MARK: - Side-by-Side Bottom Action Buttons (Today.dc.html: Add a photo | Pause today)

    private var bottomQuickActionsRow: some View {
        HStack(spacing: 10) {
            if pact.photoSlotEnabled {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    HStack(spacing: 8) {
                        if let fname = activeLog?.photoFilename, let img = PactPhotoStore.loadImage(named: fname) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 24, height: 24)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }
                        Text(activeLog?.photoFilename == nil
                             ? String(localized: "today.addPhoto")
                             : String(localized: "today.changePhoto"))
                            .font(PactFonts.interMedium(14))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(theme == .softGirl ? PactPalette.softInkPrimary : PactPalette.inkPrimary)
                    }
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
                    .background(theme == .softGirl ? Color.white.opacity(0.82) : PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                    )
                }
                .simultaneousGesture(TapGesture().onEnded {
                    photoTargetCommitmentID = nil
                })
                .accessibilityIdentifier("todayAddPhotoButton")
            }

            Button {
                togglePauseDay()
            } label: {
                Text(isPausedDay
                     ? String(localized: "today.resumeTodayShort")
                     : String(localized: "today.pauseTodayShort"))
                    .font(PactFonts.interMedium(14))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(isPausedDay ? PactPalette.sageForest : PactPalette.pauseAmber)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
                    .background(
                        isPausedDay ? PactPalette.sageSoft : (theme == .softGirl ? Color.white.opacity(0.82) : PactPalette.paperCard),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(isPausedDay ? PactPalette.sageForest.opacity(0.35) : PactPalette.paperRule, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("pauseDayButton")
        }
    }

    // MARK: - Lightweight Daily Reflection Sheet (keeps Today ≤ 10s clean)

    private var dailyReflectionSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(String(localized: "today.journalHeading"))
                    .font(PactFonts.frauncesBold(24))
                    .foregroundStyle(PactPalette.inkPrimary)

                JournalMood(pactID: pact.id, date: selectedDateKey, readOnly: pact.isArchived)
                if pact.isArchived {
                    Text(noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                         ? String(localized: "archived.readOnlyNotice")
                         : noteDraft)
                        .font(PactFonts.frauncesMedium(16))
                        .foregroundStyle(noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? PactPalette.inkSecondary : PactPalette.inkPrimary)
                        .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
                        .padding(14)
                        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                        )
                        .accessibilityIdentifier("todayReflectionReadOnly")
                } else {
                    TextEditor(text: $noteDraft)
                        .font(PactFonts.frauncesMedium(16))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 150)
                        .padding(14)
                        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                        )
                        .onChange(of: noteDraft) { _, newValue in
                            saveNote(newValue)
                        }
                }

                if !legacyWhyText.isEmpty {
                    DisclosureGroup {
                        ScrollView {
                            Text(legacyWhyText)
                                .font(PactFonts.interRegular(14))
                                .foregroundStyle(PactPalette.inkSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 8)
                        }
                        .frame(maxHeight: 120)
                    } label: {
                        Text(String(localized: "today.yourWhyHeading"))
                            .font(PactFonts.interMedium(14))
                            .foregroundStyle(PactPalette.inkSecondary)
                    }
                    .tint(PactPalette.inkSecondary)
                }

                if let fname = activeLog?.photoFilename, let img = PactPhotoStore.loadImage(named: fname) {
                    HStack(spacing: 12) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        Text(String(localized: "today.privatePhotoSaved"))
                            .font(PactFonts.interRegular(13))
                            .foregroundStyle(PactPalette.inkSecondary)
                        Spacer()
                    }
                }

                Spacer()
            }
            .padding(20)
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.done")) {
                        showingNoteSheet = false
                    }
                    .foregroundStyle(sealColor)
                }
            }
        }
    }

    // MARK: - State Mutations & M2 Wax Seal Trigger

    private func ensureLog(for dateKey: String) -> PactDayLog {
        if let existing = pact.dayLog(for: dateKey) {
            return existing
        }
        let fresh = PactDayLog(dateKey: dateKey, status: .open, pact: pact)
        pact.dayLogs.append(fresh)
        modelContext.insert(fresh)
        return fresh
    }

    private func toggleCheck(_ commitment: PactCommitment) {
        guard canMutateSelectedDate else { return }
        let wasComplete = isStampedComplete
        let log = ensureLog(for: selectedDateKey)
        let current = log.value(for: commitment.id)
        let next: Double = current + 0.001 >= commitment.targetValue ? 0 : commitment.targetValue
        log.setValue(next, for: commitment.id)
        PactCalendarEngine.syncStatus(for: log, commitments: commitments)
        try? modelContext.save()
        PactHaptics.tick()
        checkCompletionTransition(wasComplete: wasComplete)
    }

    private func toggleAvoid(_ commitment: PactCommitment) {
        guard canMutateSelectedDate else { return }
        let wasComplete = isStampedComplete
        let log = ensureLog(for: selectedDateKey)
        let current = log.value(for: commitment.id)
        // 0 = kept (default), 1 = slipped
        let next: Double = current < 0.5 ? 1 : 0
        log.setValue(next, for: commitment.id)
        PactCalendarEngine.syncStatus(for: log, commitments: commitments)
        try? modelContext.save()
        PactHaptics.tick()
        checkCompletionTransition(wasComplete: wasComplete)
    }

    // Present the celebration only once the entry sheet has left the presentation stack.
    private func applyEntry() {
        defer { pendingEntry = nil }
        guard canMutateSelectedDate, let entry = pendingEntry, entry.key == selectedDateKey,
              let goal = commitments.first(where: { $0.id == entry.id }) else { return }
        if goal.kind == .water { adjustWater(goal, deltaOz: entry.delta) }
        else { adjustNumeric(goal, delta: entry.delta) }
    }

    private func adjustWater(_ commitment: PactCommitment, deltaOz: Double) {
        guard canMutateSelectedDate else { return }
        let wasComplete = isStampedComplete
        let log = ensureLog(for: selectedDateKey)
        let current = log.value(for: commitment.id)
        let next = max(0, min(commitment.targetValue * 2, current + deltaOz))
        log.setValue(next, for: commitment.id)
        PactCalendarEngine.syncStatus(for: log, commitments: commitments)
        try? modelContext.save()
        PactHaptics.tick()
        checkCompletionTransition(wasComplete: wasComplete)
    }

    private func adjustNumeric(_ commitment: PactCommitment, delta: Double) {
        guard canMutateSelectedDate else { return }
        let wasComplete = isStampedComplete
        let log = ensureLog(for: selectedDateKey)
        let current = log.value(for: commitment.id)
        let next = max(0, min(commitment.targetValue * 3, current + delta))
        log.setValue(next, for: commitment.id)
        PactCalendarEngine.syncStatus(for: log, commitments: commitments)
        try? modelContext.save()
        PactHaptics.tick()
        checkCompletionTransition(wasComplete: wasComplete)
    }

    private func togglePauseDay() {
        guard pact.isActive, !isLockedByFreeDayCap, snapshot.isWithinEditableWindow(dateKey: selectedDateKey) else { return }
        let log = ensureLog(for: selectedDateKey)
        if log.status == .paused {
            log.status = .open
            PactCalendarEngine.syncStatus(for: log, commitments: commitments)
            PactHaptics.tick()
        } else {
            log.status = .paused
            PactHaptics.pauseShield()
            if !pact.isSample {
                PactTelemetry.track("pause_day_used", properties: [
                    "day_number": displayDayNumber,
                    "is_yesterday": selectedDateOffset == -1
                ])
            }
        }
        try? modelContext.save()
    }

    private func checkCompletionTransition(wasComplete: Bool) {
        let isNowComplete = isStampedComplete
        guard !wasComplete && isNowComplete else { return }

        celebrationQuote = Self.encouragingQuote(for: displayDayNumber)
        withAnimation(.easeOut(duration: 0.22)) {
            showingCelebration = true
        }

        let snap = PactCalendarEngine.buildSnapshot(pact: pact)
        if !pact.isSample {
            PactTelemetry.track("day_stamped", properties: [
                "day_number": displayDayNumber,
                "completed_days": snap.completedDaysCount,
                "current_streak": snap.currentStreak,
                "is_yesterday_backfill": selectedDateOffset == -1
            ])
        }
        if snap.completedDaysCount == 7 {
            if !pact.isSample {
                PactTelemetry.trackNorthStarDay7IfFirstTime(pactID: pact.id, targetDays: pact.targetDays)
            }
            if ReviewPrompter.consumeIfEligible(itemCount: snap.completedDaysCount) {
                requestReview()
            }
        }
    }

    private func syncNoteFromLog() {
        noteDraft = activeLog?.note ?? ""
    }

    private func saveNote(_ text: String) {
        guard pact.isActive, !isLockedByFreeDayCap, snapshot.isWithinEditableWindow(dateKey: selectedDateKey) else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard activeLog != nil || !trimmed.isEmpty else { return }
        let log = ensureLog(for: selectedDateKey)
        if log.note != text {
            log.note = text
            try? modelContext.save()
        }
    }

    /// Deterministic rotating encouraging quotes for the Day Sealed celebration moment.
    static func encouragingQuote(for dayNumber: Int) -> String {
        let quotes: [String] = [
            String(format: String(localized: "seal.celebration.quote1"), dayNumber),
            String(localized: "seal.celebration.quote2"),
            String(localized: "seal.celebration.quote3"),
            String(format: String(localized: "seal.celebration.quote4"), dayNumber),
            String(localized: "seal.celebration.quote5"),
            String(format: String(localized: "seal.celebration.quote6"), dayNumber),
            String(localized: "seal.celebration.quote7"),
            String(format: String(localized: "seal.celebration.quote8"), dayNumber)
        ]
        let idx = abs(dayNumber - 1) % quotes.count
        return quotes[idx]
    }
}

private struct GoalEntrySheet: View {
    let goal: PactCommitment
    let displayTitle: String
    let progress: Double
    let waterUnit: WaterUnit
    let save: (Double) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var serving = 8
    @State private var total = 0
    @State private var deadline: Date?
    @State private var remaining = 0
    @State private var showingManualMinutes = false

    private var timerDuration: Int {
        max(0, Int(ceil((goal.targetValue - progress) * 60)))
    }

    private func secondsRemaining(at date: Date) -> Int {
        deadline.map { max(0, Int(ceil($0.timeIntervalSince(date)))) } ?? remaining
    }

    private func openManualMinutes() {
        let seconds = secondsRemaining(at: .now)
        remaining = seconds
        deadline = nil
        // Pause the timer and draft today's total, including only full elapsed minutes.
        total = Int(progress) + max(0, timerDuration - seconds) / 60
        showingManualMinutes = true
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Image(goal.kind == .water ? "JournalWater" : goal.kind == .pages ? "JournalRead" : "JournalWalk")
                        .resizable().scaledToFit().frame(height: 80).accessibilityHidden(true)
                    if goal.kind == .water {
                        Text(waterUnit.formatAmount(fromOz: progress) + " / " + waterUnit.formatAmount(fromOz: goal.targetValue))
                            .font(.title2.monospacedDigit())
                        Picker(displayTitle, selection: $serving) {
                            ForEach([8, 12, 16], id: \.self) { oz in
                                Text(waterUnit.formatAmount(fromOz: Double(oz))).tag(oz)
                            }
                        }.pickerStyle(.segmented)
                        Button("+ " + waterUnit.formatAmount(fromOz: Double(serving))) { save(Double(serving)) }
                            .buttonStyle(.borderedProminent).controlSize(.large)
                        if progress > 0 {
                            Button("− " + waterUnit.formatAmount(fromOz: min(progress, Double(serving)))) {
                                save(-Double(serving))
                            }.frame(minHeight: 44)
                        }
                    } else if goal.kind == .pages {
                        Stepper(value: $total, in: 0...max(1, Int(goal.targetValue * 3))) {
                            Text("\(total) / \(Int(goal.targetValue)) " + String(localized: "unit.pagesShort"))
                                .font(.title3.monospacedDigit())
                        }
                        Button(String(localized: "common.done")) { save(Double(total) - progress) }
                            .buttonStyle(.borderedProminent).controlSize(.large)
                    } else if showingManualMinutes {
                        Stepper(value: $total, in: 0...max(1, Int(goal.targetValue * 3), Int(progress))) {
                            Text("\(total) / \(Int(goal.targetValue)) " + String(localized: "unit.minutesShort"))
                                .font(.title3.monospacedDigit())
                        }
                        .accessibilityIdentifier("walkManualStepper")
                        Button(String(localized: "common.save", defaultValue: "Save")) {
                            save(Double(total) - progress)
                        }
                        .buttonStyle(.borderedProminent).controlSize(.large)
                        .accessibilityIdentifier("walkManualSave")
                        Button(String(localized: "journal.returnTimer")) {
                            // Discard the manual draft; the timer stays paused at its prior time.
                            showingManualMinutes = false
                        }
                        .frame(minHeight: 44)
                        .foregroundStyle(PactPalette.inkSecondary)
                    } else {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            let seconds = secondsRemaining(at: context.date)
                            Text(String(format: String(localized: "journal.clock"), seconds / 60, seconds % 60))
                                .font(.largeTitle.monospacedDigit())
                            Button(seconds == 0 ? String(localized: "common.done") :
                                    deadline == nil ? String(localized: "journal.start") : String(localized: "journal.pause")) {
                                let currentSeconds = secondsRemaining(at: .now)
                                if currentSeconds == 0 { save(max(0, goal.targetValue - progress)) }
                                else if deadline == nil { deadline = Date.now.addingTimeInterval(Double(remaining)) }
                                else { remaining = currentSeconds; deadline = nil }
                            }.buttonStyle(.borderedProminent).controlSize(.large)
                        }
                        Button(String(localized: "journal.manualMinutes")) { openManualMinutes() }
                            .frame(minHeight: 44)
                            .foregroundStyle(PactPalette.inkSecondary)
                            .accessibilityIdentifier("walkManualButton")
                    }
                }.padding(20)
            }
            .background(PactPalette.paperCanvas)
            .navigationTitle(displayTitle).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "common.close")) { dismiss() }
                }
            }
        }
        .tint(PactPalette.waxTerracotta)
        .onAppear {
            total = Int(progress)
            remaining = timerDuration
        }
    }
}

struct JournalMood: View {
    @AppStorage private var selection: Int
    var readOnly: Bool

    init(pactID: UUID, date: String, readOnly: Bool = false) {
        _selection = AppStorage(wrappedValue: 0, "mood.\(pactID.uuidString).\(date)")
        self.readOnly = readOnly
    }

    var body: some View {
        let moods = [String(localized: "journal.mood"), String(localized: "journal.heavy"),
                     String(localized: "journal.quiet"), String(localized: "journal.bright"),
                     String(localized: "journal.energy")]
        if readOnly {
            if selection > 0, moods.indices.contains(selection) {
                Label(moods[selection], systemImage: "heart").foregroundStyle(PactPalette.inkSecondary)
            }
        } else {
            Picker(String(localized: "journal.mood"), selection: $selection) {
                ForEach(moods.indices, id: \.self) { idx in Text(moods[idx]).tag(idx) }
            }.pickerStyle(.menu).tint(PactPalette.waxTerracotta)
        }
    }
}
