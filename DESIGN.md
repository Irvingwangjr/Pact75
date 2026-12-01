# Pact75 — Design System (`DESIGN.md`)

> **Aesthetic Direction**: **Editorial Paper & Wax Seal** (Warm Linen Paper + Crisp Book Typography + Tactile Terracotta Wax Seal)  
> **Surface Mode**: `Operate` (daily execution journal) with one authored `Experience` ritual moment (the daily Wax Seal stamp).  
> **4.3(a) Isolation**: Light-mode primary warm editorial paper journal — zero dark OLED cards, zero neon cyan gradients, zero 4-tab instrument dashboards.

## 1. Color Tokens (All Body Text ≥ 4.5:1 WCAG AA)

| Token | Hex | Role | Contrast Check |
|---|---|---|---|
| `paperCanvas` | `#F7F3EC` | Warm linen page background | Base surface |
| `paperCard` | `#FFFFFF` | Primary tactile paper sheet surface | Crisp separation via 1pt border |
| `paperElevated` | `#EFE9DD` | Secondary inset surface (date pill, empty tile, stepper track) | Soft warm tonal step |
| `paperRule` | `#E4DCCE` | Hairline 1pt border / divider (elevation declared ONCE via border, zero ghost shadows) | Clean editorial ruling |
| `inkPrimary` | `#1C1917` | Primary headings, serif day counters, task titles | ~15.4:1 on `#F7F3EC` |
| `inkSecondary` | `#57534E` | Supporting captions, subtitles, inactive labels | ~6.9:1 on `#F7F3EC` |
| `inkMuted` | `#78716C` | Timestamps, secondary metadata | ~4.6:1 on `#FFFFFF` |
| `waxTerracotta` | `#B84A27` | Primary CTA, Wax Seal stamp, active pact seal | ~5.0:1 with `#FFFFFF` text |
| `waxTerracottaSoft` | `#F4E3DC` | Subtle wax-tinted fill for stamped badges & active pills | Tinted surface |
| `sageForest` | `#255E4E` | Completed checkmarks, stamped days on 75-day wall, hydration bar | ~7.3:1 on `#FFFFFF` |
| `sageSoft` | `#E3EFEA` | Completed row subtle wash | Tinted surface |
| `pauseAmber` | `#9A6324` | Pause / Rest Day shield state (distinct from missed/incomplete) | ~4.8:1 on `#FFFFFF` |
| `pauseSoft` | `#F5ECD9` | Pause Day card tint | Tinted surface |

## 2. Typography Hierarchy

- **Display / Day Counter**: `Font.system(size: 40, weight: .bold, design: .serif)` (`New York` serif), tight `-0.6` tracking, `.monospacedDigit()`. Example: `Day 14 of 75`.
- **Section Heading**: `Font.system(.title3, design: .serif, weight: .semibold)` — **NO kickers or ALL-CAPS eyebrows above headings** (`impeccable` craft-floor ban).
- **Commitment Title**: `Font.body.weight(.semibold)` (SF Pro) in `inkPrimary`.
- **Numeric Telemetry (oz / mL / pages / streak)**: `.monospacedDigit()` on all dynamic numbers.

## 3. Layout, Surface & Motion Rules

- **Navigation Skeleton**: 3-Tab native iOS journal (`Today` · `Journey` · `Pacts`) with clean `NavigationStack`.
- **Elevation Declared Once**: `paperCard` uses a crisp `1pt` `paperRule` border with `14pt` corner radius — NEVER stack soft drop shadows under borders, NEVER nest cards inside cards, NEVER use one-sided colored accent stripes on rounded cards.
- **Icons**: Consistent Apple SF Symbols (`seal.fill`, `drop.fill`, `book.closed.fill`, `figure.walk`, `pause.circle.fill`, `calendar`, `checkmark`) — NEVER raw emojis standing in for UI icons.
- **One Authored Motion**: Completing the final commitment of the day triggers a crisp **Terracotta Wax Seal stamp** (`scaleEffect` spring settle + `UIImpactFeedbackGenerator(.heavy)`), respecting `@Environment(\.accessibilityReduceMotion)`.
- **Above-the-Fold Paywall**: Sticky bottom primary CTA (`paywallPurchaseButton`) + Restore Purchases (`paywallRestoreButton`) always hittable without scrolling on all iPhone sizes.
