import SwiftUI
import SwiftData

/// Tab 2 — 75-Day Editorial Stamp Wall, Tap-to-Inspect Day Detail Sheet & Milestone Share Card Entry.
struct JourneyGridView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var pact: Pact
    let onOpenShareCard: () -> Void

    @State private var inspectedCell: PactDayCell?

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 5)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    summaryHeader
                    legendRow
                    stampWallCard
                    if snapshot.pausedDaysCount > 0 {
                        pauseSummaryNote
                    }
                    privatePhotosStrip
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(String(localized: "tab.journey"))
                        .font(.headline)
                        .foregroundStyle(PactPalette.inkPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onOpenShareCard()
                    } label: {
                        Label(String(localized: "journey.shareCard"), systemImage: "seal.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(PactPalette.waxTerracotta)
                    }
                    .accessibilityIdentifier("journeyShareCardButton")
                }
            }
            .sheet(item: $inspectedCell) { cell in
                DayDetailSheetView(pact: pact, cell: cell)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    // MARK: - Editorial Summary Header

    private var summaryHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(format: String(localized: "journey.stampedHeroFormat"), snapshot.completedDaysCount, snapshot.targetDays))
                .font(PactTypography.heroDay)
                .foregroundStyle(PactPalette.inkPrimary)
                .monospacedDigit()

            HStack(spacing: 0) {
                metricColumn(
                    value: "\(snapshot.currentStreak)",
                    label: String(localized: "journey.metric.streak")
                )
                Divider().frame(height: 28).overlay(PactPalette.paperRule)
                metricColumn(
                    value: "\(snapshot.bestStreak)",
                    label: String(localized: "journey.metric.best")
                )
                Divider().frame(height: 28).overlay(PactPalette.paperRule)
                metricColumn(
                    value: PactCalendarEngine.shortLabel(for: snapshot.projectedEndDateKey),
                    label: String(localized: "journey.metric.targetEnd")
                )
            }
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 14, padding: 14)
        }
    }

    private func metricColumn(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.headline, design: .serif, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(PactPalette.inkPrimary)
            Text(label)
                .font(.caption)
                .foregroundStyle(PactPalette.inkSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Compact Legend

    private var legendRow: some View {
        HStack(spacing: 16) {
            HStack(spacing: 6) {
                WaxSealView(size: 14)
                Text(String(localized: "journey.legend.stamped"))
            }
            legendItem(color: PactPalette.waxTerracottaSoft, border: PactPalette.waxTerracotta, label: String(localized: "journey.legend.today"))
            legendItem(color: PactPalette.paperElevated, border: PactPalette.paperRule, label: String(localized: "journey.legend.missed"))
            Spacer()
        }
        .font(.caption)
        .foregroundStyle(PactPalette.inkSecondary)
    }

    private func legendItem(color: Color, border: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .overlay(Circle().strokeBorder(border, lineWidth: 1))
                .frame(width: 10, height: 10)
            Text(label)
        }
    }

    // MARK: - 5-Column Paper Stamp Wall

    private var stampWallCard: some View {
        LazyVGrid(columns: columns, spacing: 10) {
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
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 14)
        .accessibilityIdentifier("journeyStampGrid")
    }

    private func stampCellView(_ cell: PactDayCell) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(cellBackground(cell.state))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(cellBorder(cell.state), lineWidth: cell.state == .todayOpen ? 2 : 1)
                )

            if cell.state == .completed {
                // Stamped day: a hand-poured rose wax seal carrying the day number.
                WaxSealView(size: 42, label: "\(cell.dayNumber)", seed: cell.dayNumber)
            } else {
                VStack(spacing: 2) {
                    Text("\(cell.dayNumber)")
                        .font(PactTypography.sealNumber)
                        .monospacedDigit()
                        .foregroundStyle(cellForeground(cell.state))

                    if cell.hasNote || cell.hasPhoto {
                        Circle()
                            .fill(PactPalette.waxTerracotta)
                            .frame(width: 4, height: 4)
                    }
                }
            }
        }
        .frame(height: 54)
        .accessibilityLabel(Text("\(cell.dayNumber)"))
    }

    private func cellBackground(_ state: PactDayCellState) -> Color {
        switch state {
        case .completed: return PactPalette.paperCard
        case .paused: return PactPalette.pauseSoft
        case .todayOpen: return PactPalette.waxTerracottaSoft
        case .missed: return PactPalette.paperElevated
        case .upcoming: return PactPalette.paperCanvas
        }
    }

    private func cellBorder(_ state: PactDayCellState) -> Color {
        switch state {
        case .completed: return PactPalette.paperRule
        case .paused: return PactPalette.pauseAmber
        case .todayOpen: return PactPalette.waxTerracotta
        case .missed: return PactPalette.paperRule
        case .upcoming: return PactPalette.paperRule.opacity(0.65)
        }
    }

    private func cellForeground(_ state: PactDayCellState) -> Color {
        switch state {
        case .completed: return .white
        case .paused: return PactPalette.pauseAmber
        case .todayOpen: return PactPalette.waxTerracotta
        case .missed: return PactPalette.inkMuted
        case .upcoming: return PactPalette.inkSecondary.opacity(0.65)
        }
    }

    // MARK: - Pause Day Shield Summary

    private var pauseSummaryNote: some View {
        HStack(spacing: 10) {
            Image(systemName: "shield.lefthalf.filled")
                .foregroundStyle(PactPalette.pauseAmber)
            Text(String(format: String(localized: "journey.pauseUsedFormat"), snapshot.pausedDaysCount))
                .font(.footnote)
                .foregroundStyle(PactPalette.inkSecondary)
            Spacer()
        }
        .paperSheet(fill: PactPalette.pauseSoft, border: PactPalette.pauseAmber.opacity(0.35), cornerRadius: 12, padding: 12)
    }

    // MARK: - Private Photos Strip (if any saved locally)

    @ViewBuilder
    private var privatePhotosStrip: some View {
        let photoLogs = pact.dayLogs
            .filter { $0.photoFilename != nil }
            .sorted { $0.dateKey > $1.dateKey }

        if !photoLogs.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "journey.privatePhotosHeading"))
                    .font(PactTypography.sectionHeading)
                    .foregroundStyle(PactPalette.inkPrimary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(photoLogs) { log in
                            if let filename = log.photoFilename,
                               let image = PactPhotoStore.loadImage(named: filename) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 96, height: 120)
                                        .clipShape(.rect(cornerRadius: 10))
                                    Text(PactCalendarEngine.shortLabel(for: log.dateKey))
                                        .font(.caption2)
                                        .foregroundStyle(PactPalette.inkSecondary)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Day Detail Inspection & Backfill Sheet

private struct DayDetailSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var pact: Pact
    let cell: PactDayCell

    private var log: PactDayLog? {
        pact.dayLog(for: cell.dateKey)
    }

    private var canEditDate: Bool {
        cell.state != .upcoming
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(String(format: String(localized: "today.dayOfFormat"), cell.dayNumber, pact.targetDays))
                                .font(PactTypography.sectionHeading)
                                .foregroundStyle(PactPalette.inkPrimary)
                            Text(PactCalendarEngine.shortLabel(for: cell.dateKey))
                                .font(.subheadline)
                                .foregroundStyle(PactPalette.inkSecondary)
                        }
                        Spacer()
                        statusBadge
                    }

                    VStack(spacing: 0) {
                        let items = pact.sortedCommitments
                        ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                            let val = log?.value(for: item.id) ?? 0
                            let isDone = PactCalendarEngine.isCommitmentComplete(item, progress: val)
                            Button {
                                guard canEditDate else { return }
                                toggleBackfill(item, currentlyDone: isDone)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(isDone ? PactPalette.sageForest : PactPalette.paperRule)
                                    Text(item.title)
                                        .font(.body)
                                        .foregroundStyle(PactPalette.inkPrimary)
                                    Spacer()
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                            }
                            .buttonStyle(.plain)
                            .disabled(!canEditDate)

                            if idx < items.count - 1 {
                                Divider().overlay(PactPalette.paperRule).padding(.leading, 44)
                            }
                        }
                    }
                    .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                    )

                    if let note = log?.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(localized: "today.journalHeading"))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(PactPalette.inkSecondary)
                            Text(note)
                                .font(.body)
                                .foregroundStyle(PactPalette.inkPrimary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule)
                    }
                }
                .padding(20)
            }
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.done")) {
                        dismiss()
                    }
                    .foregroundStyle(PactPalette.waxTerracotta)
                    .accessibilityIdentifier("dayDetailCloseButton")
                }
            }
        }
        .accessibilityIdentifier("dayDetailSheet")
        .preferredColorScheme(.light)
    }

    private var statusBadge: some View {
        let text: String
        let bg: Color
        let fg: Color
        switch cell.state {
        case .completed:
            text = String(localized: "journey.legend.stamped")
            bg = PactPalette.sageSoft
            fg = PactPalette.sageForest
        case .todayOpen:
            text = String(localized: "today.pill.today")
            bg = PactPalette.waxTerracottaSoft
            fg = PactPalette.waxTerracotta
        case .paused:
            text = String(localized: "journey.legend.paused")
            bg = PactPalette.pauseSoft
            fg = PactPalette.pauseAmber
        case .missed:
            text = String(localized: "journey.legend.missed")
            bg = PactPalette.paperElevated
            fg = PactPalette.inkSecondary
        case .upcoming:
            text = String(localized: "journey.legend.upcoming")
            bg = PactPalette.paperElevated
            fg = PactPalette.inkMuted
        }
        return Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(fg)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(bg, in: Capsule())
    }

    private func toggleBackfill(_ commitment: PactCommitment, currentlyDone: Bool) {
        PactHaptics.tick()
        let dayLog: PactDayLog
        if let existing = pact.dayLog(for: cell.dateKey) {
            dayLog = existing
        } else {
            let created = PactDayLog(dateKey: cell.dateKey, status: .open, pact: pact)
            pact.dayLogs.append(created)
            modelContext.insert(created)
            dayLog = created
        }
        dayLog.status = .open
        dayLog.setValue(currentlyDone ? 0 : commitment.targetValue, for: commitment.id)
        PactCalendarEngine.syncStatus(for: dayLog, commitments: pact.sortedCommitments)
        try? modelContext.save()
    }
}
