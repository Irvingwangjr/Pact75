import SwiftUI
import SwiftData
import UIKit

/// Screen 31 — Private dated photo mosaic ("Little moments").
/// Loads real local images from `PactPhotoStore`, supports Day Detail inspection,
/// graceful empty state, and explicit missing-file handling.
struct PrivatePhotoAlbumView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Bindable var pact: Pact
    let onOpenPaywall: () -> Void

    @State private var inspectedCell: PactDayCell?

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        let snapshot = self.snapshot
        let items = PactPhotoAlbumBuilder.items(for: pact, snapshot: snapshot)
        let missingCount = items.filter(\.isMissingFile).count

        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(String(localized: "album.title"))
                            .font(PactFonts.frauncesBold(34))
                            .foregroundStyle(PactPalette.inkPrimary)
                            .accessibilityIdentifier("photoAlbumTitle")

                        if !items.isEmpty {
                            Text(items.count == 1
                                 ? String(localized: "album.savedPageSingle")
                                 : String(format: String(localized: "album.savedPagesCountFormat"), items.count))
                                .font(PactFonts.interRegular(15))
                                .foregroundStyle(PactPalette.inkSecondary)
                                .monospacedDigit()
                        }
                    }

                    if missingCount > 0 {
                        HStack(spacing: 8) {
                            Image(systemName: "photo.badge.exclamationmark")
                                .font(.subheadline)
                                .foregroundStyle(PactPalette.pauseAmber)
                            Text(String(localized: "album.missingFileBanner"))
                                .font(PactFonts.interRegular(13))
                                .foregroundStyle(PactPalette.pauseInk)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .paperSheet(
                            fill: PactPalette.pauseSoft,
                            border: PactPalette.pauseAmber.opacity(0.35),
                            cornerRadius: 14,
                            padding: 12
                        )
                        .accessibilityIdentifier("photoAlbumMissingBanner")
                    }

                    if items.isEmpty {
                        emptyStateView
                    } else {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                                Button {
                                    PactHaptics.tick()
                                    inspectedCell = item.cell
                                } label: {
                                    mosaicTile(item: item, index: index)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("photoMosaicTile_\(item.dateKey)")
                            }
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .navigationTitle(String(localized: "tab.journey"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.done")) {
                        dismiss()
                    }
                    .foregroundStyle(PactPalette.waxTerracotta)
                    .accessibilityIdentifier("photoAlbumCloseButton")
                }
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
        .preferredColorScheme(.light)
    }

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(PactPalette.waxTerracottaSoft)
                    .frame(width: 64, height: 64)
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(PactPalette.waxTerracotta)
            }

            Text(String(localized: "album.emptyTitle"))
                .font(PactTypography.sectionHeading)
                .foregroundStyle(PactPalette.inkPrimary)
                .multilineTextAlignment(.center)

            Text(String(localized: "album.emptyBody"))
                .font(PactFonts.interRegular(14))
                .foregroundStyle(PactPalette.inkSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity)
        .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 18, padding: 24)
        .padding(.top, 12)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("photoAlbumEmptyState")
    }

    private func mosaicTile(item: PactPhotoAlbumItem, index: Int) -> some View {
        let tilt: Double = reduceMotion ? 0 : (index % 3 == 0 ? -1.6 : (index % 3 == 1 ? 1.6 : 0))
        return PrivatePhotoMosaicTile(item: item, tilt: tilt)
    }
}

/// Per-tile state keeps image I/O out of body evaluation and unrelated album updates.
private struct PrivatePhotoMosaicTile: View {
    let item: PactPhotoAlbumItem
    let tilt: Double
    @State private var thumbnail: UIImage?
    @State private var loadFailed = false

