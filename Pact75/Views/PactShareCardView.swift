import SwiftUI
import UIKit

enum PactShareCardLayout: String, CaseIterable, Identifiable, Equatable {
    case postcard
    case seaBlue

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .postcard: return String(localized: "share.layout.postcard")
        case .seaBlue: return String(localized: "share.layout.seaBlue")
        }
    }

    var accessibilityID: String {
        switch self {
        case .postcard: return "shareLayout_postcard"
        case .seaBlue: return "shareLayout_seaBlue"
        }
    }
}

/// Strictly public, privacy-safe payload for the 4:5 illustrated milestone share card.
/// Structurally excludes pact title, personal identity, notes, photos, letters, mood, and dates.
struct PactShareCardModel: Equatable {
    let sealedCount: Int
    let layout: PactShareCardLayout
    let coverIndex: Int

    static let logicalSize = CGSize(width: 360, height: 450)
    static let exportScale: CGFloat = 3.0
    static let expectedPixelSize = CGSize(width: 1080, height: 1350)

    init(sealedCount: Int, layout: PactShareCardLayout = .postcard, coverIndex: Int = 0) {
        self.sealedCount = max(0, sealedCount)
        self.layout = layout
        self.coverIndex = keepsakeCovers.indices.contains(coverIndex) ? coverIndex : 0
    }

    init(snapshot: PactSnapshot, layout: PactShareCardLayout = .postcard, coverIndex: Int = 0) {
        // Strictly use earned completed days (never currentDayNumber) to prevent premature seals.
        self.init(sealedCount: snapshot.completedDaysCount, layout: layout, coverIndex: coverIndex)
    }

    /// Share export is only permitted when at least 1 full unpaused day has been sealed.
    var canExport: Bool {
        sealedCount > 0
    }

    /// Always resolves to bundled illustration assets (never user photo files).
    var artworkName: String {
        switch layout {
        case .postcard:
            return keepsakeCovers[coverIndex]
        case .seaBlue:
            return "JournalSky"
        }
    }

    var cardBackgroundColor: Color {
        switch layout {
        case .postcard: return Color(pactHex: "#FFFDF6")
        case .seaBlue: return Color(pactHex: "#D0E7FA")
        }
    }

    var cardBorderColor: Color {
        switch layout {
        case .postcard: return PactPalette.paperRule
        case .seaBlue: return Color(pactHex: "#B3D3EE")
        }
    }

    var headlineText: String {
        if sealedCount == 0 {
            return String(localized: "share.zeroSealHeadline")
        } else if sealedCount == 1 {
            return String(localized: "share.oneDaySealed")
        } else {
            return String(format: String(localized: "share.daysSealedFormat"), sealedCount)
        }
    }

    var sharePreviewTitle: String {
        headlineText
    }
}

/// Canonical 360x450 logical canvas (rendered at 3x -> exact 1080x1350 px 4:5 output).
/// Used identically for both live preview and exported PNG/UIImage.
struct PactShareCardCanvas: View {
    let model: PactShareCardModel

    private let artHeight: CGFloat = 178
    private let sealSize: CGFloat = 96

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                Image(model.artworkName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: PactShareCardModel.logicalSize.width, height: artHeight)
                    .clipped()
                    .accessibilityHidden(true)

                // Wax seal (or empty dashed imprint when 0 seals earned) straddling the art/paper seam
                Group {
                    if model.canExport {
                        WaxSealView(
                            size: sealSize,
                            color: PactPalette.waxTerracotta,
                            label: "\(model.sealedCount)",
                            italicLabel: true,
                            seed: model.sealedCount
                        )
                    } else {
                        Circle()
                            .fill(model.cardBackgroundColor)
                            .frame(width: sealSize - 8, height: sealSize - 8)
                            .overlay(
                                Circle()
                                    .stroke(
                                        PactPalette.waxTerracotta.opacity(0.6),
                                        style: StrokeStyle(lineWidth: 2, dash: [5, 5])
                                    )
                            )
                    }
                }
                .offset(y: sealSize * 0.44)
            }
            .padding(.bottom, sealSize * 0.44)

            Spacer(minLength: 14)

            VStack(spacing: 14) {
                Text(model.headlineText)
                    .font(PactFonts.frauncesBold(34))
                    .monospacedDigit()
                    .foregroundStyle(PactPalette.inkPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 24)
                    .accessibilityIdentifier("shareCardHeadline")

                Text("Pact75")
                    .font(PactFonts.caveatBold(30))
                    .foregroundStyle(PactPalette.waxTerracotta)
                    .rotationEffect(.degrees(-2))
            }

            Spacer(minLength: 26)
        }
        .frame(width: PactShareCardModel.logicalSize.width, height: PactShareCardModel.logicalSize.height)
        .background(model.cardBackgroundColor)
        .overlay(
            Rectangle()
                .strokeBorder(model.cardBorderColor, lineWidth: 1.5)
        )
        .clipped()
    }
}

