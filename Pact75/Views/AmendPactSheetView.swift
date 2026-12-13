import SwiftUI
import SwiftData

/// T4Amend.dc.html — Deliberate Pact Amendment flow:
/// Diff preview (strikethrough old target in amber, +new in sage), private reason note,
/// Pact history timeline, max-1-amendment-per-week guard & 1s Hold-to-re-seal ritual.
/// Never erases any past wax seals.
struct AmendPactSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Bindable var pact: Pact
    let theme: PactVisualTheme

    @AppStorage("waterUnit") private var waterUnitRaw: String = WaterUnit.oz.rawValue
    @State private var drafts: [PactCommitmentDraft] = []
    @State private var originalSnapshot: [PactCommitmentDraft] = []
    @State private var reasonText: String = ""
    @State private var showingLibrary: Bool = false
    @State private var didReseal: Bool = false

    private var waterUnit: WaterUnit {
        WaterUnit(rawValue: waterUnitRaw) ?? .oz
    }

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    private var sealColor: Color {
        theme == .softGirl ? PactPalette.softBerry : PactPalette.color(forHex: pact.sealColorHex)
    }

    private var canAmendNow: Bool {
        pact.isActive && pact.canAmend(on: snapshot.todayDateKey)
    }

    private var hasChanges: Bool {
        let orig = originalSnapshot.map { "\($0.title)|\($0.kind.rawValue)|\($0.targetValue)" }
        let curr = drafts.map { "\($0.title)|\($0.kind.rawValue)|\($0.targetValue)" }
        return orig != curr
    }

    private var tomorrowKey: String {
        PactCalendarEngine.addingDays(1, to: snapshot.todayDateKey)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                PactCanvasBackground(theme: theme)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        headerBlock
                        if pact.isArchived {
                            archivedReadOnlyNotice
                        } else if canAmendNow {
                            diffAndEditorCard
                            reasonSection
                        } else {
                            cooldownNotice
                        }
                        historyCard
                        if canAmendNow { resealSection }
                    }
                    .padding(20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "common.close")) {
                        dismiss()
                    }
                    .foregroundStyle(PactPalette.inkSecondary)
                    .accessibilityIdentifier("amendCloseButton")
                }
            }
            .sheet(isPresented: $showingLibrary) {
                TaskLibraryPickerSheet(drafts: $drafts)
            }
            .onAppear {
                let current = pact.sortedCommitments.map { c in
                    PactCommitmentDraft(
                        id: c.id,
                        title: c.title,
                        kind: c.kind,
                        targetValue: c.targetValue,
                        stepValue: c.stepValue,
                        symbolName: c.symbolName,
                        isSelected: true
                    )
                }
                drafts = current
                originalSnapshot = current
            }
        }
    }

    private var headerBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            (Text(String(localized: "amend.titlePrefix"))
                .font(PactFonts.frauncesBold(30))
                .foregroundStyle(PactPalette.inkPrimary)
             + Text(String(localized: "amend.titleItalic"))
                .font(PactFonts.frauncesItalic(30))
                .foregroundStyle(sealColor))
                .accessibilityIdentifier("amendTitle")

            if canAmendNow {
                Text(String(localized: "amend.subtitle"))
                    .font(PactFonts.interRegular(15))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineSpacing(3)
                    .accessibilityIdentifier("amendSubtitle")
            }
        }
    }

    private var diffAndEditorCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(drafts.enumerated()), id: \.element.id) { idx, draft in
                let orig = originalSnapshot.first(where: { $0.id == draft.id })
                let isNew = (orig == nil)
                let isModified = (orig != nil && (orig?.targetValue != draft.targetValue || orig?.title != draft.title))
                let rowTitle = PactTaskLibrary.displayTitle(for: draft, in: drafts)

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        if isNew {
                            Text("+ \(rowTitle)")
                                .font(PactFonts.interSemiBold(15))
                                .foregroundStyle(PactPalette.sageInk)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("amendRowTitle_\(idx)")
                        } else {
                            Text(rowTitle)
                                .font(PactFonts.interMedium(15))
                                .foregroundStyle(PactPalette.inkPrimary)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("amendRowTitle_\(idx)")
                        }

                        if isModified, let orig {
                            HStack(spacing: 6) {
                                Text(targetLabel(for: orig))
                                    .strikethrough()
                                    .foregroundStyle(PactPalette.inkMuted)
                                Text(targetLabel(for: draft))
                                    .font(PactFonts.interSemiBold(13))
                                    .foregroundStyle(PactPalette.inkPrimary)
                            }
                            .font(PactFonts.interRegular(13))
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("amendRowSubtitle_\(idx)")
                        } else if isNew {
                            Text(String(format: String(localized: "amend.newBadgeFormat"), targetLabel(for: draft)))
                                .font(PactFonts.interRegular(13))
                                .foregroundStyle(PactPalette.sageInk)
                                .accessibilityIdentifier("amendRowSubtitle_\(idx)")
                        } else if draft.kind != .check {
                            Text(targetLabel(for: draft))
                                .font(PactFonts.interRegular(13))
                                .foregroundStyle(PactPalette.inkSecondary)
                                .accessibilityIdentifier("amendRowSubtitle_\(idx)")
                        }
                    }

                    Spacer()

                    if draft.kind == .water || draft.kind == .pages || draft.kind == .minutes {
                        HStack(spacing: 6) {
                            Button {
                                adjustTarget(id: draft.id, delta: -draft.stepValue)
                            } label: {
                                Image(systemName: "minus")
                                    .font(.caption.weight(.bold))
                                    .frame(width: 30, height: 30)
                                    .background(PactPalette.paperElevated, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("amendMinus_\(idx)")

                            Button {
                                adjustTarget(id: draft.id, delta: draft.stepValue)
                            } label: {
                                Image(systemName: "plus")
                                    .font(.caption.weight(.bold))
                                    .frame(width: 30, height: 30)
                                    .background(PactPalette.paperElevated, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("amendPlus_\(idx)")
                        }
                        .foregroundStyle(PactPalette.inkPrimary)
                    }

                    if drafts.count > 3 {
                        Button {
                            PactHaptics.tick()
                            drafts.removeAll { $0.id == draft.id }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(PactPalette.inkMuted)
                                .frame(width: 32, height: 32)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("amendRemove_\(idx)")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(isNew ? PactPalette.sageSoft : (isModified ? PactPalette.pauseSoft : Color.clear))

                Divider().overlay(PactPalette.paperElevated)
            }

            if drafts.count < PactTaskLibrary.maxCommitmentsPerPact {
                Button {
                    PactHaptics.tick()
                    showingLibrary = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                        Text(String(localized: "onboarding.editor.openLibrary"))
                            .font(PactFonts.interSemiBold(14))
                    }
                    .foregroundStyle(sealColor)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 48)
                }
                .buttonStyle(.plain)
            }
        }
        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(PactPalette.paperRule, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var reasonSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "amend.reasonLabel"))
                .font(PactFonts.interSemiBold(13))
                .foregroundStyle(PactPalette.inkSecondary)

            TextField(String(localized: "amend.reasonPlaceholder"), text: $reasonText)
                .font(PactFonts.interRegular(15))
                .foregroundStyle(PactPalette.inkPrimary)
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(PactPalette.paperRule, lineWidth: 1)
                )
        }
    }

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "amend.historyHeading"))
                .font(PactFonts.interSemiBold(13))
                .foregroundStyle(PactPalette.inkSecondary)

            HStack {
                Text(String(localized: "amend.signedLabel"))
                    .font(PactFonts.interRegular(14))
                    .foregroundStyle(PactPalette.inkPrimary)
                Spacer()
                Text("\(String(format: String(localized: "today.dayNumberOnlyFormat"), 1)) · \(PactCalendarEngine.shortLabel(for: pact.startDateKey))")
                    .font(PactFonts.interRegular(14))
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            ForEach(pact.amendments) { record in
                HStack {
                    Text(String(format: String(localized: "amend.recordLabelFormat"), record.amendmentNumber))
                        .font(PactFonts.interSemiBold(14))
                        .foregroundStyle(sealColor)
                    Spacer()
                    Text(String(format: String(localized: "amend.fromDayFormat"), record.effectiveDayNumber, PactCalendarEngine.shortLabel(for: record.effectiveDateKey)))
                        .font(PactFonts.interRegular(14))
                        .foregroundStyle(PactPalette.inkSecondary)
                }
                if let original = record.previousGoals {
                    let updated = pact.goalsByDate()(record.effectiveDateKey)
                    ForEach(original) { goal in
                        if let target = updated.first(where: { $0.id == goal.id }), target.targetValue != goal.targetValue {
                            let newGoal = PactCommitmentDraft(title: target.title, kind: target.kind, targetValue: target.targetValue)
                            let goalTitle = PactTaskLibrary.displayTitle(for: goal, in: original)
                            Text(goalTitle + " · " + targetLabel(for: goal) + " → " + targetLabel(for: newGoal))
                                .font(.footnote).foregroundStyle(PactPalette.inkSecondary)
                        }
                    }
                }
            }
        }
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 16, padding: 14)
    }

    private var archivedReadOnlyNotice: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.caption)
                .foregroundStyle(PactPalette.inkMuted)
            Text(String(localized: "archived.readOnlyNotice"))
                .font(PactFonts.interRegular(13))
                .foregroundStyle(PactPalette.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperSheet(fill: PactPalette.paperElevated, border: PactPalette.paperRule, cornerRadius: 14, padding: 14)
        .accessibilityIdentifier("amendArchivedNotice")
    }

    private var cooldownNotice: some View {
        Text(String(format: String(localized: "journal.nextEdit"), PactCalendarEngine.shortLabel(for: pact.nextAmendmentKey)))
            .font(PactFonts.interRegular(13))
            .foregroundStyle(PactPalette.pauseInk)
            .frame(maxWidth: .infinity, alignment: .leading)
            .paperSheet(fill: PactPalette.pauseSoft, border: PactPalette.pauseAmber.opacity(0.35), cornerRadius: 14, padding: 14)
            .accessibilityIdentifier("amendCooldownNotice")
    }

    private var resealSection: some View {
        VStack(spacing: 12) {
            LongPressWaxSealButton(
                sealColor: sealColor,
                label: pact.resolvedEmblem == .initial ? pact.initialLetter : nil,
                systemImage: pact.resolvedEmblem.systemImage,
                hintText: nil,
                accessibilityLabelText: String(localized: "common.save"),
                accessibilityHintText: String(localized: "amend.ruleFooter"),
                accessibilityID: "amendResealButton"
            ) {
                commitAmendment()
            }
            .disabled(!hasChanges || didReseal || !(3...7).contains(drafts.count))
            .opacity(hasChanges ? 1.0 : 0.45)

            Text(String(localized: "amend.ruleFooter"))
                .font(PactFonts.interMedium(13))
                .foregroundStyle(PactPalette.inkSecondary)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("amendRuleFooter")
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    private func adjustTarget(id: UUID, delta: Double) {
        guard let idx = drafts.firstIndex(where: { $0.id == id }) else { return }
        PactHaptics.tick()
        drafts[idx].targetValue = max(drafts[idx].stepValue, drafts[idx].targetValue + delta)
    }

    private func targetLabel(for d: PactCommitmentDraft) -> String {
        switch d.kind {
        case .check: return String(localized: "commitment.type.check")
        case .water: return waterUnit.formatAmount(fromOz: d.targetValue)
        case .pages: return "\(Int(d.targetValue.rounded())) \(String(localized: "unit.pagesShort"))"
        case .minutes: return "\(Int(d.targetValue.rounded())) \(String(localized: "unit.minutesShort"))"
        case .photo: return String(localized: "commitment.type.photo")
        case .avoid: return String(localized: "commitment.type.avoid")
        }
    }

    private func commitAmendment() {
        guard pact.isActive, canAmendNow, !didReseal, hasChanges, (3...7).contains(drafts.count) else { return }
        didReseal = true

        // Update commitments in place where IDs match so historical progress keys stay intact
        let keptIDs = Set(drafts.map(\.id))
        for existing in pact.commitments where !keptIDs.contains(existing.id) {
            modelContext.delete(existing)
        }
        pact.commitments.removeAll { !keptIDs.contains($0.id) }

        for (idx, draft) in drafts.enumerated() {
            if let existing = pact.commitments.first(where: { $0.id == draft.id }) {
                existing.title = draft.title
                existing.kind = draft.kind
                existing.targetValue = draft.targetValue
                existing.stepValue = draft.stepValue
                existing.sortOrder = idx
            } else {
                let created = PactCommitment(
                    id: draft.id,
                    title: draft.title,
                    kind: draft.kind,
                    targetValue: draft.targetValue,
                    stepValue: draft.stepValue,
                    symbolName: draft.symbolName,
                    sortOrder: idx,
                    pact: pact
                )
                pact.commitments.append(created)
                modelContext.insert(created)
            }
        }

        let nextNumber = pact.amendments.count + 1
        var record = PactAmendmentRecord(
            amendmentNumber: nextNumber,
            effectiveDateKey: tomorrowKey,
            effectiveDayNumber: min(pact.targetDays, snapshot.currentDayNumber + 1),
            reason: reasonText.trimmingCharacters(in: .whitespacesAndNewlines),
            summary: drafts.map(\.title).joined(separator: ", ")
        )
        record.previousGoals = originalSnapshot
        var history = pact.amendments
        history.append(record)
        pact.amendments = history
        pact.lastAmendedDateKey = snapshot.todayDateKey
        try? modelContext.save()

        PactTelemetry.track("pact_amended", properties: [
            "amendment_number": nextNumber,
            "commitments_count": drafts.count
        ])
        dismiss()
    }
}
