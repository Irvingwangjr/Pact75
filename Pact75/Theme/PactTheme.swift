import SwiftUI
import UIKit

/// Custom OFL 1.1 typography from Soft Journal UX Design Canvas (Fraunces + Caveat + Inter),
/// with automatic CJK system font fallback for zh-Hans / ja glyphs.
enum PactFonts {
    static func frauncesBold(_ size: CGFloat) -> Font {
        .custom("Fraunces-Bold", size: size)
    }

    static func frauncesMedium(_ size: CGFloat) -> Font {
        .custom("Fraunces-Medium", size: size)
    }

    static func frauncesItalic(_ size: CGFloat) -> Font {
        .custom("Fraunces-MediumItalic", size: size)
    }

    static func frauncesBoldItalic(_ size: CGFloat) -> Font {
        .custom("Fraunces-BoldItalic", size: size)
    }

    static func caveatMedium(_ size: CGFloat) -> Font {
        .custom("Caveat-Medium", size: size)
    }

    static func caveatBold(_ size: CGFloat) -> Font {
        .custom("Caveat-Bold", size: size)
    }

    static func interRegular(_ size: CGFloat) -> Font {
        .custom("Inter-Regular", size: size)
    }

    static func interMedium(_ size: CGFloat) -> Font {
        .custom("Inter-Medium", size: size)
    }

    static func interSemiBold(_ size: CGFloat) -> Font {
        .custom("Inter-SemiBold", size: size)
    }

    static func interBold(_ size: CGFloat) -> Font {
        .custom("Inter-Bold", size: size)
    }
}

/// Soft Journal design tokens (Editorial A + Soft Girl B):
/// Cream paper, rose wax seals & soft sage (A); blush-peach gradient, pastel task cards & strawberry wax (B).
/// All text pairs stay >= 4.5:1 (WCAG AA).
enum PactPalette {
    // Direction A · Editorial
    static let paperCanvas = Color(pactHex: "#FBF6F1")
    static let paperCard = Color(pactHex: "#FFFDFB")
    static let paperElevated = Color(pactHex: "#F5EDE7")
    static let paperRule = Color(pactHex: "#ECE0D8")

    static let inkPrimary = Color(pactHex: "#2E2422")
    static let inkSecondary = Color(pactHex: "#6E5F5A")
    static let inkMuted = Color(pactHex: "#7A6B65")

    /// Rose wax — primary CTA & default wax seal (5.5:1 with white text).
    static let waxTerracotta = Color(pactHex: "#B04459")
    static let waxDeep = Color(pactHex: "#8E3346")
    static let waxTerracottaSoft = Color(pactHex: "#F9E6E9")

    /// Soft sage — completed checkmarks & finished progress (5.5:1 with white).
    static let sageForest = Color(pactHex: "#47725F")
    static let sageSoft = Color(pactHex: "#E6F0EA")
    static let sageInk = Color(pactHex: "#2F5A47")

    /// Additional seal colors (Q4Seal).
    static let sealLavender = Color(pactHex: "#6A5A8C")
    static let sealLavenderSoft = Color(pactHex: "#E9E4F2")
    static let sealCocoa = Color(pactHex: "#7A5240")

    static let pauseAmber = Color(pactHex: "#97693A")
    static let pauseSoft = Color(pactHex: "#F7ECDD")
    static let pauseInk = Color(pactHex: "#6B4A22")

    // Direction B · Soft Girl
    static let softInkPrimary = Color(pactHex: "#3A2A2E")
    static let softInkSecondary = Color(pactHex: "#6E4F58")
    static let softInkMuted = Color(pactHex: "#7A5560")
    static let softRoseText = Color(pactHex: "#B03A5B")
    static let softRoseDeep = Color(pactHex: "#8E2C49")
    static let softStrawberry = Color(pactHex: "#E85A80")
    static let softBerry = Color(pactHex: "#C23E66")
    static let softBlushPill = Color(pactHex: "#FF8FAB")
    static let softBlushPillInk = Color(pactHex: "#4A1526")
    static let softGoldStar = Color(pactHex: "#FFD36E")

    static let softPastelCards: [Color] = [
        Color(pactHex: "#FFD9E2"), // Pink
        Color(pactHex: "#DDF0FA"), // Baby blue
        Color(pactHex: "#E9E1F8"), // Soft lavender
        Color(pactHex: "#FFF0C7"), // Butter yellow
        Color(pactHex: "#D9F0E3"), // Mint
        Color(pactHex: "#FDE4D8")  // Peach
    ]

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

