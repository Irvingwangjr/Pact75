import SwiftUI
import SwiftData
import PhotosUI
import StoreKit

/// Tab 1 — Daily Soft Journal Checklist, Hydration/Reading Counters, Yesterday Backfill, Pause Day Shield & Wax Seal Celebration.
struct TodayPactView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.requestReview) private var requestReview
    @Environment(StoreManager.self) private var store

    @Bindable var pact: Pact
    @Binding var showingCelebration: Bool
    let onOpenPaywall: () -> Void
    let onOpenShareCard: () -> Void

    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue
    @State private var selectedDateOffset: Int = 0 // 0 = Today, -1 = Yesterday
    @State private var noteDraft: String = ""
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var celebrationQuote: String = ""

    private var waterUnit: WaterUnit {
        WaterUnit(rawValue: waterUnitRaw) ?? .oz
    }

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    private var sealColor: Color {
        PactPalette.color(forHex: pact.sealColorHex)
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
        !isPausedDay && !commitments.isEmpty && completedTodayCount >= commitments.count
    }

    private var isLockedByFreeDayCap: Bool {
        guard !pact.isSample else { return false }
        return snapshot.requiresProToLog(dateKey: selectedDateKey, isPro: store.isPro)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        heroHeader
                        if snapshot.isBeforeStartDate {
                            preStartCard
                        } else {
                            dateSwitcher
                            if isLockedByFreeDayCap {
                                dayEightUpgradeCard
                            } else {
                                if isStampedComplete {
                                    waxSealBanner
                                } else if isPausedDay {
                                    pauseShieldBanner
                                }
                                commitmentsList
                                pauseDayControl
                                journalReflectionSection
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
                .background(PactPalette.paperCanvas.ignoresSafeArea())

                if showingCelebration {
                    WaxSealCelebrationOverlay(
                        dayNumber: displayDayNumber,
                        sealColor: sealColor,
                        quote: celebrationQuote.isEmpty ? Self.encouragingQuote(for: displayDayNumber) : celebrationQuote,
                        onShare: {
                            showingCelebration = false
                            onOpenShareCard()
                        },
                        onDismiss: {
                            showingCelebration = false
                        }
                    )
                    .transition(.opacity)
                    .zIndex(10)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(pact.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(PactPalette.inkSecondary)
                        .lineLimit(1)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onOpenShareCard()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(PactPalette.inkPrimary)
                    }
                    .accessibilityLabel(String(localized: "journey.shareCard"))
                }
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
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let filename = PactPhotoStore.saveImageData(data, for: selectedDateKey) {
                        let log = ensureLog(for: selectedDateKey)
                        if let old = log.photoFilename {
                            PactPhotoStore.deleteImage(named: old)
                        }
                        log.photoFilename = filename
                        try? modelContext.save()
                    }
                    selectedPhotoItem = nil
                }
            }
        }
    }

    // MARK: - Hero Header (Soft Journal Serif, Zero Kicker)

    private var heroHeader: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: String(localized: "today.dayOfFormat"), displayDayNumber, pact.targetDays))
                    .font(PactTypography.heroDay)
                    .foregroundStyle(PactPalette.inkPrimary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .accessibilityIdentifier("todayHeroDayTitle")

                HStack(spacing: 12) {
                    Label(
                        String(format: String(localized: "today.streakFormat"), snapshot.currentStreak),
                        systemImage: "flame.fill"
                    )
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(sealColor)
                    .monospacedDigit()

                    Text("•")
                        .foregroundStyle(PactPalette.inkMuted)

                    Text(String(format: String(localized: "today.completedFractionFormat"), completedTodayCount, commitments.count))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(PactPalette.inkSecondary)
                        .monospacedDigit()
                }
            }

            Spacer(minLength: 8)

            ZStack {
                Circle()
                    .stroke(PactPalette.paperRule, lineWidth: 5)
                Circle()
                    .trim(from: 0, to: commitments.isEmpty ? 0 : CGFloat(completedTodayCount) / CGFloat(commitments.count))
                    .stroke(
                        isPausedDay ? PactPalette.pauseAmber : (isStampedComplete ? sealColor : PactPalette.sageForest),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.snappy(duration: 0.25), value: completedTodayCount)

                if isStampedComplete {
                    WaxSealView(size: 38, color: sealColor, label: "\(displayDayNumber)", seed: displayDayNumber)
                } else if isPausedDay {
                    Image(systemName: "pause.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(PactPalette.pauseAmber)
                } else {
                    Text("\(completedTodayCount)/\(commitments.count)")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(PactPalette.inkPrimary)
                }
            }
            .frame(width: 52, height: 52)
            .accessibilityHidden(true)
        }
    }

    private var displayDayNumber: Int {
        if let cell = snapshot.cells.first(where: { $0.dateKey == selectedDateKey }) {
            return cell.dayNumber
        }
        return selectedDateOffset == 0 ? snapshot.currentDayNumber : max(1, snapshot.currentDayNumber - 1)
    }

    // MARK: - Today / Yesterday Switcher (Zero Sample Badge in Main View — Issue #2.4)

    private var dateSwitcher: some View {
        HStack(spacing: 8) {
            datePill(
                title: String(localized: "today.pill.today"),
                subtitle: PactCalendarEngine.shortLabel(for: snapshot.todayDateKey),
                isSelected: selectedDateOffset == 0,
                id: "todayDatePill"
            ) {
                PactHaptics.tick()
                selectedDateOffset = 0
            }

            if canShowYesterday {
                datePill(
                    title: String(localized: "today.pill.yesterday"),
                    subtitle: PactCalendarEngine.shortLabel(for: snapshot.yesterdayDateKey),
                    isSelected: selectedDateOffset == -1,
                    id: "yesterdayDatePill"
                ) {
                    PactHaptics.tick()
                    selectedDateOffset = -1
                }
            }

            Spacer()
        }
    }

    private func datePill(title: String, subtitle: String, isSelected: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .opacity(isSelected ? 0.85 : 0.75)
            }
            .foregroundStyle(isSelected ? .white : PactPalette.inkPrimary)
            .padding(.horizontal, 14)
            .frame(minHeight: 38)
            .background(
                isSelected ? PactPalette.inkPrimary : PactPalette.paperCard,
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? Color.clear : PactPalette.paperRule, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: - Banners (Wax Seal Complete, Pause Shield, Day 8 Gate)

    private var waxSealBanner: some View {
        HStack(spacing: 14) {
            WaxSealView(size: 52, color: sealColor, label: "\(displayDayNumber)", seed: displayDayNumber)

            VStack(alignment: .leading, spacing: 2) {
                Text(String(format: String(localized: "today.waxSealTitleFormat"), displayDayNumber))
                    .font(PactTypography.cardTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(localized: "today.waxSealSubtitle"))
                    .font(.footnote)
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            Spacer()

            Button {
                onOpenShareCard()
            } label: {
                Text(String(localized: "common.share"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 34)
                    .background(sealColor, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .paperSheet(fill: PactPalette.waxTerracottaSoft, border: sealColor.opacity(0.35), cornerRadius: 14, padding: 14)
        .accessibilityIdentifier("waxSealBanner")
    }

    private var pauseShieldBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.title2)
                .foregroundStyle(PactPalette.pauseAmber)

            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "today.pauseBannerTitle"))
                    .font(PactTypography.cardTitle)
                    .foregroundStyle(PactPalette.inkPrimary)
                Text(String(localized: "today.pauseBannerSubtitle"))
                    .font(.footnote)
                    .foregroundStyle(PactPalette.inkSecondary)
            }
            Spacer()
        }
        .paperSheet(fill: PactPalette.pauseSoft, border: PactPalette.pauseAmber.opacity(0.4), cornerRadius: 14, padding: 14)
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
                    systemImage: pact.resolvedEmblem.systemImage,
                    seed: 1
                )
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(format: String(localized: "today.preStartTitleFormat"), startLabel))
                        .font(PactTypography.sectionHeading)
                        .foregroundStyle(PactPalette.inkPrimary)
                    Text(String(format: String(localized: "today.preStartSubtitleFormat"), daysUntil))
                        .font(.subheadline)
                        .foregroundStyle(PactPalette.inkSecondary)
                }
            }

            Text(String(localized: "today.preStartBody"))
                .font(.footnote)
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
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
                    .background(sealColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .accessibilityIdentifier("startPactTodayButton")
        }
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 18)
    }

    private var dayEightUpgradeCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                WaxSealView(size: 44, color: sealColor, label: "7", seed: 7)
                Text(String(localized: "today.dayEightTitle"))
                    .font(PactTypography.sectionHeading)
                    .foregroundStyle(PactPalette.inkPrimary)
            }

            Text(String(localized: "today.dayEightBody"))
                .font(.subheadline)
                .foregroundStyle(PactPalette.inkSecondary)

            Button {
                onOpenPaywall()
            } label: {
                Text(String(localized: "today.dayEightCTA"))
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 50)
                    .background(sealColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .accessibilityIdentifier("dayEightUnlockButton")
        }
        .paperSheet(fill: PactPalette.paperCard, border: sealColor.opacity(0.45), cornerRadius: 16, padding: 18)
    }

    // MARK: - Interactive Commitments List

    private var commitmentsList: some View {
        VStack(spacing: 0) {
            ForEach(Array(commitments.enumerated()), id: \.element.id) { index, commitment in
                commitmentRow(commitment, index: index)

                if index < commitments.count - 1 {
                    Divider()
                        .overlay(PactPalette.paperRule)
                        .padding(.leading, 52)
                }
            }
        }
        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(PactPalette.paperRule, lineWidth: 1)
        )
        .opacity(isPausedDay ? 0.55 : 1.0)
        .disabled(isPausedDay)
    }

    @ViewBuilder
    private func commitmentRow(_ commitment: PactCommitment, index: Int) -> some View {
        let currentVal = activeLog?.value(for: commitment.id) ?? 0
        let isDone = PactCalendarEngine.isCommitmentComplete(commitment, progress: currentVal)

        switch commitment.kind {
        case .check:
            Button {
                setProgress(isDone ? 0 : commitment.targetValue, for: commitment)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(isDone ? PactPalette.sageForest : PactPalette.paperRule)
                        .frame(width: 28, height: 28)

                    Image(systemName: commitment.symbolName)
                        .font(.subheadline)
                        .foregroundStyle(isDone ? PactPalette.sageForest : PactPalette.inkSecondary)
                        .frame(width: 22)

                    Text(commitment.title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(isDone ? PactPalette.inkSecondary : PactPalette.inkPrimary)

                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("checkToggle_\(index)")

        case .water:
            let stepOz = waterUnit.ozValue(fromDisplay: waterUnit.quickStep)
            let fraction = min(1.0, currentVal / max(1, commitment.targetValue))
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: isDone ? "checkmark.circle.fill" : commitment.symbolName)
                        .font(.title3)
                        .foregroundStyle(isDone ? PactPalette.sageForest : PactPalette.inkPrimary)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(commitment.title)
                            .font(.body.weight(.medium))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Text("\(waterUnit.formatAmount(fromOz: currentVal)) / \(waterUnit.formatAmount(fromOz: commitment.targetValue))")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(isDone ? PactPalette.sageForest : PactPalette.inkSecondary)
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        Button {
                            setProgress(max(0, currentVal - stepOz), for: commitment)
                        } label: {
                            Image(systemName: "minus")
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(PactPalette.inkPrimary)
                                .frame(width: 34, height: 34)
                                .background(PactPalette.paperElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("waterSubButton")

                        Button {
                            setProgress(currentVal + stepOz, for: commitment)
                        } label: {
                            Text("+\(Int(waterUnit.quickStep)) \(waterUnit.label)")
                                .font(.caption.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 34)
                                .background(
                                    isDone ? PactPalette.sageForest : PactPalette.inkPrimary,
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("waterAddButton")
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(PactPalette.paperElevated)
                        Capsule()
                            .fill(isDone ? PactPalette.sageForest : sealColor)
                            .frame(width: geo.size.width * fraction)
                            .animation(.snappy(duration: 0.2), value: fraction)
                    }
                }
                .frame(height: 6)
                .padding(.leading, 40)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)

        case .pages, .minutes:
            let unitShort = commitment.kind == .pages
                ? String(localized: "unit.pagesShort")
                : String(localized: "unit.minutesShort")
            let addId = commitment.kind == .pages ? "pagesAddButton" : "minutesAddButton"
            let subId = commitment.kind == .pages ? "pagesSubButton" : "minutesSubButton"
            let fraction = min(1.0, currentVal / max(1, commitment.targetValue))

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: isDone ? "checkmark.circle.fill" : commitment.symbolName)
                        .font(.title3)
                        .foregroundStyle(isDone ? PactPalette.sageForest : PactPalette.inkPrimary)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(commitment.title)
                            .font(.body.weight(.medium))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Text("\(Int(currentVal.rounded())) / \(Int(commitment.targetValue.rounded())) \(unitShort)")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(isDone ? PactPalette.sageForest : PactPalette.inkSecondary)
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        Button {
                            setProgress(max(0, currentVal - commitment.stepValue), for: commitment)
                        } label: {
                            Image(systemName: "minus")
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(PactPalette.inkPrimary)
                                .frame(width: 34, height: 34)
                                .background(PactPalette.paperElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier(subId)

                        Button {
                            setProgress(currentVal + commitment.stepValue, for: commitment)
                        } label: {
                            Text("+\(Int(commitment.stepValue.rounded())) \(unitShort)")
                                .font(.caption.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 34)
                                .background(
                                    isDone ? PactPalette.sageForest : PactPalette.inkPrimary,
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier(addId)
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(PactPalette.paperElevated)
                        Capsule()
                            .fill(isDone ? PactPalette.sageForest : sealColor)
                            .frame(width: geo.size.width * fraction)
                            .animation(.snappy(duration: 0.2), value: fraction)
                    }
                }
                .frame(height: 6)
                .padding(.leading, 40)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
        }
    }

    // MARK: - Pause Day Shield Control

    private var pauseDayControl: some View {
        Button {
            togglePauseDay()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isPausedDay ? "play.circle.fill" : "shield.lefthalf.filled")
                    .font(.title3)
                    .foregroundStyle(PactPalette.pauseAmber)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isPausedDay ? String(localized: "today.resumeDayButton") : String(localized: "today.pauseDayButton"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(PactPalette.inkPrimary)
                    Text(String(localized: "today.pauseDayCaption"))
                        .font(.caption)
                        .foregroundStyle(PactPalette.inkSecondary)
                }

                Spacer()

                Text(isPausedDay ? String(localized: "common.active") : String(localized: "common.off"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isPausedDay ? PactPalette.pauseAmber : PactPalette.inkMuted)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(isPausedDay ? PactPalette.pauseSoft : PactPalette.paperElevated, in: Capsule())
            }
            .paperSheet(
                fill: PactPalette.paperCard,
                border: isPausedDay ? PactPalette.pauseAmber : PactPalette.paperRule,
                cornerRadius: 14,
                padding: 14
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("pauseDayButton")
    }

    // MARK: - Daily Reflection & Private On-Device Photo

    private var journalReflectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(localized: "today.journalHeading"))
                    .font(PactTypography.sectionHeading)
                    .foregroundStyle(PactPalette.inkPrimary)
                Spacer()
                if pact.photoSlotEnabled {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label(
                            activeLog?.photoFilename == nil ? String(localized: "today.addPhoto") : String(localized: "today.changePhoto"),
                            systemImage: "camera"
                        )
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(PactPalette.sageForest)
                    }
                }
            }

            TextField(String(localized: "today.journalPlaceholder"), text: $noteDraft, axis: .vertical)
                .lineLimit(3...6)
                .font(.body)
                .foregroundStyle(PactPalette.inkPrimary)
                .onChange(of: noteDraft) { _, newValue in
                    let log = ensureLog(for: selectedDateKey)
                    log.note = newValue
                    try? modelContext.save()
                }
                .accessibilityIdentifier("dailyNoteField")

            if let filename = activeLog?.photoFilename,
               let uiImage = PactPhotoStore.loadImage(named: filename) {
                HStack(spacing: 12) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 72, height: 72)
                        .clipShape(.rect(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(String(localized: "today.privatePhotoSaved"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(PactPalette.inkPrimary)
                        Button(role: .destructive) {
                            PactPhotoStore.deleteImage(named: filename)
                            activeLog?.photoFilename = nil
                            try? modelContext.save()
                        } label: {
                            Text(String(localized: "common.remove"))
                                .font(.caption.weight(.semibold))
                        }
                    }
                    Spacer()
                }
            }
        }
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 14, padding: 16)
    }

    // MARK: - State Mutations

    private func ensureLog(for dateKey: String) -> PactDayLog {
        if let existing = pact.dayLog(for: dateKey) {
            return existing
        }
        let log = PactDayLog(dateKey: dateKey, status: .open)
        modelContext.insert(log)
        log.pact = pact
        return log
    }

    private func setProgress(_ value: Double, for commitment: PactCommitment) {
        let log = ensureLog(for: selectedDateKey)
        let wasComplete = (log.status == .completed)
        log.setValue(value, for: commitment.id)
        let newStatus = PactCalendarEngine.syncStatus(for: log, commitments: commitments)
        try? modelContext.save()

        if !wasComplete && newStatus == .completed {
            PactHaptics.waxSealStamp()
            celebrationQuote = Self.encouragingQuote(for: displayDayNumber)
            showingCelebration = true

            let updatedSnap = PactCalendarEngine.buildSnapshot(pact: pact)
            if !pact.isSample {
                PactTelemetry.track("day_stamped", properties: [
                    "day_number": displayDayNumber,
                    "target_days": pact.targetDays,
                    "completed_days": updatedSnap.completedDaysCount,
                    "streak": updatedSnap.currentStreak
                ])
                if updatedSnap.northStarAchieved {
                    PactTelemetry.trackNorthStarDay7IfFirstTime(pactID: pact.id, targetDays: pact.targetDays)
                }
                if ReviewPrompter.consumeIfEligible(itemCount: updatedSnap.completedDaysCount) {
                    requestReview()
                }
            }
        } else {
            PactHaptics.tick()
        }
    }

    private func togglePauseDay() {
        PactHaptics.tap()
        let log = ensureLog(for: selectedDateKey)
        if log.status == .paused {
            log.status = .open
            PactCalendarEngine.syncStatus(for: log, commitments: commitments)
        } else {
            log.status = .paused
            if !pact.isSample {
                PactTelemetry.track("pause_shield_used", properties: ["day_number": displayDayNumber])
            }
        }
        try? modelContext.save()
    }

    private func syncNoteFromLog() {
        noteDraft = pact.dayLog(for: selectedDateKey)?.note ?? ""
    }

    static func encouragingQuote(for dayNumber: Int) -> String {
        let keys = [
            "seal.celebration.quote1",
            "seal.celebration.quote2",
            "seal.celebration.quote3",
            "seal.celebration.quote4",
            "seal.celebration.quote5",
            "seal.celebration.quote6",
            "seal.celebration.quote7",
            "seal.celebration.quote8"
        ]
        let key = keys[abs(dayNumber) % keys.count]
        return String(format: NSLocalizedString(key, comment: ""), dayNumber)
    }
}
