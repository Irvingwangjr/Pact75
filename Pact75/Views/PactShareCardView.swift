import SwiftUI

/// 4:5 Soft Journal Wax-Seal Milestone Share Card (Issue #2.2).
/// Hero WaxSealView (~35% of card width) + bold "Day X of 75" centerpiece — Instagram Story ready.
struct PactShareCardSheet: View {
    @Environment(\.dismiss) private var dismiss
    let pact: Pact

    @State private var renderedImage: UIImage?

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    private var sealColor: Color {
        PactPalette.color(forHex: pact.sealColorHex)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Spacer(minLength: 4)

                editorialCardCanvas
                    .frame(maxWidth: 336)
                    .aspectRatio(4.0 / 5.0, contentMode: .fit)
                    .accessibilityIdentifier("shareCardCanvas")

                if let renderedImage {
                    ShareLink(
                        item: Image(uiImage: renderedImage),
                        preview: SharePreview(
                            String(format: String(localized: "share.previewTitleFormat"), snapshot.currentDayNumber, snapshot.targetDays),
                            image: Image(uiImage: renderedImage)
                        )
                    ) {
                        Label(String(localized: "share.exportCardCTA"), systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 52)
                            .background(sealColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .padding(.horizontal, 20)
                }

                Text(String(localized: "share.privacyCaption"))
                    .font(.caption)
                    .foregroundStyle(PactPalette.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                Spacer(minLength: 8)
            }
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
                renderShareImage()
            }
        }
        .preferredColorScheme(.light)
    }

    private var editorialCardCanvas: some View {
        VStack(spacing: 16) {
            HStack {
                Text(pact.title)
                    .font(PactFonts.frauncesMedium(15))
                    .foregroundStyle(PactPalette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                Text(PactCalendarEngine.shortLabel(for: snapshot.todayDateKey))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(PactPalette.inkMuted)
            }

            Spacer(minLength: 2)

            // Hero Wax Seal (~35% of card width) + Bold Day Counter centerpiece
            VStack(spacing: 12) {
                WaxSealView(
                    size: 118,
                    color: sealColor,
                    label: "\(snapshot.completedDaysCount)",
                    seed: snapshot.completedDaysCount
                )

                Text(String(format: String(localized: "today.dayOfFormat"), snapshot.currentDayNumber, snapshot.targetDays))
                    .font(PactFonts.frauncesBold(34))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .foregroundStyle(PactPalette.inkPrimary)

                let pct = Int((snapshot.progressFraction * 100).rounded())
                Text("\(String(format: String(localized: "journey.stampedHeroFormat"), snapshot.completedDaysCount, snapshot.targetDays)) · \(pct)%")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(PactPalette.inkSecondary)
            }

            // Compact 10-column visual stamp field
            let miniCols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 10)
            LazyVGrid(columns: miniCols, spacing: 4) {
                ForEach(snapshot.cells) { cell in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(miniDotColor(cell.state))
                        .frame(height: 10)
                }
            }
            .padding(10)
            .background(PactPalette.paperCanvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
            )

            Spacer(minLength: 2)

            Divider().overlay(PactPalette.paperRule)

            HStack {
                Label(
                    String(format: String(localized: "today.streakFormat"), snapshot.currentStreak),
                    systemImage: "flame.fill"
                )
                .font(.footnote.weight(.semibold))
                .foregroundStyle(sealColor)

                Spacer()

                Text("Pact75")
                    .font(PactFonts.numeralBold(14))
                    .foregroundStyle(PactPalette.inkSecondary)
            }
        }
        .padding(22)
        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(PactPalette.paperRule, lineWidth: 1.5)
        )
    }

    private func miniDotColor(_ state: PactDayCellState) -> Color {
        switch state {
        case .completed: return sealColor
        case .todayOpen: return sealColor.opacity(0.42)
        case .paused: return PactPalette.pauseAmber
        case .missed: return PactPalette.paperRule
        case .upcoming: return PactPalette.paperElevated
        }
    }

    @MainActor
    private func renderShareImage() {
        let renderer = ImageRenderer(
            content: editorialCardCanvas
                .frame(width: 360, height: 450)
                .padding(16)
                .background(PactPalette.paperCanvas)
        )
        renderer.scale = 3.0
        renderedImage = renderer.uiImage
    }
}
