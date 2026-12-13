import SwiftUI
import UIKit

enum PactShareCardLayout: String, CaseIterable, Identifiable, Equatable {
    case sweetPromise
    case postcard
    case seaBlue

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .sweetPromise: return String(localized: "share.layout.sweetPromise")
        case .postcard: return String(localized: "share.layout.postcard")
        case .seaBlue: return String(localized: "share.layout.seaBlue")
        }
    }

    var accessibilityID: String {
        switch self {
        case .sweetPromise: return "shareLayout_sweetPromise"
        case .postcard: return "shareLayout_postcard"
        case .seaBlue: return "shareLayout_seaBlue"
        }
    }
}

/// Strictly public, privacy-safe payload for the 4:5 illustrated milestone share card.
/// Structurally excludes pact title, personal identity, notes, photos, letters, mood, and dates.
struct PactShareCardModel: Equatable {
    let sealedCount: Int
    let totalDays: Int
    let isConsecutiveFromDayOne: Bool
    let layout: PactShareCardLayout
    let coverIndex: Int

    static let logicalSize = CGSize(width: 360, height: 450)
    static let exportScale: CGFloat = 3.0
    static let expectedPixelSize = CGSize(width: 1080, height: 1350)

    init(
        sealedCount: Int,
        totalDays: Int = 75,
        isConsecutiveFromDayOne: Bool = true,
        layout: PactShareCardLayout = .sweetPromise,
        coverIndex: Int = 0
    ) {
        let sanitizedCount = max(0, sealedCount)
        let sanitizedTotal = max(1, totalDays)
        self.sealedCount = sanitizedCount
        self.totalDays = sanitizedTotal
        self.isConsecutiveFromDayOne = sanitizedCount > 0 && isConsecutiveFromDayOne
        self.layout = layout
        self.coverIndex = keepsakeCovers.indices.contains(coverIndex) ? coverIndex : 0
    }

    init(
        snapshot: PactSnapshot,
        layout: PactShareCardLayout = .sweetPromise,
        coverIndex: Int = 0
    ) {
        // Strictly use earned completed days (never currentDayNumber) over real pact duration.
        let earned = max(0, snapshot.completedDaysCount)
        let duration = snapshot.cells.isEmpty ? max(1, snapshot.targetDays) : snapshot.cells.count
        let prefixCells = snapshot.cells.prefix(earned)
        let hasContiguousPrefix = earned > 0
            && snapshot.cells.count >= earned
            && prefixCells.enumerated().allSatisfy { index, cell in
                cell.dayNumber == index + 1 && cell.state == .completed
            }
        // PactCalendarEngine omits paused dates from snapshot.cells, so require contiguous calendar days
        // from snapshot.startDateKey through the last earned seal (pauses before/at Day 1..last fail).
        let isConsecutive: Bool
        if hasContiguousPrefix,
           let firstCell = prefixCells.first,
           let lastCell = prefixCells.last,
           firstCell.dateKey == snapshot.startDateKey,
           PactCalendarEngine.date(from: snapshot.startDateKey) != nil,
           PactCalendarEngine.date(from: lastCell.dateKey) != nil {
            let strictlyIncreasingDates = zip(prefixCells, prefixCells.dropFirst()).allSatisfy {
                $0.dateKey < $1.dateKey
            }
            let calendarSpan = PactCalendarEngine.calendarDaysBetween(snapshot.startDateKey, lastCell.dateKey)
            isConsecutive = strictlyIncreasingDates && calendarSpan == earned - 1
        } else {
            isConsecutive = false
        }
        self.init(
            sealedCount: earned,
            totalDays: duration,
            isConsecutiveFromDayOne: isConsecutive,
            layout: layout,
            coverIndex: coverIndex
        )
    }

    /// Share export is only permitted when at least 1 full unpaused day has been sealed.
    var canExport: Bool {
        sealedCount > 0
    }

    /// Celebratory Sweet Promise heart artwork is shown only once at least 1 seal is earned.
    var showsCelebratoryHeartArtwork: Bool {
        layout == .sweetPromise && canExport
    }

    /// Always resolves to bundled illustration assets (never user photo files).
    var artworkName: String {
        switch layout {
        case .sweetPromise:
            return "SweetPromisePaper"
        case .postcard:
            return keepsakeCovers[coverIndex]
        case .seaBlue:
            return "JournalSky"
        }
    }

    var cardBackgroundColor: Color {
        switch layout {
        case .sweetPromise: return Color(pactHex: "#FCE3EC")
        case .postcard: return Color(pactHex: "#FFFDF6")
        case .seaBlue: return Color(pactHex: "#D0E7FA")
        }
    }