    static func softPastel(for index: Int) -> Color {
        softPastelCards[abs(index) % softPastelCards.count]
    }
}

/// Full-bleed canvas background adapting to Direction A (Editorial cream paper) vs Direction B (Soft Girl blush-peach gradient).
struct PactCanvasBackground: View {
    let theme: PactVisualTheme

    var body: some View {
        Group {
            if theme == .softGirl {
                LinearGradient(
                    stops: [
                        .init(color: Color(pactHex: "#FFE1E8"), location: 0.0),
                        .init(color: Color(pactHex: "#FFEEE4"), location: 0.45),
                        .init(color: Color(pactHex: "#FFF8F3"), location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            } else {
                PactPalette.paperCanvas
            }
        }
        .ignoresSafeArea()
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
    static let heroDay = PactFonts.frauncesBold(38)
    static let heroDaySoftGirl = PactFonts.frauncesBold(44)
    static let heroOfDays = PactFonts.frauncesItalic(26)
    static let onboardingTitle = PactFonts.frauncesBold(32)
    static let sectionHeading = PactFonts.frauncesBold(20)
    static let cardTitle = PactFonts.interSemiBold(16)
    static let sealNumber = PactFonts.frauncesBold(15)
}

/// Centralized motion constants matching MotionSpec.dc.html + Reduce Motion graceful fallback.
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
    static let sealDropSpring = Animation.spring(response: 0.58, dampingFraction: 0.64)
    static let sealWallSpring = Animation.spring(response: 0.35, dampingFraction: 0.70)
    static let emblemChangeSpring = Animation.spring(response: 0.22, dampingFraction: 0.72)
    static let initialBounceSpring = Animation.spring(response: 0.20, dampingFraction: 0.65)
    static let reduceMotionFade = Animation.easeInOut(duration: 0.24)

    static func transition(reduceMotion: Bool, standard: Animation) -> Animation {
        reduceMotion ? reduceMotionFade : standard
    }
}

/// Elevation declared ONCE via crisp 1pt warm paper ruling.
struct PaperSheetModifier: ViewModifier {
    var fill: Color = PactPalette.paperCard
    var border: Color = PactPalette.paperRule
    var cornerRadius: CGFloat = 20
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
        cornerRadius: CGFloat = 20,
        padding: CGFloat = 16
    ) -> some View {
        modifier(PaperSheetModifier(fill: fill, border: border, cornerRadius: cornerRadius, padding: padding))
    }
}

/// Hand-poured wax blob outline matching the organic irregular SVG lobes in Sealed.dc.html / BSealed.dc.html.
struct WaxSealShape: Shape {
    var lobes: Int = 11
    var wobble: CGFloat = 0.048
    var phase: Double = 0

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let base = min(rect.width, rect.height) / 2 * (1 - wobble * 1.5)
        let steps = 120
        var path = Path()
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            let r = base * (1
                + wobble * CGFloat(sin(Double(lobes) * t + phase))
                + wobble * 0.55 * CGFloat(sin(3 * t + phase * 1.7))
                + wobble * 0.28 * CGFloat(cos(5 * t - phase * 0.9)))
            let pt = CGPoint(x: center.x + r * CGFloat(cos(t)), y: center.y + r * CGFloat(sin(t)))
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}

/// Tactile wax seal drawn natively, adapting cleanly between Editorial sheen & Soft Girl strawberry radial glow.
struct WaxSealView: View {
    var size: CGFloat
    var color: Color = PactPalette.waxTerracotta
    var label: String? = nil
    var italicLabel: Bool = false
    var systemImage: String? = nil
    var isSoftGirl: Bool = false
    /// Deterministic per-seal variation so a wall of seals looks hand-stamped.
    var seed: Int = 0
    /// Controls shadow shortening during tactile press-down (1.0 normal, 0.35 pressed).
    var shadowScale: CGFloat = 1.0

    private var safeSeed: Int { abs(seed % 10_000) }
    private var tilt: Double { Double((safeSeed * 37) % 15) - 7 }
    private var phase: Double { Double((safeSeed * 53) % 100) / 100 * 2 * .pi }

    var body: some View {
        ZStack {
            if isSoftGirl {
                WaxSealShape(phase: phase)
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: Color(pactHex: "#FF9DB6"), location: 0.0),
                                .init(color: Color(pactHex: "#E85A80"), location: 0.6),
                                .init(color: Color(pactHex: "#C23E66"), location: 1.0)
                            ],
                            center: UnitPoint(x: 0.35, y: 0.30),
                            startRadius: 2,
                            endRadius: size * 0.72
                        )
                    )
                    .shadow(
                        color: PactPalette.softStrawberry.opacity(0.35),
                        radius: size * 0.08 * shadowScale,
                        x: 0,
                        y: size * 0.06 * shadowScale
                    )
            } else {
                WaxSealShape(phase: phase)
                    .fill(color)
                    .overlay(
                        WaxSealShape(phase: phase)
                            .fill(
                                LinearGradient(
                                    colors: [.white.opacity(0.34), .clear, .black.opacity(0.22)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .shadow(
                        color: color.opacity(0.32),
                        radius: size * 0.07 * shadowScale,
                        x: 0,
                        y: size * 0.05 * shadowScale
                    )
            }

            // Embossed inner ring: dark groove + crisp light lip.
            Circle()
                .inset(by: size * 0.17)
                .stroke(
                    isSoftGirl ? PactPalette.softRoseDeep.opacity(0.25) : Color.black.opacity(0.16),
                    lineWidth: max(1, size * 0.032)
                )
                .offset(y: size * 0.012)
            Circle()
                .inset(by: size * 0.17)
                .stroke(Color.white.opacity(isSoftGirl ? 0.45 : 0.32), lineWidth: max(0.8, size * 0.022))

            if let label, !label.isEmpty {
                Text(label)
                    .font(italicLabel
                          ? PactFonts.frauncesItalic(size * (label.count > 2 ? 0.25 : 0.34))
                          : PactFonts.frauncesBold(size * (label.count > 2 ? 0.25 : 0.31)))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.96))
                    .shadow(color: .black.opacity(0.18), radius: 0, x: 0, y: max(0.5, size * 0.012))
            } else if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: size * 0.34, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.14), radius: 0, x: 0, y: max(0.5, size * 0.012))
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(tilt))
        .accessibilityHidden(true)
    }
}

