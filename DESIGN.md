# Pact75 — Design System (`DESIGN.md`)

> **Aesthetic Direction (v2, 2026-12-01)**: **Soft Journal & Rose Wax Seal** — cream paper, serif headlines, collectible hand-poured rose wax seals and soft sage. Tuned for the 18–34 self-care / "glow up" audience (competitor reviews reward *aesthetic*, *cute*, *pretty*), while staying calmer than pink "coquette" competitors.  
> **Surface Mode**: `Operate` (daily execution journal) with one authored `Experience` ritual moment (the daily Wax Seal stamp).  
> **4.3(a) Isolation**: Light-mode primary warm editorial paper journal — zero dark OLED cards, zero neon cyan gradients, zero 4-tab instrument dashboards.

## 1. Color Tokens (All Body Text ≥ 4.5:1 WCAG AA)

| Token | Hex | Role | Contrast Check |
|---|---|---|---|
| `paperCanvas` | `#FBF6F1` | Cream paper page background | Base surface |
| `paperCard` | `#FFFDFB` | Paper sheet surface | 1pt `paperRule` border |
| `paperElevated` | `#F5EDE7` | Inset surface (date pill, empty tile, stepper track) | Soft tonal step |
| `paperRule` | `#ECE0D8` | Hairline border / divider | Editorial ruling |
| `inkPrimary` | `#2E2422` | Headings, day counters, task titles | 14.1:1 on `#FBF6F1` |
| `inkSecondary` | `#6E5F5A` | Captions, subtitles | 5.7:1 on `#FBF6F1` |
| `inkMuted` | `#7A6B65` | Timestamps, metadata | ≥4.5:1 on `#FFFFFF` |
| `waxTerracotta` (rose wax) | `#B04459` | Primary CTA, wax seals, in-progress bars | 5.5:1 with `#FFFFFF` text |
| `waxTerracottaSoft` | `#F9E6E9` | Rose-tinted fill (today cell, stamped banner) | Tinted surface |
| `sageForest` (soft sage) | `#47725F` | Completed checkmarks & finished progress | 5.5:1 with `#FFFFFF` |
| `sageSoft` | `#E6F0EA` | Completed row wash | Tinted surface |
| `pauseAmber` | `#97693A` | Pause / Rest Day shield | 4.8:1 on `#FFFFFF` |
| `pauseSoft` | `#F7ECDD` | Pause Day tint | Tinted surface |

> Token names are kept from v1 for source stability; values changed in v2.

## 2. Typography Hierarchy

- **Display / Day Counter**: `Font.system(size: 40, weight: .bold, design: .serif)` (`New York` serif), tight `-0.6` tracking, `.monospacedDigit()`. Example: `Day 14 of 75`.
- **Section Heading**: `Font.system(.title3, design: .serif, weight: .semibold)` — **NO kickers or ALL-CAPS eyebrows above headings** (`impeccable` craft-floor ban).
- **Commitment Title**: `Font.body.weight(.semibold)` (SF Pro) in `inkPrimary`.
- **Numeric Telemetry (oz / mL / pages / streak)**: `.monospacedDigit()` on all dynamic numbers.

## 3. Layout, Surface & Motion Rules

- **Navigation Skeleton**: 3-Tab native iOS journal (`Today` · `Journey` · `Pacts`) with clean `NavigationStack`.
- **Elevation Declared Once**: `paperCard` uses a crisp `1pt` `paperRule` border with `14pt` corner radius — NEVER stack soft drop shadows under borders (wax seals excepted), NEVER nest cards inside cards, NEVER use one-sided colored accent stripes on rounded cards.
- **Icons**: Consistent Apple SF Symbols (`seal.fill`, `drop.fill`, `book.closed.fill`, `figure.walk`, `pause.circle.fill`, `calendar`, `checkmark`) — NEVER raw emojis standing in for UI icons.
- **Wax Seal Component (`WaxSealView`)**: natively drawn hand-poured seal (irregular lobed outline, light-to-shadow sheen, embossed inner ring, small deterministic tilt per day). Used for every stamped day on the Journey wall (the wall becomes a *collection*), the daily completion banner and the share card. A soft seal drop shadow is the one allowed shadow in the system.
- **Completion State**: done = soft sage check + full bar; in progress = rose bar. No strikethrough on completed rows.
- **Light Only**: `UIUserInterfaceStyle = Light` in `Info.plist` so system chrome never mixes dark controls into the paper UI.
- **One Authored Motion**: Completing the final commitment of the day triggers a crisp **Terracotta Wax Seal stamp** (`scaleEffect` spring settle + `UIImpactFeedbackGenerator(.heavy)`), respecting `@Environment(\.accessibilityReduceMotion)`.
- **Above-the-Fold Paywall**: Sticky bottom primary CTA (`paywallPurchaseButton`) + Restore Purchases (`paywallRestoreButton`) always hittable without scrolling on all iPhone sizes.