    var body: some View {
        VStack(spacing: 8) {
            if let img = thumbnail {
                Color.clear
                    .frame(height: 112)
                    .overlay {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                    }
                    .clipped()
            } else if !item.isMissingFile && !loadFailed {
                Rectangle()
                    .fill(PactPalette.paperElevated)
                    .frame(height: 112)
                    .accessibilityHidden(true)
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "photo.badge.exclamationmark")
                        .font(.system(size: 22, weight: .regular))
                        .foregroundStyle(PactPalette.inkMuted)
                    Text(String(localized: "album.missingFileShort"))
                        .font(PactFonts.interRegular(11))
                        .foregroundStyle(PactPalette.inkMuted)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 6)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 112)
                .background(PactPalette.paperElevated)
                .overlay(
                    Rectangle()
                        .stroke(PactPalette.paperRule, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                )
                .accessibilityIdentifier("photoMosaicMissing_\(item.dateKey)")
            }

            Text(PactCalendarEngine.shortLabel(for: item.dateKey))
                .font(PactFonts.caveatBold(22))
                .foregroundStyle(PactPalette.waxTerracotta)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.bottom, 4)
        }
        .padding(6)
        .background(PactPalette.paperCard)
        .overlay(
            Rectangle()
                .strokeBorder(PactPalette.paperRule, lineWidth: 1)
        )
        .rotationEffect(.degrees(tilt))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            item.isMissingFile || loadFailed
            ? "\(PactCalendarEngine.weekdayFullDateLabel(for: item.dateKey)), \(String(localized: "album.missingFileShort"))"
            : PactCalendarEngine.weekdayFullDateLabel(for: item.dateKey)
        )
        .task(id: "\(item.filename)|\(item.isMissingFile)") {
            thumbnail = nil
            loadFailed = false
            guard !item.isMissingFile else { return }
            let image = await PactPhotoStore.loadThumbnail(named: item.filename)
            guard !Task.isCancelled else { return }
            thumbnail = image
            loadFailed = image == nil
        }
    }
}

