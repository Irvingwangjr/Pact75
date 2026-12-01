import SwiftUI
import SwiftData
import PhotosUI
import StoreKit

/// Tab 1 — Daily Soft Journal Checklist supporting Dual Visual Themes (A · Editorial & B · Soft Girl),
/// all 5 Task Types (Check / Count / Timer / Photo / Avoid), Your Why Quote Card, Pause Shield & M2 Full-Screen Wax Seal Drop.
struct TodayPactView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.requestReview) private var requestReview
    @Environment(StoreManager.self) private var store

    @Bindable var pact: Pact
    let theme: PactVisualTheme
    @Binding var showingCelebration: Bool
    let onOpenPaywall: () -> Void
    let onOpenShareCard: () -> Void
    let onNavigateToJourney: () -> Void

    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue
    @State private var selectedDateOffset: Int = 0 // 0 = Today, -1 = Yesterday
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
        theme == .softGirl ? PactPalette.softBerry : PactPalette.color(forHex: pact.sealColorHex)
    }

    private var selectedDateKey: String {
        selectedDateOffset == 0 ? snapshot.todayDateKey : snapshot.yesterdayDateKey
    }

    private var canShowYesterday: Bool {
        snapshot.yesterdayDateKey >= pact.startDateKey
    }

    private var activeLog: PactDayLog? {
        pact.dayLog(for: selectedDateKey)
    }

    private var commitments: [PactCommitment] {
        pact.sortedCommitments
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
        guard !pact.isSample else { return false }
        return snapshot.requiresProToLog(dateKey: selectedDateKey, isPro: store.isPro)
    }

    private var displayDayNumber: Int {
        if let cell = snapshot.cells.first(where: { $0.dateKey == selectedDateKey }) {
            return cell.dayNumber
        }
        return selectedDateOffset == 0 ? snapshot.currentDayNumber : max(1, snapshot.currentDayNumber - 1)
    }

    private var activeWhyText: String {
        let trimmed = pact.whyNote.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? String(localized: "today.defaultWhyQuote") : trimmed
    }

    var body: some View {
        ZStack {
            PactCanvasBackground(theme: theme)

            // Soft Girl floating heart & star sticker decals (BToday.dc.html)
            if theme == .softGirl {
                softGirlTopDecals
            }

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: theme == .softGirl ? 14 : 18) {
                    if theme == .softGirl {
                        softGirlHeroHeader
                        softGirlMoodTiles
                    } else {
                        editorialHeroHeader
                    }

                    if snapshot.isBeforeStartDate {
                        preStartCard
                    } else {
                        dateSwitcher
                        if isLockedByFreeDayCap {
                            dayEightUpgradeCard
                        } else {
                            if isPausedDay {
                                pauseShieldBanner
                            } else if isStampedComplete {
                                waxSealBanner
                            }

                            if theme == .softGirl {
                                softGirlCommitmentsList
                                softGirlCheerFooter
                            } else {
                                editorialCommitmentsList
                                yourWhyQuoteCard
                            }

                            bottomQuickActionsRow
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
                sealColor: PactPalette.color(forHex: pact.sealColorHex),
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
        .sheet(isPresented: $showingNoteSheet) {
            dailyReflectionSheet
                .presentationDetents([.medium])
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
            guard let newItem else { return }
            let targetID = photoTargetCommitmentID
            let targetDateKey = selectedDateKey
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let filename = PactPhotoStore.saveImageData(data, for: targetDateKey) {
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

            // 64pt Rose Progress Ring (Today.dc.html)
            ZStack {
                Circle()
                    .stroke(PactPalette.waxTerracottaSoft, lineWidth: 6)
                Circle()
                    .trim(from: 0, to: commitments.isEmpty ? 0 : CGFloat(completedTodayCount) / CGFloat(commitments.count))
                    .stroke(
                        isPausedDay ? PactPalette.pauseAmber : sealColor,
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.snappy(duration: 0.25), value: completedTodayCount)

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
            .accessibilityHidden(true)
        }
    }

    // MARK: - Direction B · Soft Girl Hero Header & 3-Up Aesthetic Tiles (BToday.dc.html)

    private var softGirlTopDecals: some View {
        ZStack(alignment: .topTrailing) {
            Color.clear
            ZStack(alignment: .topTrailing) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 42))
                    .foregroundStyle(PactPalette.softBlushPill)
                    .overlay(
                        Image(systemName: "heart")
                            .font(.system(size: 42, weight: .semibold))
                            .foregroundStyle(.white)
                    )
                    .rotationEffect(.degrees(14))
                    .offset(x: -18, y: 12)

                SoftStarShape()
                    .fill(PactPalette.softGoldStar)
                    .overlay(SoftStarShape().stroke(.white, lineWidth: 1.4))
                    .frame(width: 24, height: 24)
                    .rotationEffect(.degrees(-12))
                    .offset(x: -76, y: 6)
            }
        }
        .allowsHitTesting(false)
    }

    private var softGirlHeroHeader: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(PactCalendarEngine.weekdayFullDateLabel(for: selectedDateKey).lowercased())
                .font(PactFonts.caveatBold(23))
                .foregroundStyle(PactPalette.softRoseText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            heroDayCompositeText(
                primarySize: 42,
                secondarySize: 24,
                primaryColor: PactPalette.softInkPrimary,
                secondaryColor: PactPalette.softInkMuted
            )

            Text(String(format: String(localized: "today.sealsInRowSoftGirlFormat"), snapshot.currentStreak))
                .font(PactFonts.interSemiBold(14))
                .foregroundStyle(PactPalette.softRoseText)
                .monospacedDigit()
                .padding(.top, 2)
        }
        .padding(.trailing, 86)
    }

    private var softGirlMoodTiles: some View {
        HStack(spacing: 8) {
            // Tile 1: Matcha
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: [Color(pactHex: "#CFE8C9"), Color(pactHex: "#9CC79A")], startPoint: .topLeading, endPoint: .bottomTrailing)
                VStack(spacing: 0) {
                    Color(pactHex: "#8DBE7E").frame(height: 14)
                    Color(pactHex: "#F6F1E3")
                }
                .frame(width: 38, height: 44)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 8, bottomLeadingRadius: 15, bottomTrailingRadius: 15, topTrailingRadius: 8))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 14)

                Text(String(localized: "softgirl.tile.matcha"))
                    .font(PactFonts.caveatMedium(16))
                    .foregroundStyle(Color(pactHex: "#23412A"))
                    .padding(.leading, 8)
                    .padding(.bottom, 5)
            }
            .frame(height: 86)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            // Tile 2: Pilates
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: [Color(pactHex: "#FFC9D6"), Color(pactHex: "#F59AB3")], startPoint: .topLeading, endPoint: .bottomTrailing)
                RoundedRectangle(cornerRadius: 9)
                    .fill(Color(pactHex: "#FFE5EC"))
                    .frame(width: 140, height: 16)
                    .rotationEffect(.degrees(-8))
                    .offset(x: -8, y: -6)

                Text(String(localized: "softgirl.tile.pilates"))
                    .font(PactFonts.caveatMedium(16))
                    .foregroundStyle(Color(pactHex: "#5C1B30"))
                    .padding(.leading, 8)
                    .padding(.bottom, 5)
            }
            .frame(height: 86)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            // Tile 3: Journal
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: [Color(pactHex: "#E4DAF6"), Color(pactHex: "#C6B5EC")], startPoint: .topLeading, endPoint: .bottomTrailing)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(pactHex: "#FFFDF8"))
                    .frame(width: 38, height: 42)
                    .rotationEffect(.degrees(6))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .padding(.top, 10)

                Text(String(localized: "softgirl.tile.journal"))
                    .font(PactFonts.caveatMedium(16))
                    .foregroundStyle(Color(pactHex: "#33285A"))
                    .padding(.leading, 8)
                    .padding(.bottom, 5)
            }
            .frame(height: 86)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .accessibilityHidden(true)
    }

    /// Composite Text renders exact Fraunces bold `Day 14` + italic `of 75` while keeping a single accessible label (`Day 14 of 75`).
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
                Text(String(localized: "today.pauseBannerSubtitle"))
                    .font(PactFonts.interRegular(13))
                    .foregroundStyle(PactPalette.inkSecondary)
            }
            Spacer()
        }
        .paperSheet(fill: PactPalette.pauseSoft, border: PactPalette.pauseAmber.opacity(0.4), cornerRadius: 16, padding: 14)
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
        .disabled(isPausedDay)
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

        case .water:
            let pct = min(1.0, progress / max(1, commitment.targetValue))
            let currentStr = waterUnit.formatAmount(fromOz: progress)
            let targetStr = waterUnit.formatAmount(fromOz: commitment.targetValue)
            let stepDisplay = waterUnit == .oz ? "+ 8 oz" : "+ 250 mL"

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    editorialCheckCircle(isComplete: isComplete)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(commitment.title)
                            .font(PactFonts.interRegular(16))
                            .foregroundStyle(isComplete ? PactPalette.inkSecondary : PactPalette.inkPrimary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("\(currentStr) / \(targetStr)")
                            .font(PactFonts.interRegular(13))
                            .monospacedDigit()
                            .foregroundStyle(PactPalette.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    Spacer(minLength: 6)

                    if progress > 0 {
                        Button {
                            adjustWater(commitment, deltaOz: -waterUnit.ozValue(fromDisplay: waterUnit.quickStep))
                        } label: {
                            Image(systemName: "minus")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(PactPalette.inkSecondary)
                                .frame(width: 34, height: 40)
                                .background(PactPalette.paperElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("waterSubtractButton")
                    }

                    Button {
                        adjustWater(commitment, deltaOz: waterUnit.ozValue(fromDisplay: waterUnit.quickStep))
                    } label: {
                        Text(isComplete ? String(localized: "common.done") : stepDisplay)
                            .font(PactFonts.interSemiBold(14))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .frame(minWidth: 64, minHeight: 44)
                            .background(isComplete ? PactPalette.sageForest : sealColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
                    .accessibilityIdentifier("waterAddButton")
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(PactPalette.paperElevated)
                        Capsule()
                            .fill(isComplete ? PactPalette.sageForest : sealColor)
                            .frame(width: geo.size.width * pct)
                            .animation(.snappy(duration: 0.25), value: pct)
                    }
                }
                .frame(height: 6)
                .padding(.leading, 42)
            }
            .padding(16)

        case .pages, .minutes:
            let unit = commitment.kind == .pages ? String(localized: "unit.pagesShort") : String(localized: "unit.minutesShort")
            let currentInt = Int(progress.rounded())
            let targetInt = Int(commitment.targetValue.rounded())
            let stepInt = Int(commitment.stepValue.rounded())
            let pct = min(1.0, progress / max(1, commitment.targetValue))

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    editorialCheckCircle(isComplete: isComplete)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(commitment.title)
                            .font(PactFonts.interRegular(16))
                            .foregroundStyle(isComplete ? PactPalette.inkSecondary : PactPalette.inkPrimary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("\(currentInt) / \(targetInt) \(unit)")
                            .font(PactFonts.interRegular(13))
                            .monospacedDigit()
                            .foregroundStyle(PactPalette.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    Spacer(minLength: 6)

                    Button {
                        adjustNumeric(commitment, delta: commitment.stepValue)
                    } label: {
                        Text(isComplete ? String(localized: "common.done") : "+ \(stepInt) \(unit)")
                            .font(PactFonts.interSemiBold(14))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(isComplete ? .white : PactPalette.inkPrimary)
                            .padding(.horizontal, 12)
                            .frame(minWidth: 68, minHeight: 44)
                            .background(isComplete ? PactPalette.sageForest : PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(isComplete ? Color.clear : PactPalette.paperRule, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
                    .accessibilityIdentifier("counterAdd_\(index)")
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(PactPalette.paperElevated)
                        Capsule()
                            .fill(isComplete ? PactPalette.sageForest : sealColor)
                            .frame(width: geo.size.width * pct)
                            .animation(.snappy(duration: 0.25), value: pct)
                    }
                }
                .frame(height: 6)
                .padding(.leading, 42)
            }
            .padding(16)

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

    // MARK: - Direction B · Soft Girl Pastel Task Cards (BToday.dc.html)

    private var softGirlCommitmentsList: some View {
        VStack(spacing: 10) {
            ForEach(Array(commitments.enumerated()), id: \.element.id) { index, commitment in
                softGirlCommitmentCard(commitment, index: index)
            }
        }
        .disabled(isPausedDay)
        .opacity(isPausedDay ? 0.55 : 1.0)
    }

    private func softGirlCommitmentCard(_ commitment: PactCommitment, index: Int) -> some View {
        let progress = activeLog?.value(for: commitment.id) ?? 0
        let isComplete = PactCalendarEngine.isCommitmentComplete(commitment, progress: progress)
        let cardBG = PactPalette.softPastel(for: index)

        return HStack(spacing: 12) {
            Button {
                handleSoftGirlRowTap(commitment)
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        if isComplete {
                            Circle().fill(PactPalette.softStrawberry)
                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                        } else {
                            Circle()
                                .fill(Color.white.opacity(0.72))
                                .overlay(Circle().strokeBorder(PactPalette.softRoseText.opacity(0.35), lineWidth: 2))
                        }
                    }
                    .frame(width: 32, height: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(commitment.title)
                            .font(PactFonts.interSemiBold(16))
                            .foregroundStyle(PactPalette.softInkPrimary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(softGirlSubtitle(for: commitment, progress: progress, isComplete: isComplete))
                            .font(PactFonts.interRegular(13))
                            .foregroundStyle(PactPalette.softInkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }

                    Spacer(minLength: 6)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(commitment.kind == .check ? "checkToggle_\(index)" : "softGirlRow_\(index)")

            // Interactive button or gold star sticker on right
            if commitment.kind == .water && !isComplete {
                Button {
                    adjustWater(commitment, deltaOz: waterUnit.ozValue(fromDisplay: waterUnit.quickStep))
                } label: {
                    Text(waterUnit == .oz ? "+ 8 oz" : "+ 250 mL")
                        .font(PactFonts.interBold(13))
                        .lineLimit(1)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 38)
                        .background(PactPalette.softStrawberry, in: Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
                .accessibilityIdentifier("waterAddButton")
            } else if (commitment.kind == .pages || commitment.kind == .minutes) && !isComplete {
                let unit = commitment.kind == .pages ? String(localized: "unit.pagesShort") : String(localized: "unit.minutesShort")
                Button {
                    adjustNumeric(commitment, delta: commitment.stepValue)
                } label: {
                    Text("+ \(Int(commitment.stepValue.rounded())) \(unit)")
                        .font(PactFonts.interBold(13))
                        .lineLimit(1)
                        .foregroundStyle(PactPalette.softBerry)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 38)
                        .background(Color.white.opacity(0.85), in: Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
                .accessibilityIdentifier("counterAdd_\(index)")
            } else if commitment.kind == .photo && !isComplete {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Text(String(localized: "today.photoSnapCTA"))
                        .font(PactFonts.interBold(13))
                        .lineLimit(1)
                        .foregroundStyle(PactPalette.softBerry)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 38)
                        .background(Color.white.opacity(0.85), in: Capsule())
                }
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
                .simultaneousGesture(TapGesture().onEnded {
                    photoTargetCommitmentID = commitment.id
                })
            } else if isComplete {
                SoftStarShape()
                    .fill(PactPalette.softGoldStar)
                    .overlay(SoftStarShape().stroke(.white, lineWidth: 1.2))
                    .frame(width: 24, height: 24)
                    .rotationEffect(.degrees(10))
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(minHeight: 64)
        .background(cardBG, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: PactPalette.softRoseText.opacity(0.08), radius: 10, x: 0, y: 4)
    }

    private func softGirlSubtitle(for commitment: PactCommitment, progress: Double, isComplete: Bool) -> String {
        switch commitment.kind {
        case .water:
            let cur = waterUnit.formatAmount(fromOz: progress)
            let tgt = waterUnit.formatAmount(fromOz: commitment.targetValue)
            return "\(cur) / \(tgt)"
        case .pages:
            return "\(Int(progress.rounded())) / \(Int(commitment.targetValue.rounded())) \(String(localized: "unit.pagesShort"))"
        case .minutes:
            return "\(Int(progress.rounded())) / \(Int(commitment.targetValue.rounded())) \(String(localized: "unit.minutesShort"))"
        case .photo:
            return isComplete ? String(localized: "today.privatePhotoSaved") : String(localized: "today.photoTaskSubtitle")
        case .avoid:
            return isComplete ? String(localized: "today.avoidKeptLabel") : String(localized: "today.avoidSlippedLabel")
        case .check:
            return isComplete ? String(localized: "softgirl.task.doneSub") : String(localized: "softgirl.task.openSub")
        }
    }

    private func handleSoftGirlRowTap(_ commitment: PactCommitment) {
        switch commitment.kind {
        case .check:
            toggleCheck(commitment)
        case .water:
            adjustWater(commitment, deltaOz: waterUnit.ozValue(fromDisplay: waterUnit.quickStep))
        case .pages, .minutes:
            adjustNumeric(commitment, delta: commitment.stepValue)
        case .avoid:
            toggleAvoid(commitment)
        case .photo:
            break
        }
    }

    private var softGirlCheerFooter: some View {
        let remaining = max(0, commitments.count - completedTodayCount)
        let message: String
        if remaining == 0 && !commitments.isEmpty {
            message = String(localized: "softgirl.cheer.allDone")
        } else if remaining == 1 {
            message = String(localized: "softgirl.cheer.oneMore")
        } else {
            message = String(localized: "softgirl.cheer.keepGoing")
        }

        return Button {
            PactHaptics.tick()
            showingNoteSheet = true
        } label: {
            Text(message)
                .font(PactFonts.caveatBold(24))
                .foregroundStyle(PactPalette.softRoseText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("softGirlReflectionButton")
    }

    // MARK: - Editorial "Your why" Blush Card (Today.dc.html)

    private var yourWhyQuoteCard: some View {
        Button {
            PactHaptics.tick()
            showingNoteSheet = true
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(String(localized: "today.yourWhyHeading"))
                        .font(PactFonts.interSemiBold(12))
                        .foregroundStyle(PactPalette.waxDeep)
                    Spacer()
                    if !noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Image(systemName: "note.text")
                            .font(.caption)
                            .foregroundStyle(PactPalette.waxDeep.opacity(0.8))
                    }
                }
                Text("“\(activeWhyText)”")
                    .font(PactFonts.frauncesItalic(16))
                    .foregroundStyle(PactPalette.inkPrimary)
                    .lineSpacing(3)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(PactPalette.waxTerracottaSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
            } else {
                Button {
                    PactHaptics.tick()
                    showingNoteSheet = true
                } label: {
                    Text(String(localized: "today.journalHeading"))
                        .font(PactFonts.interMedium(14))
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

    private func adjustWater(_ commitment: PactCommitment, deltaOz: Double) {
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
