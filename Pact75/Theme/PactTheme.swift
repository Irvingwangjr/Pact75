import SwiftUI
import UIKit

/// Soft Journal design tokens (DESIGN.md v2): cream paper, rose wax seals & soft sage.
/// All colors & fonts route through `PactPalette` / `PactTypography` so themes can swap cleanly.
/// All text pairs stay >= 4.5:1 (WCAG AA).
enum PactPalette {
    static let paperCanvas = Color(pactHex: "#FBF6F1")
    static let paperCard = Color(pactHex: "#FFFDFB")
    static let paperElevated = Color(pactHex: "#F5EDE7")
    static let paperRule = Color(pactHex: "#ECE0D8")

    static let inkPrimary = Color(pactHex: "#2E2422")
    static let inkSecondary = Color(pactHex: "#6E5F5A")
    static let inkMuted = Color(pactHex: "#7A6B65")

    /// Rose wax — primary CTA & default wax seal (5.5:1 with white text).
    static let waxTerracotta = Color(pactHex: "#B04459")
    static let waxTerracottaSoft = Color(pactHex: "#F9E6E9")

    /// Soft sage — completed checkmarks & finished progress (5.5:1 with white).
    static let sageForest = Color(pactHex: "#47725F")
    static let sageSoft = Color(pactHex: "#E6F0EA")

    /// Additional seal colors (Onboarding v2 P1).
    static let sealLavender = Color(pactHex: "#6A5A8C")
    static let sealCocoa = Color(pactHex: "#7A5240")

    static let pauseAmber = Color(pactHex: "#97693A")
    static let pauseSoft = Color(pactHex: "#F7ECDD")

    static func color(for sealColor: PactSealColor) -> Color {
        switch sealColor {
        case .rose: return waxTerracotta
        case .sage: return sageForest
        case .lavender: return sealLavender
        case .cocoa: return sealCocoa
        }
    }

    static func color(forHex hex: String) -> Color {
        if let known = PactSealColor(rawValue: hex) {
            return color(for: known)
        }
        return hex.isEmpty ? waxTerracotta : Color(pactHex: hex)
    }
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
    static let onboardingTitle = Font.system(size: 32, weight: .bold, design: .serif)
    static let sectionHeading = Font.system(.title3, design: .serif, weight: .semibold)
    static let cardTitle = Font.system(.headline, design: .default, weight: .semibold)
    static let sealNumber = Font.system(.subheadline, design: .serif, weight: .bold)
}

/// Centralized motion constants matching UX Spec v2 (Section 3) + Reduce Motion graceful fallback.
enum PactMotion {
    static let binaryFlyOutDuration: Double = 0.30
    static let binaryRiseInDuration: Double = 0.28
    static let binaryFlyOutDistance: CGFloat = 460
    static let binaryFlyOutTiltDegrees: Double = 14
    static let binaryRiseInOffset: CGFloat = 60

    static let longPressDuration: Double = 1.0
    static let envelopeSealDuration: Double = 0.70

    static let sealResetSpring = Animation.spring(response: 0.30, dampingFraction: 0.80)
    static let sealSuccessSpring = Animation.spring(response: 0.45, dampingFraction: 0.60)
    static let emblemChangeSpring = Animation.spring(response: 0.22, dampingFraction: 0.72)
    static let initialBounceSpring = Animation.spring(response: 0.20, dampingFraction: 0.65)
    static let reduceMotionFade = Animation.easeInOut(duration: 0.24)

    static func transition(reduceMotion: Bool, standard: Animation) -> Animation {
        reduceMotion ? reduceMotionFade : standard
    }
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
/// daily completion overlay, onboarding preview, paywall badge and share cards.
struct WaxSealView: View {
    var size: CGFloat
    var color: Color = PactPalette.waxTerracotta
    var label: String? = nil
    var systemImage: String? = nil
    /// Deterministic per-seal variation so a wall of seals looks hand-stamped.
    var seed: Int = 0
    /// Controls shadow shortening during tactile press-down (1.0 normal, 0.35 pressed).
    var shadowScale: CGFloat = 1.0

    private var safeSeed: Int { abs(seed % 10_000) }
    private var tilt: Double { Double((safeSeed * 37) % 15) - 7 }
    private var phase: Double { Double((safeSeed * 53) % 100) / 100 * 2 * .pi }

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
                .shadow(
                    color: color.opacity(0.30),
                    radius: size * 0.05 * shadowScale,
                    x: 0,
                    y: size * 0.04 * shadowScale
                )

            // Embossed inner ring: dark groove + light lip.
            Circle()
                .inset(by: size * 0.17)
                .stroke(Color.black.opacity(0.16), lineWidth: max(1, size * 0.035))
                .offset(y: size * 0.012)
            Circle()
                .inset(by: size * 0.17)
                .stroke(Color.white.opacity(0.30), lineWidth: max(0.75, size * 0.022))

            if let label, !label.isEmpty {
                Text(label)
                    .font(.system(size: size * (label.count > 2 ? 0.25 : 0.32), weight: .bold, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.18), radius: 0, x: 0, y: max(0.5, size * 0.012))
            } else if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: size * 0.34, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.16), radius: 0, x: 0, y: max(0.5, size * 0.012))
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(tilt))
        .accessibilityHidden(true)
    }
}