/// 5-pointed cute star shape for Soft Girl stickers & completed task badges.
struct SoftStarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = min(rect.width, rect.height) / 2
        let innerR = outerR * 0.44
        var path = Path()
        for i in 0..<10 {
            let angle = (Double(i) * .pi / 5.0) - (.pi / 2.0)
            let r = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}

/// Renders a crisp monochrome template tab icon matching `WaxSealShape`.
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

// MARK: - Floating Capsule Tab Bar (1:1 Today.dc.html / Journey.dc.html / BToday.dc.html)

enum PactRootTab: Int, CaseIterable, Identifiable {
    case today = 0
    case journey = 1
    case pacts = 2

    var id: Int { rawValue }

    func label(for theme: PactVisualTheme) -> String {
        switch (self, theme) {
        case (.today, _): return String(localized: "tab.today")
        case (.journey, .editorial): return String(localized: "tab.journey")
        case (.journey, .softGirl): return String(localized: "tab.seals")
        case (.pacts, .editorial): return String(localized: "tab.pacts")
        case (.pacts, .softGirl): return String(localized: "tab.me")
        }
    }

    var accessibilityID: String {
        switch self {
        case .today: return "floatingTab_today"
        case .journey: return "floatingTab_journey"
        case .pacts: return "floatingTab_pacts"
        }
    }
}

struct FloatingCapsuleTabBar: View {
    @Binding var selectedTab: PactRootTab
    let theme: PactVisualTheme
    let accentColor: Color