    var cardBorderColor: Color {
        switch layout {
        case .sweetPromise: return Color(pactHex: "#F2BFD2")
        case .postcard: return PactPalette.paperRule
        case .seaBlue: return Color(pactHex: "#B3D3EE")
        }
    }

    var headlineText: String {
        if sealedCount == 0 {
            return String(localized: "share.zeroSealHeadline")
        }
        switch layout {
        case .sweetPromise:
            if isConsecutiveFromDayOne {
                return String(format: String(localized: "share.sweet.consecutiveHeadlineFormat"), sealedCount, totalDays)
            } else {
                return String(format: String(localized: "share.sweet.sealsFractionFormat"), sealedCount, totalDays)
            }
        case .postcard, .seaBlue:
            if sealedCount == 1 {
                return String(localized: "share.oneDaySealed")
            } else {
                return String(format: String(localized: "share.daysSealedFormat"), sealedCount)
            }
        }
    }

    /// Handwritten annotation for Sweet Promise cards; nil when zero seals or non-Sweet layouts.
    var sweetCaptionText: String? {
        guard layout == .sweetPromise, canExport else { return nil }
        guard isConsecutiveFromDayOne else {
            if sealedCount == 1 {
                return String(localized: "share.sweet.caption.sealsEarnedOne")
            }
            return String(format: String(localized: "share.sweet.caption.sealsEarnedFormat"), sealedCount)
        }
        if sealedCount >= totalDays {
            return String(localized: "share.sweet.caption.complete")
        }
        switch sealedCount {
        case 1:
            return String(localized: "share.sweet.caption.dayOne")
        case 7:
            return String(localized: "share.sweet.caption.oneWeek")
        case 14:
            return String(localized: "share.sweet.caption.twoWeeks")
        case 30:
            return String(localized: "share.sweet.caption.thirtyDays")
        default:
            return String(localized: "share.sweet.caption.steady")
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
    private let sweetRaspberryShadow = Color(pactHex: "#DB215D")
    private let sweetDarkCherry = Color(pactHex: "#7D0626")

    var body: some View {
        Group {
            if model.layout == .sweetPromise {
                sweetPromiseCanvas
            } else {
                classicPostcardCanvas
            }
        }
        .frame(width: PactShareCardModel.logicalSize.width, height: PactShareCardModel.logicalSize.height)
        .clipped()
        // Freeze only the fixed-format 360x450 artwork canvas so preview and 1080x1350 export match identically across Dynamic Type settings.
        .dynamicTypeSize(.large)
    }

    @ViewBuilder
    private var sweetPromiseCanvas: some View {
        let size = PactShareCardModel.logicalSize
        if model.showsCelebratoryHeartArtwork {
            ZStack {
                Image(model.artworkName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size.width, height: size.height)
                    .clipped()
                    .accessibilityHidden(true)

                // Top band reserved for expressive white bold italic serif headline + crisp raspberry shadow clearing the tape
                ZStack {
                    sweetPromiseHeadlineText(color: sweetRaspberryShadow)
                        .lineLimit(1)
                        .minimumScaleFactor(0.52)
                        .padding(.horizontal, 14)
                        .offset(x: 3, y: 4)
                        .accessibilityHidden(true)

                    sweetPromiseHeadlineText(color: .white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.52)
                        .padding(.horizontal, 14)
                        .accessibilityLabel(model.headlineText)
                        .accessibilityIdentifier("shareCardHeadline")
                }
                .frame(width: size.width, alignment: .center)
                .position(x: size.width / 2, y: size.height * 0.14 + 1)

                if let caption = model.sweetCaptionText {
                    Text(caption)
                        .font(PactFonts.caveatBold(29))
                        .foregroundStyle(sweetDarkCherry)
                        .multilineTextAlignment(.center)
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                        .frame(width: size.width - 40)
                        .position(x: size.width / 2, y: size.height * 0.89)
                        .accessibilityIdentifier("shareCardCaption")
                }

                Text("Pact75")
                    .font(.custom("Inter-Bold", size: 13.5))
                    .tracking(-0.2)
                    .foregroundStyle(sweetDarkCherry)
                    .position(x: size.width / 2, y: size.height * 0.96)
                    .accessibilityHidden(true)
            }
        } else {
            // Zero earned seals: quiet blush-pink paper without the celebratory red heart reward.
            ZStack {
                model.cardBackgroundColor

                VStack(spacing: 22) {
                    Spacer(minLength: 32)

                    Circle()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: sealSize - 8, height: sealSize - 8)
                        .overlay(
                            Circle()
                                .stroke(
                                    sweetDarkCherry.opacity(0.45),
                                    style: StrokeStyle(lineWidth: 2, dash: [5, 5])
                                )
                        )
                        .accessibilityHidden(true)

                    Text(model.headlineText)
                        .font(PactFonts.frauncesBold(30))
                        .foregroundStyle(sweetDarkCherry)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 28)
                        .accessibilityIdentifier("shareCardHeadline")

                    Spacer(minLength: 48)
                }

                Text("Pact75")
                    .font(.custom("Inter-Bold", size: 13.5))
                    .tracking(-0.2)
                    .foregroundStyle(sweetDarkCherry)
                    .position(x: size.width / 2, y: size.height * 0.96)
                    .accessibilityHidden(true)
            }
            .overlay(
                Rectangle()
                    .strokeBorder(model.cardBorderColor, lineWidth: 1.5)
            )
        }
    }