enum PactShareCardRenderer {
    /// Renders the exact 1080x1350 (4:5) image from `PactShareCardCanvas`.
    /// Returns `nil` when `model.sealedCount == 0` so a zero-seal card is never exported.
    @MainActor
    static func renderImage(for model: PactShareCardModel) -> UIImage? {
        guard model.canExport else { return nil }
        let renderer = ImageRenderer(content: PactShareCardCanvas(model: model))
        renderer.scale = PactShareCardModel.exportScale
        renderer.proposedSize = ProposedViewSize(PactShareCardModel.logicalSize)
        return renderer.uiImage
    }
}

/// Screen 38 — Illustrated Postcard / Sea blue 4:5 Share Card Preview & Exporter.
struct PactShareCardSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("journalCover") private var coverIndex: Int = 0

    let pact: Pact
    @State private var selectedLayout: PactShareCardLayout
    @State private var renderedImage: UIImage?

    init(pact: Pact, initialLayout: PactShareCardLayout = .postcard) {
        self.pact = pact
        _selectedLayout = State(initialValue: initialLayout)
    }

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    private var model: PactShareCardModel {
        PactShareCardModel(snapshot: snapshot, layout: selectedLayout, coverIndex: coverIndex)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Spacer(minLength: 4)

                // Exact same 360x450 canvas scaled proportionally so preview == 1080x1350 export
                GeometryReader { geo in
                    let scale = min(
                        geo.size.width / PactShareCardModel.logicalSize.width,
                        geo.size.height / PactShareCardModel.logicalSize.height
                    )
                    PactShareCardCanvas(model: model)
                        .scaleEffect(scale)
                        .frame(width: geo.size.width, height: geo.size.height)
                }
                .frame(maxWidth: 316)
                .aspectRatio(4.0 / 5.0, contentMode: .fit)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("shareCardCanvas")

                layoutSwitcher
                    .padding(.horizontal, 24)

                Text(model.canExport
                     ? String(localized: "share.privacyCaption")
                     : String(localized: "share.zeroSealBody"))
                    .font(PactFonts.interRegular(13))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                    .accessibilityIdentifier(model.canExport ? "sharePrivacyCaption" : "shareZeroSealNotice")

                Spacer(minLength: 8)

                if model.canExport, let renderedImage {
                    ShareLink(
                        item: Image(uiImage: renderedImage),
                        preview: SharePreview(
                            model.sharePreviewTitle,
                            image: Image(uiImage: renderedImage)
                        )
                    ) {
                        HStack(spacing: 8) {
                            Text(String(localized: "share.exportCardCTA"))
                                .font(PactFonts.interSemiBold(16))
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 54)
                        .background(PactPalette.waxTerracotta, in: Capsule())
                    }
                    .padding(.horizontal, 24)
                    .accessibilityIdentifier("shareExportButton")
                } else {
                    Button {} label: {
                        HStack(spacing: 8) {
                            Text(String(localized: "share.exportCardCTA"))
                                .font(PactFonts.interSemiBold(16))
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 54)
                        .background(PactPalette.waxTerracotta.opacity(0.4), in: Capsule())
                    }
                    .disabled(true)
                    .padding(.horizontal, 24)
                    .accessibilityIdentifier("shareExportButton")
                }
            }
            .padding(.bottom, 16)
            .background(PactPalette.paperCanvas.ignoresSafeArea())
            .navigationTitle(String(localized: "share.sheetTitle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "common.done")) {
                        dismiss()
                    }
                    .foregroundStyle(PactPalette.inkPrimary)
                    .accessibilityIdentifier("shareCardCloseButton")
                }
            }
            .onAppear {
                refreshRenderedImage()
            }
            .onChange(of: selectedLayout) { _, _ in
                refreshRenderedImage()
            }
            .onChange(of: coverIndex) { _, _ in
                refreshRenderedImage()
            }
        }
        .preferredColorScheme(.light)
    }

    private var layoutSwitcher: some View {
        HStack(spacing: 4) {
            ForEach(PactShareCardLayout.allCases) { layout in
                let isSelected = (selectedLayout == layout)
                Button {
                    guard selectedLayout != layout else { return }
                    PactHaptics.selection()
                    selectedLayout = layout
                } label: {
                    Text(layout.localizedTitle)
                        .font(isSelected ? PactFonts.interSemiBold(14) : PactFonts.interMedium(14))
                        .foregroundStyle(isSelected ? .white : PactPalette.inkPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background(
                            isSelected ? PactPalette.waxTerracotta : Color.clear,
                            in: Capsule()
                        )
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(layout.accessibilityID)
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .padding(4)
        .background(PactPalette.waxTerracottaSoft, in: Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shareLayoutPicker")
    }

    @MainActor
    private func refreshRenderedImage() {
        renderedImage = PactShareCardRenderer.renderImage(for: model)
    }
}
