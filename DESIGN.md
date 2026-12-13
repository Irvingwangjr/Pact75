# Pact75 — Design System (`DESIGN.md`)

> **Keepsake · iPhone v1.0** uses cream paper, illustrated landscapes and rose wax. This is the single presentation for the whole app. The diary and dated collection of seals define its identity. Avoid neon, instrument dashboards, alternate skins and performance scoreboards.

## Start and return
- Welcome gives priority to quick setup. Pick a duration, edit daily promises, sign once. Day 1 is immediately usable. The optional questionnaire recommends content only. Every question has Skip.
- Today, Journey and Pacts share tokens, hierarchy and artwork. Use a landscape as a paper print, a small taped edge and illustrated objects for repeatable habits. All six entry types use the same paper.
- Today shows the saved weekly cue below the print. An unfinished day has a dashed empty seal position. Show the earned impression only after the final action. Never award one for a pause. The signature stamp is a separate contract mark.
- Weekly history uses seven positions and the targets effective on each day. Show the next editable date during cooldown. A saved amendment becomes effective the following local day.
- One filled primary action per step. Water selection is a draft until Add. Reading has one stepper. Walking starts with a timer and offers manual completion as a link. Mark the selected cover with a stroke and a check.
- The English [54-state prototype](ux/adaptive/README.md) includes exploratory states. See [implementation boundaries](ux/adaptive/HANDOFF.md).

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

Sweet Promise pink and bright red heart artwork is reserved for the app icon and sharing; the core journal palette remains cream, rose and sage.

## 2. Typography Hierarchy

- **Display / Day Counter**: `Font.system(size: 40, weight: .bold, design: .serif)` (Fraunces or system serif), tight `-0.6` tracking, `.monospacedDigit()`. Example: `Day 14 of 75`.
- **Section Heading**: `Font.system(.title3, design: .serif, weight: .semibold)` — **NO kickers or ALL-CAPS eyebrows above headings** (`impeccable` craft-floor ban).
- **Commitment Title**: `Font.body.weight(.semibold)` (SF Pro) in `inkPrimary`.
- **Numeric Telemetry (oz / mL / pages / streak)**: `.monospacedDigit()` on all dynamic numbers.

- **Handwriting** is reserved for annotations and signatures. Controls, numbers, dates, eligibility, prices and progress use readable type.

## 3. Layout, Surface & Motion Rules

- **Navigation Skeleton**: 3-Tab native iOS journal (`Today` · `Journey` · `Pacts`) with clean `NavigationStack`.
- **Elevation Declared Once**: `paperCard` uses a crisp `1pt` `paperRule` border with `14pt` corner radius — NEVER stack soft drop shadows under borders (wax seals excepted), NEVER nest cards inside cards, NEVER use one-sided colored accent stripes on rounded cards.
- **Icons**: Consistent Apple SF Symbols (`seal.fill`, `drop.fill`, `book.closed.fill`, `figure.walk`, `pause.circle.fill`, `calendar`, `checkmark`) — NEVER raw emojis standing in for UI icons.
- **Wax Seal Component (`WaxSealView`)**: natively drawn hand-poured seal (irregular lobed outline, light-to-shadow sheen, embossed inner ring, small deterministic tilt per day). Used for every stamped day on the Journey wall (the wall becomes a *collection*), the daily completion banner and the Postcard / Sea blue share cards. A soft seal drop shadow is the one allowed shadow in the system.
- **Keepsake Share Cards (`PactShareCardCanvas`, 360×450 logical → 1080×1350 px at 3×)**: Three native layouts (**Sweet Promise** default — picker label `Sweet` — plus **Postcard** and **Sea blue**) rendered from a single shared preview/export canvas. Sweet Promise places bundled `SweetPromisePaper` edge-to-edge, reserving the top 28% for an expressive white bold italic serif earned-progress headline (`Day N / T` strictly for consecutive sealed days from Day 1, else localized `N / T`) with a crisp raspberry offset shadow, a dark cherry handwritten annotation (`Caveat-Bold` / CJK `LXGWWenKaiLite-Medium`) at y 89%, and a small bold dark cherry `Pact75` mark at y 96%. Zero earned seals suppresses the celebratory heart artwork and disables export; private names, titles, notes, letters, and photos are structurally excluded.
- **Completion State**: done = soft sage check + full bar; in progress = rose bar. No strikethrough on completed rows.
- **Light Only**: `UIUserInterfaceStyle = Light` in `Info.plist` so system chrome never mixes dark controls into the paper UI.
- **One Authored Motion**: Completing the final commitment of the day triggers a crisp **rose wax seal stamp** (`scaleEffect` spring settle + `UIImpactFeedbackGenerator(.heavy)`), respecting `@Environment(\.accessibilityReduceMotion)`.
- **Above-the-Fold Paywall**: Sticky bottom primary CTA (`paywallPurchaseButton`) + Restore Purchases (`paywallRestoreButton`) always hittable without scrolling on all iPhone sizes.

- **Billing**: Only promise the seven-day free trial after confirming the yearly offer and eligibility. Display the localized amount and renewal period beside the action. Provide restore, legal links and a free exit to the journal.
