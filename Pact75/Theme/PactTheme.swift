import SwiftUI
import UIKit

/// Soft Journal design tokens (DESIGN.md v2): cream paper, rose wax seals & soft sage.
/// Token names are kept from v1 for source stability; values were retuned for the
/// 18–34 self-care / "glow up" audience. All text pairs stay ≥ 4.5:1 (WCAG AA).
enum PactPalette {
    static let paperCanvas = Color(pactHex: "#FBF6F1")
    static let paperCard = Color(pactHex: "#FFFDFB")
    static let paperElevated = Color(pactHex: "#F5EDE7")
    static let paperRule = Color(pactHex: "#ECE0D8")

    static let inkPrimary = Color(pactHex: "#2E2422")
    static let inkSecondary = Color(pactHex: "#6E5F5A")
    static let inkMuted = Color(pactHex: "#7A6B65")

    /// Rose wax — primary CTA & wax seal (5.5:1 with white text).
    static let waxTerracotta = Color(pactHex: "#B04459")
    static let waxTerracottaSoft = Color(pactHex: "#F9E6E9")

    /// Soft sage — completed checkmarks & finished progress (5.5:1 with white).
    static let sageForest = Color(pactHex: "#47725F")
    static let sageSoft = Color(pactHex: "#E6F0EA")

    static let pauseAmber = Color(pactHex: "#97693A")
    static let pauseSoft = Color(pactHex: "#F7ECDD")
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

/// Hand-poured wax blob outline: a circle with gentle irregular lobes.
struct WaxSealShape: Shape {
    var lobes: Int = 11
    var wobble: CGFloat = 0.045
    var phase: Double = 0

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let base = min(rect.width, rect.height) / 2 * (1 - wobble * 1.6)
        let steps = 120
        var path = Path()
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            let r = base * (1
                + wobble * CGFloat(sin(Double(lobes) * t + phase))
                + wobble * 0.5 * CGFloat(sin(3 * t + phase * 1.7)))
            let pt = CGPoint(x: center.x + r * CGFloat(cos(t)), y: center.y + r * CGFloat(sin(t)))
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}

/// Tactile wax seal drawn natively (no bitmap assets), used for stamped days,
/// the daily completion banner and share cards.
struct WaxSealView: View {
    var size: CGFloat
    var color: Color = PactPalette.waxTerracotta
    var label: String? = nil
    var systemImage: String? = nil
    /// Deterministic per-seal variation so a wall of seals looks hand-stamped.
    var seed: Int = 0

    private var tilt: Double { Double((seed * 37) % 15) - 7 }
    private var phase: Double { Double((seed * 53) % 100) / 100 * 2 * .pi }

    var body: some View {
        ZStack {
            WaxSealShape(phase: phase)
                .fill(color)
                .overlay(
                    WaxSealShape(phase: phase)
                        .fill(
                            LinearGradient(
                                colors: [.white.opacity(0.30), .clear, .black.opacity(0.20)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .shadow(color: color.opacity(0.30), radius: size * 0.05, x: 0, y: size * 0.04)

            // Embossed inner ring: dark groove + light lip.
            Circle()
                .inset(by: size * 0.17)
                .stroke(Color.black.opacity(0.16), lineWidth: max(1, size * 0.035))
                .offset(y: size * 0.012)
            Circle()
                .inset(by: size * 0.17)
                .stroke(Color.white.opacity(0.30), lineWidth: max(0.75, size * 0.022))

            if let label {
                Text(label)
                    .font(.system(size: size * (label.count > 2 ? 0.26 : 0.32), weight: .bold, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.94))
                    .shadow(color: .black.opacity(0.18), radius: 0, x: 0, y: max(0.5, size * 0.012))
            } else if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: size * 0.32, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.94))
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(tilt))
        .accessibilityHidden(true)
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