/// Screen 40 — Finished Journal Closing Page ("Last page") + Tactile Reduced-Motion-Safe Local Archive.
struct ClosingPageView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @AppStorage("journalCover") private var coverIndex: Int = 0

    @Bindable var pact: Pact
    let onOpenShareCard: () -> Void
    let onOpenPaywall: () -> Void
    let onRequestNewPact: () -> Void
    var onDidArchive: (() -> Void)? = nil

    @State private var showingLetter: Bool = false
    @State private var showingAlbum: Bool = false
    @State private var archiveSettled: Bool = false
    @State private var showingArchiveSaveError = false
    @State private var archiveCardScale: CGFloat = 1.0
    @State private var archiveCardOffsetY: CGFloat = 0

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    private var canArchiveNow: Bool {
        snapshot.canArchive(isActive: pact.isActive)
    }

    private var hasLetter: Bool {
        !pact.letterToDay75.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var photoCount: Int {
        // Closing only needs the number of saved records, not their disk availability.
        PactPhotoAlbumBuilder.items(for: pact, snapshot: snapshot, fileExists: { _ in true }).count
    }

    private var coverAssetName: String {
        keepsakeCovers[keepsakeCovers.indices.contains(coverIndex) ? coverIndex : 0]
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        archedArtworkHeader
                            .scaleEffect(reduceMotion ? 1.0 : archiveCardScale)
                            .offset(y: reduceMotion ? 0 : archiveCardOffsetY)

                        VStack(spacing: 6) {
                            Text(String(format: String(localized: "closing.dayHeadlineFormat"), pact.targetDays))
                                .font(PactFonts.frauncesBold(38))
                                .monospacedDigit()
                                .foregroundStyle(PactPalette.inkPrimary)
                                .accessibilityIdentifier("closingDayHeadline")

                            Text(String(localized: "closing.hereYouAre"))
                                .font(PactFonts.frauncesItalic(36))
                                .foregroundStyle(PactPalette.waxTerracotta)

                            Text(String(localized: "closing.subtitle"))
                                .font(PactFonts.interRegular(15))
                                .foregroundStyle(PactPalette.inkSecondary)
                                .padding(.top, 4)

                            Text("\(String(format: String(localized: "journey.sealsCountPartFormat"), snapshot.completedDaysCount)) \(String(localized: "journey.collectedWord"))")
                                .font(PactFonts.interMedium(13))
                                .monospacedDigit()
                                .foregroundStyle(PactPalette.inkMuted)
                        }
                        .multilineTextAlignment(.center)

                        if pact.isArchived {
                            HStack(spacing: 10) {
                                Image(systemName: "books.vertical.fill")
                                    .foregroundStyle(PactPalette.sageForest)
                                Text(String(localized: "closing.archivedBanner"))
                                    .font(PactFonts.interMedium(13))
                                    .foregroundStyle(PactPalette.sageInk)
                                Spacer()
                            }
                            .paperSheet(
                                fill: PactPalette.sageSoft,
                                border: PactPalette.sageForest.opacity(0.35),
                                cornerRadius: 14,
                                padding: 12
                            )
                            .transition(.opacity)
                            .accessibilityIdentifier("closingArchivedConfirmation")
                        }

                        keepsakeLinksList
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                }

                bottomActionArea
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
                    .padding(.bottom, 16)
                    .background(PactPalette.paperCanvas)
            }
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .navigationTitle(String(localized: "journal.closing"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.done")) {
                        dismiss()
                    }
                    .foregroundStyle(PactPalette.inkPrimary)
                    .accessibilityIdentifier("closingPageCloseButton")
                }
            }
            .sheet(isPresented: $showingLetter) {
                OpenedDayOneLetterSheet(pact: pact)
            }
            .sheet(isPresented: $showingAlbum) {
                PrivatePhotoAlbumView(pact: pact, onOpenPaywall: {
                    showingAlbum = false
                    onOpenPaywall()
                })
            }
            .alert(String(localized: "archive.saveError"), isPresented: $showingArchiveSaveError) {
                Button(String(localized: "common.close"), role: .cancel) { }
            }
            .onAppear {
                archiveSettled = pact.isArchived
            }
        }
        .preferredColorScheme(.light)
    }

    private var archedArtworkHeader: some View {
        let arch = UnevenRoundedRectangle(
            topLeadingRadius: 160,
            bottomLeadingRadius: 12,
            bottomTrailingRadius: 12,
            topTrailingRadius: 160,
            style: .continuous
        )

        return ZStack(alignment: .bottom) {
            Color.clear
                .frame(height: 196)
                .overlay {
                    Image(coverAssetName)
                        .resizable()
                        .scaledToFill()
                }
                .clipShape(arch)
                .overlay(arch.strokeBorder(PactPalette.paperRule, lineWidth: 1))
                .accessibilityHidden(true)

            if archiveSettled && snapshot.completedDaysCount > 0 {
                WaxSealView(
                    size: 62,
                    color: PactPalette.waxTerracotta,
                    label: "\(snapshot.completedDaysCount)",
                    italicLabel: true,
                    seed: snapshot.completedDaysCount
                )
                .offset(y: 26)
                .transition(reduceMotion ? .opacity : .scale(scale: 1.3).combined(with: .opacity))
            }
        }
        .padding(.bottom, archiveSettled && snapshot.completedDaysCount > 0 ? 22 : 0)
    }

    private var keepsakeLinksList: some View {
        let photoCount = self.photoCount
        return VStack(spacing: 0) {
            if hasLetter {
                Button {
                    PactHaptics.letterOpen()
                    showingLetter = true
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "envelope.open.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(PactPalette.waxTerracotta)
                            .frame(width: 34, height: 34)
                            .background(PactPalette.waxTerracottaSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        Text(String(localized: "closing.readLetter"))
                            .font(PactFonts.interSemiBold(15))
                            .foregroundStyle(PactPalette.inkPrimary)

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(PactPalette.inkMuted)
                    }
                    .padding(.vertical, 14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("closingReadLetterRow")

                Divider().overlay(PactPalette.paperRule)
            }

            Button {
                PactHaptics.tick()
                showingAlbum = true
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 18))
                        .foregroundStyle(PactPalette.waxTerracotta)
                        .frame(width: 34, height: 34)
                        .background(PactPalette.waxTerracottaSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "closing.lookPhotos"))
                            .font(PactFonts.interSemiBold(15))
                            .foregroundStyle(PactPalette.inkPrimary)
                        if photoCount > 0 {
                            Text(photoCount == 1
                                 ? String(localized: "album.savedPageSingle")
                                 : String(format: String(localized: "album.savedPagesCountFormat"), photoCount))
                                .font(PactFonts.interRegular(12))
                                .foregroundStyle(PactPalette.inkSecondary)
                                .monospacedDigit()
                        }
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PactPalette.inkMuted)
                }
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("closingPhotosRow")

            Divider().overlay(PactPalette.paperRule)
        }
    }

    @ViewBuilder
    private var bottomActionArea: some View {
        VStack(spacing: 10) {
            if canArchiveNow {
                Button {
                    performArchive()
                } label: {
                    Text(String(localized: "closing.archiveCTA"))
                        .font(PactFonts.interSemiBold(16))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 54)
                        .background(PactPalette.waxTerracotta, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("archivePactButton")
            } else if pact.isArchived {
                Button {
                    PactHaptics.tap()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        onRequestNewPact()
                    }
                } label: {
                    Text(String(localized: "closing.startNewPact"))
                        .font(PactFonts.interSemiBold(16))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 54)
                        .background(PactPalette.waxTerracotta, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("closingStartNewPactButton")
            } else {
                Text(String(format: String(localized: "closing.notEligibleNoticeFormat"), PactCalendarEngine.shortLabel(for: snapshot.projectedEndDateKey)))
                    .font(PactFonts.interRegular(13))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("closingNotEligibleNotice")
            }

            Button {
                PactHaptics.tick()
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    onOpenShareCard()
                }
            } label: {
                Text(String(localized: "closing.makeKeepsake"))
                    .font(PactFonts.interSemiBold(15))
                    .foregroundStyle(PactPalette.waxTerracotta)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("closingShareCardButton")
        }
    }

    private func performArchive() {
        guard canArchiveNow else { return }
        let wasActive = pact.isActive
        pact.isActive = false
        do {
            try modelContext.save()
        } catch {
            // Restore only our mutation; don't roll back unrelated pending journal edits.
            pact.isActive = wasActive
            showingArchiveSaveError = true
            return
        }
        PactHaptics.envelopeSeal()

        if !pact.isSample {
            PactTelemetry.track("pact_archived", properties: [
                "target_days": pact.targetDays,
                "completed_days": snapshot.completedDaysCount
            ])
        }

        if reduceMotion {
            withAnimation(PactMotion.reduceMotionFade) {
                archiveSettled = true
            }
        } else {
            withAnimation(.easeInOut(duration: 0.16)) {
                archiveCardScale = 0.94
                archiveCardOffsetY = 8
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(PactMotion.sealSuccessSpring) {
                    archiveCardScale = 1.0
                    archiveCardOffsetY = 0
                    archiveSettled = true
                }
            }
        }

        onDidArchive?()
    }
}

/// Shared read-only Day 1 Letter sheet accessible from both Closing Page and Pacts shelf.
struct OpenedDayOneLetterSheet: View {
    @Environment(\.dismiss) private var dismiss
    let pact: Pact

    private var sealColor: Color {
        PactPalette.color(forHex: pact.sealColorHex)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                PactCanvasBackground(theme: .editorial)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack {
                            WaxSealView(
                                size: 54,
                                color: sealColor,
                                label: pact.resolvedEmblem == .initial ? pact.initialLetter : nil,
                                italicLabel: true,
                                systemImage: pact.resolvedEmblem.systemImage,
                                isSoftGirl: false,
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
                        dismiss()
                    }
                    .foregroundStyle(sealColor)
                    .accessibilityIdentifier("openedLetterCloseButton")
                }
            }
        }
        .preferredColorScheme(.light)
        .presentationDetents([.medium, .large])
    }
}
