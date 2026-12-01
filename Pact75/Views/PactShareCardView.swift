import SwiftUI

/// 4:5 Editorial Wax-Seal Milestone Share Card.
/// Strictly pure typography + wax seal + stamp progress grid (zero body/weight comparison layouts).
struct PactShareCardSheet: View {
    @Environment(\.dismiss) private var dismiss
    let pact: Pact

    @State private var renderedImage: UIImage?

    private var snapshot: PactSnapshot {
        PactCalendarEngine.buildSnapshot(pact: pact)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Spacer(minLength: 4)

                editorialCardCanvas
                    .frame(maxWidth: 330)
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
                            .background(PactPalette.waxTerracotta, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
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
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pact.title)
                        .font(.system(.headline, design: .serif, weight: .semibold))
                        .foregroundStyle(PactPalette.inkPrimary)
                        .lineLimit(1)

                    Text(PactCalendarEngine.shortLabel(for: snapshot.todayDateKey))
                        .font(.caption)
                        .foregroundStyle(PactPalette.inkSecondary)
                }

                Spacer()

                ZStack {
                    Circle()
                        .fill(PactPalette.waxTerracotta)
                        .frame(width: 48, height: 48)
                    Circle()
                        .strokeBorder(PactPalette.paperCanvas.opacity(0.45), lineWidth: 1.2)
                        .frame(width: 38, height: 38)
                    Text("\(snapshot.completedDaysCount)")
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .monospacedDigit()
                        .foregroundStyle(PactPalette.paperCanvas)
                }
            }

            Text(String(format: String(localized: "today.dayOfFormat"), snapshot.currentDayNumber, snapshot.targetDays))
                .font(.system(size: 32, weight: .bold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(PactPalette.inkPrimary)

            // Compact 10-column visual stamp field
            let miniCols = Array(repeating: GridItem(.flexible(), spacing: 4), count: 10)
            LazyVGrid(columns: miniCols, spacing: 4) {
                ForEach(snapshot.cells) { cell in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(miniDotColor(cell.state))
                        .frame(height: 11)
                }
            }
            .padding(10)
            .background(PactPalette.paperCanvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(PactPalette.paperRule, lineWidth: 1)
            )

            // Signed daily commitments summary — balances the 4:5 editorial poster cleanly
            VStack(alignment: .leading, spacing: 6) {
                let pct = Int((snapshot.progressFraction * 100).rounded())
                Text("\(snapshot.completedDaysCount) of \(snapshot.targetDays) days stamped • \(pct)%")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(PactPalette.inkSecondary)

                ForEach(Array(pact.sortedCommitments.prefix(5))) { commitment in
                    HStack(spacing: 8) {
                        Image(systemName: commitment.symbolName)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(PactPalette.sageForest)
                            .frame(width: 14)
                        Text(commitment.title)
                            .font(.caption)
                            .foregroundStyle(PactPalette.inkPrimary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer(minLength: 4)

            Divider().overlay(PactPalette.paperRule)

            HStack {
                Label(
                    String(format: String(localized: "today.streakFormat"), snapshot.currentStreak),
                    systemImage: "flame.fill"
                )
                .font(.footnote.weight(.semibold))
                .foregroundStyle(PactPalette.waxTerracotta)

                Spacer()

                Text("Pact75")
                    .font(.system(.footnote, design: .serif, weight: .bold))
                    .foregroundStyle(PactPalette.inkSecondary)
            }
        }
        .padding(20)
        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(PactPalette.paperRule, lineWidth: 1.5)
        )
    }

    private func miniDotColor(_ state: PactDayCellState) -> Color {
        switch state {
        case .completed: return PactPalette.sageForest
        case .todayOpen: return PactPalette.waxTerracotta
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
