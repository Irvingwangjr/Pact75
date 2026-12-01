import SwiftUI
import UIKit

/// Editorial Paper & Wax Seal design tokens (DESIGN.md).
/// Intentionally light-first warm linen paper & serif typography — 100% distinct from dark OLED telemetry dashboards.
enum PactPalette {
    static let paperCanvas = Color(pactHex: "#F7F3EC")
    static let paperCard = Color(pactHex: "#FFFFFF")
    static let paperElevated = Color(pactHex: "#EFE9DD")
    static let paperRule = Color(pactHex: "#E4DCCE")

    static let inkPrimary = Color(pactHex: "#1C1917")
    static let inkSecondary = Color(pactHex: "#57534E")
    static let inkMuted = Color(pactHex: "#78716C")

    static let waxTerracotta = Color(pactHex: "#B84A27")
    static let waxTerracottaSoft = Color(pactHex: "#F4E3DC")

    static let sageForest = Color(pactHex: "#255E4E")
    static let sageSoft = Color(pactHex: "#E3EFEA")

    static let pauseAmber = Color(pactHex: "#9A6324")
    static let pauseSoft = Color(pactHex: "#F5ECD9")
}

extension Color {
    init(pactHex: String) {
        let cleaned = pactHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}

enum PactTypography {
    static let heroDay = Font.system(size: 38, weight: .bold, design: .serif)
    static let sectionHeading = Font.system(.title3, design: .serif, weight: .semibold)
    static let cardTitle = Font.system(.headline, design: .default, weight: .semibold)
    static let sealNumber = Font.system(.subheadline, design: .serif, weight: .bold)
}

/// Elevation declared ONCE via crisp 1pt warm paper ruling (no ghost shadows, no nested cards).
struct PaperSheetModifier: ViewModifier {
    var fill: Color = PactPalette.paperCard
    var border: Color = PactPalette.paperRule
    var cornerRadius: CGFloat = 14
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(fill, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(border, lineWidth: 1)
            )
    }
}

extension View {
    func paperSheet(
        fill: Color = PactPalette.paperCard,
        border: Color = PactPalette.paperRule,
        cornerRadius: CGFloat = 14,
        padding: CGFloat = 16
    ) -> some View {
        modifier(PaperSheetModifier(fill: fill, border: border, cornerRadius: cornerRadius, padding: padding))
    }
}

enum PactHaptics {
    static func tick() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func tap() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func waxSealStamp() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