    private func sweetPromiseHeadlineParts() -> (prefix: String, number: String, unit: String) {
        let number = "\(model.sealedCount)"
        guard model.isConsecutiveFromDayOne else {
            return ("", number, "")
        }
        let format = String(localized: "share.sweet.consecutiveHeadlineFormat")
        guard let firstRange = format.range(of: "%d") else {
            return ("", number, "")
        }
        let prefix = String(format[..<firstRange.lowerBound]).trimmingCharacters(in: .whitespaces)
        let afterFirst = String(format[firstRange.upperBound...])
        let unit: String
        if let slashRange = afterFirst.range(of: "/") {
            unit = String(afterFirst[..<slashRange.lowerBound]).trimmingCharacters(in: .whitespaces)
        } else {
            unit = ""
        }
        return (prefix, number, unit)
    }

    private func sweetPromiseHeadlineText(color: Color) -> Text {
        let parts = sweetPromiseHeadlineParts()
        let isCJK = PactFonts.isCJK
        let heroNumberSize: CGFloat = 103
        let secondarySize: CGFloat = 57
        let cjkLabelSize: CGFloat = 40

        let prefixFont: Font = isCJK ? PactFonts.frauncesBold(cjkLabelSize) : PactFonts.latinBoldItalic(secondarySize)
        let numberFont: Font = PactFonts.latinBoldItalic(heroNumberSize)
        let unitFont: Font = isCJK ? PactFonts.frauncesBold(cjkLabelSize) : PactFonts.latinBoldItalic(secondarySize)
        let denomFont: Font = PactFonts.latinBoldItalic(secondarySize)

        var runs: [Text] = []
        if !parts.prefix.isEmpty {
            let sep = isCJK ? "\u{200A}" : "\u{2009}"
            runs.append(
                Text(parts.prefix + sep)
                    .font(prefixFont)
                    .tracking(isCJK ? 0 : -1.8)
                    .foregroundStyle(color)
            )
        }

        runs.append(
            Text(parts.number)
                .font(numberFont)
                .tracking(-3.8)
                .foregroundStyle(color)
        )

        if !parts.unit.isEmpty {
            let leadSep = isCJK ? "\u{200A}" : " "
            runs.append(
                Text(leadSep + parts.unit)
                    .font(unitFont)
                    .foregroundStyle(color)
            )
        }

        let slashPart = isCJK ? " / \(model.totalDays)" : "\u{2009}/\u{200A}\(model.totalDays)"
        runs.append(
            Text(slashPart)
                .font(denomFont)
                .tracking(-1.8)
                .foregroundStyle(color)
        )

        return runs.dropFirst().reduce(runs[0], +)
    }

    private var classicPostcardCanvas: some View {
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
        .background(model.cardBackgroundColor)
        .overlay(
            Rectangle()
                .strokeBorder(model.cardBorderColor, lineWidth: 1.5)
        )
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

/// Screen 38 — Illustrated Sweet Promise / Postcard / Sea blue 4:5 Share Card Preview & Exporter.
struct PactShareCardSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("journalCover") private var coverIndex: Int = 0

    let pact: Pact
    @State private var selectedLayout: PactShareCardLayout
    @State private var renderedImage: UIImage?

    init(pact: Pact, initialLayout: PactShareCardLayout = .sweetPromise) {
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
                        .font(isSelected ? PactFonts.interSemiBold(13) : PactFonts.interMedium(13))
                        .foregroundStyle(isSelected ? .white : PactPalette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 6)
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