    var body: some View {
        ZStack(alignment: .bottom) {
            // Soft bottom fade gradient matching Journey.dc.html
            LinearGradient(
                colors: [
                    (theme == .softGirl ? Color(pactHex: "#FFF8F3") : PactPalette.paperCanvas).opacity(0),
                    (theme == .softGirl ? Color(pactHex: "#FFF8F3") : PactPalette.paperCanvas).opacity(0.95)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 102)
            .allowsHitTesting(false)

            HStack(spacing: 6) {
                ForEach(PactRootTab.allCases) { tab in
                    let isSelected = (selectedTab == tab)
                    Button {
                        if selectedTab != tab {
                            PactHaptics.selection()
                            withAnimation(.snappy(duration: 0.22)) {
                                selectedTab = tab
                            }
                        }
                    } label: {
                        Text(tab.label(for: theme))
                            .font(isSelected
                                  ? (theme == .softGirl ? PactFonts.interBold(13) : PactFonts.interSemiBold(13))
                                  : PactFonts.interMedium(13))
                            .foregroundStyle(foreground(isSelected: isSelected))
                            .frame(minWidth: 88, minHeight: 46)
                            .padding(.horizontal, 6)
                            .background(
                                Capsule()
                                    .fill(activePillFill(isSelected: isSelected))
                            )
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(tab.accessibilityID)
                    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                }
            }
            .padding(6)
            .background(
                Capsule()
                    .fill(theme == .softGirl ? Color.white.opacity(0.88) : PactPalette.paperCard)
            )
            .overlay(
                Capsule()
                    .strokeBorder(theme == .softGirl ? Color.white.opacity(0.6) : PactPalette.paperRule, lineWidth: 1)
            )
            .shadow(
                color: theme == .softGirl
                    ? Color(pactHex: "#B03A5B").opacity(0.15)
                    : PactPalette.inkPrimary.opacity(0.08),
                radius: theme == .softGirl ? 18 : 14,
                x: 0,
                y: 6
            )
            .padding(.bottom, 10)
        }
    }

    private func activePillFill(isSelected: Bool) -> Color {
        guard isSelected else { return .clear }
        return theme == .softGirl ? PactPalette.softBlushPill : PactPalette.waxTerracottaSoft
    }

    private func foreground(isSelected: Bool) -> Color {
        if theme == .softGirl {
            return isSelected ? PactPalette.softBlushPillInk : PactPalette.softInkSecondary
        } else {
            return isSelected ? accentColor : PactPalette.inkSecondary
        }
    }
}

// MARK: - Full-Screen Day Sealed Moment (1:1 Sealed.dc.html + BSealed.dc.html + M2Drop.dc.html)

struct WaxSealCelebrationOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let dayNumber: Int
    let targetDays: Int
    let completedDaysCount: Int
    let streakCount: Int
    let dateLabel: String
    let sealColor: Color
    let theme: PactVisualTheme
    let quote: String
    let onShare: () -> Void
    let onSeeSealWall: () -> Void
    let onDismiss: () -> Void

    @State private var bgVisible = false
    @State private var sealLanded = false
    @State private var dentExpanded = false
    @State private var copyVisible = false
    @State private var pendingTasks: [DispatchWorkItem] = []

    private var remainingDays: Int {
        max(0, targetDays - max(completedDaysCount, dayNumber == 1 ? 1 : completedDaysCount))
    }

    private var unlockedStickerName: String {
        let stickers = [
            String(localized: "sticker.cherry"),
            String(localized: "sticker.matcha"),
            String(localized: "sticker.ribbon"),
            String(localized: "sticker.starlight"),
            String(localized: "sticker.peach"),
            String(localized: "sticker.clover")
        ]
        return stickers[max(0, dayNumber - 1) % stickers.count]
    }

    var body: some View {
        ZStack {
            // Full-bleed blush (Editorial) or radial pink-peach glow (Soft Girl)
            Group {
                if theme == .softGirl {
                    RadialGradient(
                        stops: [
                            .init(color: Color(pactHex: "#FFD3DF"), location: 0.0),
                            .init(color: Color(pactHex: "#FFE6DA"), location: 0.55),
                            .init(color: Color(pactHex: "#FFF6EF"), location: 1.0)
                        ],
                        center: UnitPoint(x: 0.5, y: 0.30),
                        startRadius: 20,
                        endRadius: 520
                    )
                } else {
                    PactPalette.waxTerracottaSoft
                }
            }
            .ignoresSafeArea()
            .opacity(bgVisible ? 1 : 0)

            // Soft Girl floating petals & golden stars (BSealed.dc.html)
            if theme == .softGirl {
                softGirlPetalsOverlay
                    .opacity(copyVisible ? 1 : 0)
            }

            VStack(spacing: theme == .softGirl ? 20 : 24) {
                // Top Date Label + Subtle Close Button in single header row (zero competing ZStack overlays)
                ZStack {
                    if theme == .softGirl {
                        Text(dateLabel.lowercased())
                            .font(PactFonts.caveatBold(26))
                            .foregroundStyle(PactPalette.softRoseText)
                    } else {
                        Text(dateLabel)
                            .font(PactFonts.interSemiBold(13))
                            .foregroundStyle(PactPalette.waxDeep)
                    }

                    HStack {
                        Spacer()
                        Button {
                            PactHaptics.tick()
                            onDismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(theme == .softGirl ? PactPalette.softRoseDeep : PactPalette.waxDeep)
                                .frame(width: 36, height: 36)
                                .background(Color.white.opacity(0.65), in: Circle())
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(String(localized: "common.close"))
                    }
                }
                .padding(.top, 12)
                .opacity(copyVisible ? 1 : 0)

                Spacer(minLength: 8)

                // Giant Dropped Wax Seal + Dent Ripple (M2Drop.dc.html)
                ZStack {
                    // Dent ripple on paper impact
                    if !reduceMotion {
                        Ellipse()
                            .fill((theme == .softGirl ? PactPalette.softStrawberry : PactPalette.waxDeep).opacity(dentExpanded ? 0 : (sealLanded ? 0.32 : 0)))
                            .frame(width: 185, height: 42)
                            .scaleEffect(dentExpanded ? 1.6 : 0.65)
                            .offset(y: 78)
                    }

                    ZStack(alignment: .bottomTrailing) {
                        WaxSealView(
                            size: theme == .softGirl ? 224 : 216,
                            color: sealColor,
                            label: theme == .softGirl ? nil : "\(dayNumber)",
                            systemImage: theme == .softGirl ? "heart.fill" : nil,
                            isSoftGirl: theme == .softGirl,
                            seed: dayNumber
                        )

                        // Soft Girl tilted `#14` sticker badge
                        if theme == .softGirl {
                            Text("#\(dayNumber)")
                                .font(PactFonts.caveatBold(22))
                                .foregroundStyle(PactPalette.softRoseText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .shadow(color: PactPalette.softRoseText.opacity(0.18), radius: 8, x: 0, y: 4)
                                .rotationEffect(.degrees(8))
                                .offset(x: 8, y: -14)
                                .opacity(copyVisible ? 1 : 0)
                        }
                    }
                    .offset(y: sealLanded ? 0 : (reduceMotion ? 0 : -420))
                    .scaleEffect(sealLanded ? 1.0 : (reduceMotion ? 1.0 : 1.42))
                    .rotationEffect(.degrees(sealLanded ? 0 : (reduceMotion ? 0 : -18)))
                    .opacity(sealLanded ? 1.0 : 0)
                }

                // Editorial / Soft Girl Headline + Copy
                VStack(spacing: 10) {
                    if theme == .softGirl {
                        (Text(String(format: String(localized: "celebration.dayPrefixSoftGirl"), dayNumber))
                            .font(PactFonts.frauncesBold(38))
                            .foregroundStyle(PactPalette.softInkPrimary)
                         + Text(" ")
                         + Text(String(localized: "celebration.sealedWord"))
                            .font(PactFonts.frauncesBoldItalic(38))
                            .foregroundStyle(PactPalette.softBerry))
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier("waxSealCelebrationTitle")

                        Text(String(localized: "celebration.softGirlPraise"))
                            .font(PactFonts.caveatBold(26))
                            .foregroundStyle(Color(pactHex: "#6E3A4A"))
                            .multilineTextAlignment(.center)
                    } else {
                        (Text(String(format: String(localized: "celebration.dayPrefixEditorial"), dayNumber))
                            .font(PactFonts.frauncesBold(36))
                            .foregroundStyle(PactPalette.inkPrimary)
                         + Text(" ")
                         + Text(String(localized: "celebration.sealedWord"))
                            .font(PactFonts.frauncesItalic(36))
                            .foregroundStyle(sealColor))
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier("waxSealCelebrationTitle")

                        Text(quote)
                            .font(PactFonts.interRegular(16))
                            .foregroundStyle(PactPalette.inkSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                            .frame(maxWidth: 290)
                    }
                }
                .opacity(copyVisible ? 1 : 0)
                .offset(y: copyVisible ? 0 : (reduceMotion ? 0 : 12))

                // Streak Pill (Editorial) vs Sticker Unlock Pill (Soft Girl)
                Group {
                    if theme == .softGirl {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(PactPalette.softStrawberry)
                            Text(String(format: String(localized: "celebration.stickerUnlockedFormat"), unlockedStickerName))
                                .font(PactFonts.interMedium(14))
                                .foregroundStyle(PactPalette.softInkPrimary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.84), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    } else {
                        HStack(spacing: 12) {
                            Text("\(max(streakCount, 1))")
                                .font(PactFonts.frauncesBold(24))
                                .monospacedDigit()
                                .foregroundStyle(PactPalette.inkPrimary)

                            Text(String(format: String(localized: "celebration.streakCollectFormat"), remainingDays))
                                .font(PactFonts.interRegular(13))
                                .foregroundStyle(PactPalette.inkSecondary)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(PactPalette.paperCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .opacity(copyVisible ? 1 : 0)
                .offset(y: copyVisible ? 0 : (reduceMotion ? 0 : 10))

                Spacer(minLength: 16)

                // Bottom Full-Width Primary CTA + See My Seal Wall Link
                VStack(spacing: 10) {
                    Button {
                        PactHaptics.tap()
                        onShare()
                    } label: {
                        Text(theme == .softGirl
                             ? String(format: String(localized: "celebration.shareDaySoftGirlFormat"), dayNumber)
                             : String(format: String(localized: "celebration.shareDayFormat"), dayNumber))
                            .font(theme == .softGirl ? PactFonts.interBold(16) : PactFonts.interSemiBold(16))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 54)
                            .background(
                                theme == .softGirl ? PactPalette.softBerry : sealColor,
                                in: RoundedRectangle(cornerRadius: theme == .softGirl ? 20 : 16, style: .continuous)
                            )
                            .shadow(
                                color: (theme == .softGirl ? PactPalette.softStrawberry : sealColor).opacity(0.32),
                                radius: 14,
                                x: 0,
                                y: 8
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("celebrationShareButton")

                    Button {
                        PactHaptics.tick()
                        onSeeSealWall()
                    } label: {
                        Text(String(localized: "celebration.seeSealWall"))
                            .font(PactFonts.interMedium(15))
                            .foregroundStyle(theme == .softGirl ? PactPalette.softRoseDeep : PactPalette.waxDeep)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 48)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("celebrationDismissButton")
                }
                .opacity(copyVisible ? 1 : 0)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .accessibilityAddTraits(.isModal)
        .onAppear {
            runM2DropSequence()
        }
        .onDisappear {
            pendingTasks.forEach { $0.cancel() }
            pendingTasks.removeAll()
        }
    }

    private var softGirlPetalsOverlay: some View {
        ZStack {
            Ellipse().fill(Color(pactHex: "#FF9DB6")).frame(width: 18, height: 10).rotationEffect(.degrees(-30)).position(x: 62, y: 120)
            Ellipse().fill(Color(pactHex: "#FFB3C6")).frame(width: 20, height: 11).rotationEffect(.degrees(25)).position(x: 325, y: 140)
            Ellipse().fill(Color(pactHex: "#FFC1CF")).frame(width: 16, height: 9).rotationEffect(.degrees(50)).position(x: 88, y: 310)
            Ellipse().fill(Color(pactHex: "#FF9DB6")).frame(width: 18, height: 10).rotationEffect(.degrees(-15)).position(x: 310, y: 345)
            Ellipse().fill(Color(pactHex: "#FFB3C6")).frame(width: 14, height: 8).rotationEffect(.degrees(10)).position(x: 196, y: 76)
            SoftStarShape().fill(PactPalette.softGoldStar).frame(width: 18, height: 18).position(x: 342, y: 245)
            SoftStarShape().fill(PactPalette.softGoldStar).frame(width: 14, height: 14).position(x: 44, y: 215)
        }
        .allowsHitTesting(false)
    }

    private func schedule(_ delay: Double, _ block: @escaping () -> Void) {
        let item = DispatchWorkItem(block: block)
        pendingTasks.append(item)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    private func runM2DropSequence() {
        PactHaptics.prepareForPress()
        withAnimation(.easeOut(duration: 0.22)) {
            bgVisible = true
        }
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.30)) {
                sealLanded = true
                copyVisible = true
            }
            schedule(0.25) { PactHaptics.successNotification() }
        } else {
            withAnimation(PactMotion.sealDropSpring) {
                sealLanded = true
            }
            schedule(0.41) {
                PactHaptics.rigid()
                withAnimation(.easeOut(duration: 0.45)) {
                    dentExpanded = true
                }
            }
            schedule(0.52) {
                withAnimation(.easeOut(duration: 0.40)) {
                    copyVisible = true
                }
            }
            schedule(0.56) {
                PactHaptics.successNotification()
            }
        }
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
        rigidGen.prepare()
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

    static func successNotification() {
        notifGen.prepare()
        notifGen.notificationOccurred(.success)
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
