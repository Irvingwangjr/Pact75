# Sweet Promise Share Card (`sweet-promise`)

## Why
Users want a warm, expressive keepsake card to mark earned milestones (starting with the approved Sweet Promise pink-paper, taped coastal print, and red-heart visual direction) without altering the app's single Keepsake editorial UI or exposing private journal entries.

## What Changes
1. **Third native share layout (`PactShareCardLayout.sweetPromise`)**:
   - Picker order and short localized labels: **Sweet** (`shareLayout_sweetPromise`), **Postcard** (`shareLayout_postcard`), **Sea blue** (`shareLayout_seaBlue`).
   - Default layout for new shares opened from Journey, daily seal celebration, and closing page.
   - Existing QA launch routes `-qaScreen sharecard` and `-qaScreen sharecard_blue` continue to open Postcard and Sea blue explicitly.
   - New QA launch route `-qaSeedSample -qaScreen sharecard_sweet` reuses `sealcelebration` seeding so Day 14 is fully completed (14 earned consecutive days) and opens Sweet Promise.
2. **Single-source-of-truth 360×450 canvas (1080×1350 px at 3×)**:
   - Renders bundled text-free `SweetPromisePaper` (1080×1350) edge-to-edge when at least 1 seal is earned.
   - Places an expressive white bold italic serif headline (enlarged ~18%: 103pt hero numeral, 57pt secondary Latin, 40pt CJK label, `minimumScaleFactor(0.52)`) with a crisp raspberry offset shadow (`(3, 4)`) positioned at `y = 14% + 1pt` so baseline/descenders and shadow clear the tape while matching `build/Day14.png` across `en`, `zh-Hans`, `ja`, `de`, and `es`.
   - Places a handwritten dark cherry annotation (`Caveat-Bold` / CJK `LXGWWenKaiLite-Medium`) at `y = 89%` and a small bold dark cherry `Pact75` wordmark at `y = 96%`.
   - Identical `PactShareCardCanvas` powers live preview and `ImageRenderer` export, freezing `.dynamicTypeSize(.large)` on the fixed-format `360×450` artwork canvas only (sheet controls continue to scale with user Dynamic Type).
3. **Honest earned progress, contiguous calendar-day check (gaps & pauses), and zero-seal protection**:
   - Progress uses actual earned sealed count (`snapshot.completedDaysCount`) over real pact duration (`snapshot.cells.count`, supporting 30/60/75/90 days); Day 14 sample with 13 earned shows `13 / 75`, never unearned seals.
   - Uses localized `Day N / T` **only** when `N` seals form strictly contiguous calendar days from `snapshot.startDateKey` through the last earned seal (`cells.prefix(N)` all `.completed` with `dayNumber == 1...N`, first cell matches `startDateKey`, strictly increasing `dateKey`s, and `calendarDaysBetween(startDateKey, last.dateKey) == N - 1`), catching pauses anywhere before/at the last earned seal (including Day 1) even though `PactCalendarEngine` skips paused dates in `snapshot.cells`.
   - Otherwise (missed days or pauses prior to the last earned seal) renders localized `N / T` with a neutral seals-earned caption (`N seals earned.`) without false streak/week claims and without disclosing pause reasons.
   - Shows the matching `"Two weeks of showing up."` caption strictly for a full first 14 contiguous calendar sealed days from Day 1 (never for 13 earned, gapped 14, or 14 across 15 calendar days with a pause).
   - Zero seals (`sealedCount == 0`): shows no celebratory heart artwork (`SweetPromisePaper` suppressed), disables export, and `PactShareCardRenderer.renderImage(for:)` returns `nil`.
   - Retains Postcard and Sea blue layouts, headlines, and privacy guarantees intact.
4. **Privacy & documentation**:
   - `PactShareCardModel` structurally holds only public counters/layout state (`sealedCount`, `totalDays`, `isConsecutiveFromDayOne`, `layout`, `coverIndex`), excluding user names, pact titles, notes, letters, dates, and personal photos.
   - `share.privacyCaption` across all 5 locales truthfully states that only preset artwork and progress (seals, pact duration, and milestone) are shared, while names, photos, notes, and letters stay private.
   - Updates `DESIGN.md`, `ux/adaptive/HANDOFF.md`, `TEST_PLAN.md`, all 5 `Localizable.strings`, and `scripts/sim_visual_qa.sh`.
5. **Bundled artwork**: The approved Sweet Promise `AppIcon` (1024×1024 opaque source) and `SweetPromisePaper` (1080×1350 text-free, stock-style generated coastal scene with taped corners and heart wax) are bundled in the asset catalog.

## Non-Goals
- No global UI reskin, alternate app themes, or navigation changes.

## Design & Edge Cases
- **Zero seals**: Sweet Promise renders a quiet blush-pink placeholder with an empty dashed seal ring and localized `share.zeroSealHeadline` — no red heart, no caption, no export.
- **Day 14 sample (13 earned, Day 14 open)**: `sealedCount == 13`, `totalDays == 75`, `isConsecutiveFromDayOne == true` → headline `"Day 13 / 75"`, steady caption (not `"Two weeks..."`).
- **Complete Day 14 (14 earned, Days 1–14 sealed)**: `sealedCount == 14`, `totalDays == 75`, `isConsecutiveFromDayOne == true` → headline `"Day 14 / 75"`, caption `"Two weeks of showing up."`.
- **Gapped or paused 14 seals (e.g. missed Day 2, or 14 earned seals across 15 calendar days with a pause on Day 1 or Day 8)**: `sealedCount == 14`, `isConsecutiveFromDayOne == false` → headline `"14 / 75"`, neutral caption `"14 seals earned."` (no false two-weeks claim, no pause-reason disclosure).
- **All durations (30 / 60 / 75 / 90)**: denominator reads real `snapshot.cells.count`; reaching `sealedCount >= totalDays` consecutively displays the pact-completion caption (`"Promise kept, all the way."`) even for 30-day pacts.
- **Accessibility & 5-locale fit**: Decorative shadow text and background art are hidden from VoiceOver; foreground headline keeps `shareCardHeadline` identifier with clean localized label; 3-option picker uses short labels with single-line scaling to prevent crowding or clipping.

## Tasks
- [x] Add Sweet Promise spec (`specs/changes/sweet-promise.md`) and test-plan leaf (`TEST_PLAN.md`).
- [x] Add 5-locale strings (`en`, `zh-Hans`, `ja`, `de`, `es`) for Sweet Promise picker label, headlines, and honest milestone/seals captions.
- [x] Implement `.sweetPromise` in `PactShareCardView.swift`, `PactTheme.swift`, and `ContentView.swift` (default for new shares, explicit QA routes preserved, new `sharecard_sweet` seeded with complete Day 14).
- [x] Add `sharecard_sweet` capture to `scripts/sim_visual_qa.sh` and update `DESIGN.md` and `ux/adaptive/HANDOFF.md`.
- [x] Add deterministic XCTests (gaps, mid-pact & Day 1 pauses across 15 calendar days, zero seals, 30/60/75/90 durations, privacy, `SweetPromisePaper` asset check, 1080×1350 renders, Dynamic Type canvas invariance, permanent `SweetPromise14` `XCTAttachment`) and XCUITests (3-layout switching, default Sweet Promise, earned count, accessibility, export enablement, `sharecard_sweet` route).