/// Renders a crisp monochrome template tab icon matching `WaxSealShape` (Issue #2.5).
enum WaxSealTabIcon {
    static let templateImage: UIImage = {
        let size = CGSize(width: 24, height: 24)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1.5, dy: 1.5)
            let path = WaxSealShape(lobes: 11, wobble: 0.055, phase: 0.6).path(in: rect)
            let cg = ctx.cgContext
            cg.setStrokeColor(UIColor.label.cgColor)
            cg.setLineWidth(1.7)
            cg.addPath(path.cgPath)
            cg.strokePath()

            let inner = rect.insetBy(dx: 4.5, dy: 4.5)
            cg.setLineWidth(1.2)
            cg.strokeEllipse(in: inner)
        }
        return img.withRenderingMode(.alwaysTemplate)
    }()
}

/// Full-screen Soft Journal wax-seal celebration overlay triggered on day completion (Issue #2.1).
struct WaxSealCelebrationOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let dayNumber: Int
    let sealColor: Color
    let quote: String
    let onShare: () -> Void
    let onDismiss: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack {
            PactPalette.inkPrimary.opacity(appeared ? 0.38 : 0)
                .ignoresSafeArea()
                .onTapGesture { dismissWithFeedback() }

            VStack(spacing: 22) {
                WaxSealView(size: 160, color: sealColor, label: "\(dayNumber)", seed: dayNumber)
                    .scaleEffect(appeared ? 1.0 : (reduceMotion ? 1.0 : 1.18))
                    .offset(y: appeared ? 0 : (reduceMotion ? 0 : -110))
                    .opacity(appeared ? 1.0 : 0)

                VStack(spacing: 8) {
                    Text(String(format: String(localized: "today.waxSealTitleFormat"), dayNumber))
                        .font(PactTypography.heroDay)
                        .foregroundStyle(PactPalette.inkPrimary)
                        .monospacedDigit()
                        .accessibilityIdentifier("waxSealCelebrationTitle")

                    Text(quote)
                        .font(.body)
                        .foregroundStyle(PactPalette.inkSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }
                .opacity(appeared ? 1.0 : 0)
                .offset(y: appeared ? 0 : (reduceMotion ? 0 : 14))

                HStack(spacing: 12) {
                    Button {
                        PactHaptics.tap()
                        onShare()
                    } label: {
                        Label(String(localized: "celebration.shareCard"), systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .frame(minHeight: 46)
                            .background(sealColor, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("celebrationShareButton")

                    Button {
                        dismissWithFeedback()
                    } label: {
                        Text(String(localized: "common.done"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(PactPalette.inkPrimary)
                            .padding(.horizontal, 18)
                            .frame(minHeight: 46)
                            .background(PactPalette.paperElevated, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("celebrationDismissButton")
                }
                .opacity(appeared ? 1.0 : 0)

                Text(String(localized: "celebration.tapToDismiss"))
                    .font(.caption)
                    .foregroundStyle(PactPalette.inkMuted)
                    .opacity(appeared ? 1.0 : 0)
            }
            .padding(28)
            .frame(maxWidth: 340)
            .paperSheet(fill: PactPalette.paperCard, border: PactPalette.paperRule, cornerRadius: 24, padding: 0)
            .padding(.horizontal, 24)
        }
        .onAppear {
            withAnimation(PactMotion.transition(reduceMotion: reduceMotion, standard: PactMotion.sealSuccessSpring)) {
                appeared = true
            }
        }
    }

    private func dismissWithFeedback() {
        PactHaptics.tick()
        onDismiss()
    }
}

enum PactHaptics {
    private static var lastHeavyTimestamp: TimeInterval = 0
    private static let minimumHeavyInterval: TimeInterval = 0.12

    private static let selectionGen = UISelectionFeedbackGenerator()
    private static let softGen = UIImpactFeedbackGenerator(style: .soft)
    private static let lightGen = UIImpactFeedbackGenerator(style: .light)
    private static let mediumGen = UIImpactFeedbackGenerator(style: .medium)
    private static let rigidGen = UIImpactFeedbackGenerator(style: .rigid)
    private static let heavyGen = UIImpactFeedbackGenerator(style: .heavy)
    private static let notifGen = UINotificationFeedbackGenerator()

    static func prepareForPress() {
        softGen.prepare()
        mediumGen.prepare()
        heavyGen.prepare()
        notifGen.prepare()
    }

    static func selection() {
        selectionGen.prepare()
        selectionGen.selectionChanged()
    }

    static func softTick() {
        softGen.impactOccurred()
    }

    static func tick() {
        lightGen.prepare()
        lightGen.impactOccurred()
    }

    static func tap() {
        mediumGen.prepare()
        mediumGen.impactOccurred()
    }

    static func rigid() {
        rigidGen.prepare()
        rigidGen.impactOccurred()
    }

    static func waxSealStamp() {
        let now = Date().timeIntervalSinceReferenceDate
        guard now - lastHeavyTimestamp >= minimumHeavyInterval else { return }
        lastHeavyTimestamp = now
        heavyGen.impactOccurred()
        notifGen.notificationOccurred(.success)
    }

    static func envelopeSeal() {
        let now = Date().timeIntervalSinceReferenceDate
        guard now - lastHeavyTimestamp >= minimumHeavyInterval else { return }
        lastHeavyTimestamp = now
        rigidGen.impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            notifGen.notificationOccurred(.success)
        }
    }
}
