# Proposal: App #3 — `Pact75: 75 Day Challenge` (去商标版自定义重启挑战)

- **Date**: 2026-12-01
- **Status**: Draft — Pending Owner Approval on Name & Scope
- **Target Repo**: `/Users/bytedance/workspace/agent-workspace/Pact75` (`Irvingwangjr/Pact75`)
- **Hard Cutoff**: **2026-12-15 Submit v1.0 to App Store Connect** (If missed → immediately pivot to App #4 `Spriglog`)
- **Launch Locale Scope**: **EN-first (`en-US`)** for speed to hit 1/1 & 1/4 New Year wave (add multi-locale in v1.1 if Day-14 signal is positive)

---

## 1. Why (Grounded in 2026 Competitor Pain & PR #51 Approved Strategy)

Empirical review of the top 3 incumbents (`75 Hard` 6,405 ratings, `75 Days Challenge` 8,972 ratings, `Her 75` 5,412 ratings — **253 written reviews in 2026**) shows proven `$40–$50/yr` willingness to pay paired with 5 glaring pain points:
1. **Pay-to-enter / No free trial** (`Her 75`: `$7.99/wk` or `$50/yr` hard wall before entering the app; daily crashes).
2. **Rug-pulled lifetime buyers & broken logins** (`75 Hard`: forced legacy one-time buyers onto subscriptions; login loop kicking users out daily).
3. **Rigid, unforgiving tracking** (`75 Days Challenge` & `Her 75`: can't pause for illness/rest days, hard to backfill yesterday, bugs resetting streaks to Day 1, "unlimited challenges" restricted to 1 active challenge).
4. **Shallow checklist UX** (`75 Hard` / `75 Days Challenge`: no built-in oz/mL hydration counter or reading page stepper — *"glorified checklist"*).
5. **Trademark hazard**: `75 HARD` (Andy Frisella) & `75 Soft Challenge™` carry aggressive App Store 5.2.1 takedown risk.

---

## 2. Brand Name & Apple 4.3(a) / 5.2.1 Compliance

### App Store US Name Collision Check (Verified 2026-12-01)
| Candidate | US App Store Collisions | Proposed Store Title (`<= 30 chars`) | Positioning |
|---|---|---|---|
| **`Pact75`** *(Recommended)* | **0 matches** | `Pact75: 75 Day Challenge` (24 chars) | Crisp, gender-neutral "75-day pact with yourself" |
| **`Vow75`** | **0 matches** | `Vow75: 75 Day Challenge` (23 chars) | Softer lifestyle/self-growth feel |
| **`Mark75`** | **0 matches** | `Mark75: 75 Day Reset` (20 chars) | Minimalist stamp-off-each-day journal |

### Non-Negotiable Compliance Guardrails
- **Trademark Firewall (Guideline 5.2.1)**: ZERO occurrences of `"75 Hard"`, `"75 Soft"`, or `"Andy Frisella"` anywhere in app name, subtitle, keywords, screenshots, UI strings, code comments, or short-form video scripts.
- **No Hardcoded Copyrighted 5-Rule Preset**: Ship flexible customizable templates (`75-Day Classic Reset`, `30-Day Habit Sprint`, `60-Day Deep Focus`, `90-Day Seasonal Build`, or fully custom 7–100 day pacts) where users pick & edit their own daily commitments.
- **Apple 4.3(a) Visual Isolation**: 100% distinct from `SubPulse` & `LapPulse` (dark OLED instrument panels):
  - Theme: **`Editorial Paper & Wax Seal`** — Warm Linen `#F7F3EC`, Crisp Paper Cards `#FFFFFF` (`1pt #E5DED2`), Terracotta Wax Seal `#C85A32`, Deep Forest Sage `#2E6F5E`, `New York` / Serif day-counter typography (`Day 14 / 75`).
  - Navigation: **3-Tab Paper Journal** (`Today` · `Journey` · `Pacts`), NOT a 4-tab telemetry dashboard.
- **Zero HealthKit in v1.0**: Avoids Regulated Medical Device review friction so we safely meet the **12/15** cutoff (HealthKit workout auto-check deferred to v1.1 after v1.0 approves).
- **100% On-Device Privacy (`Data Not Collected`)**: Local SwiftData + zero sign-up + private photo journal stored strictly inside app sandbox (optional FaceID/passcode lock in v1.1).

---

## 3. What Changes (v1.0 MVP Scope)

### Core Features
1. **3-Step Zero-Friction Onboarding (30-Second Aha)**
   - Pick challenge length (`30 / 60 / 75 / 90` days) → pick/customize daily commitments (3–7 habits) → tap **"Sign My Pact"** (crisp wax-seal haptic stamp animation) → land directly on **Day 1** (zero 20-screen questionnaire, zero forced paywall!).
2. **Rich Daily Commitment Types (`Today` Tab)**
   - **Check-off task** (e.g., *45 min Movement*, *Outdoor Walk*, *No Added Sugar*)
   - **Counter / Progress Bar task** — built-in **Hydration Tracker (`oz / mL` toggle, `+8 oz` / `+250 mL` quick tap)** & **Reading Pages (`+5 pages` stepper)** — directly answers *"No gallon tracker / glorified checklist"* 1★ reviews!
   - **Daily Journal / Private Progress Photo** (optional local `PhotosPicker` note per day).
   - **Day Complete Wax-Seal Celebration**: Completing all commitments triggers subtle editorial stamp animation + haptic + `ReviewPrompter` eligibility on Day 3+ milestones.
3. **Deterministic, Unbreakable Calendar Engine (`Journey` Tab)**
   - **Zero Day-Reset Bugs**: Pure date-keyed (`YYYY-MM-DD` local calendar) SwiftData state — timezone-safe, never corrupts or resets Day 14 back to Day 1.
   - **Yesterday Grace Backfill**: Easily switch to yesterday (or any past day in the pact) to log forgotten check-offs before midnight stress.
   - **Pause / Rest Day Shield**: Toggle a planned Rest/Sick Day without nuking the entire challenge (directly beats `Her 75` & `75 Days Challenge` 1★ complaints!).
   - **75-Day Editorial Stamp Grid**: Clean 5-column numbered paper stamp grid (`1..75`) + **4:5 Pact Milestone Share Card** (pure editorial typography + stamp progress grid — strictly NO body/weight comparison layouts to stay FTC & TikTok compliant!).
4. **Native Home Screen & Lock Screen Widgets (`WidgetKit`)**
   - Small (`Day 14 / 75 · 4/5 Done`), Medium (interactive progress checklist summary + streak), Lock Screen circular gauge — shared via App Group container.
5. **Honest 3-Tier Monetization (`StoreKit 2`)**
   - **Free Tier (Generous Trial)**: Full access to 1 active custom pact up to **Day 7** (all habit types, hydration/page counters, yesterday backfill, basic share card) — zero pay-to-enter wall, zero ads!
   - **Pact75 Pro**: **`$2.99/mo`** · **`$19.99/yr` (7-day free trial)** · **`$29.99` Lifetime one-time unlock** (explicitly honoring lifetime forever — direct counter-positioning vs `75 Hard`'s rug pull & `Her 75`'s `$50/yr`). Unlocks full 30/60/75/90-day duration beyond Day 7, **true unlimited simultaneous active pacts**, Pause/Rest Day shields, Home/Lock Screen Widgets, custom accent ink palettes, and CSV export.

---

## 4. Non-Goals (Strictly Excluded from v1.0)

- ❌ **No HealthKit / Apple Watch** in v1.0 (deferred to v1.1 after v1.0 approves cleanly).
- ❌ **No Friend Challenges / Cloud Accounts / Social Feeds** (major crash/bug sink in `Her 75` & `75 Days Challenge`; v1.0 is 100% local & rock-solid).
- ❌ **No 5-Language Transcreation in v1.0** (EN-first per PR #51 approved strategy to guarantee 12/15 submission).
- ❌ **No AI-generated body transformations or fake testimonials** in marketing assets.

---

## 5. Technical Design & Key Edge Cases

- **Data Model (`SwiftData`)**:
  - `Pact` (`id`, `title`, `targetDays`, `startDateKey: String`, `isActive`, `isArchived`, `accentStyle`, `createdAt`, `commitments: [PactCommitment]`, `dayLogs: [PactDayLog]`)
  - `PactCommitment` (`id`, `title`, `kind: .check | .waterOz | .waterMl | .pages | .minutes`, `targetValue: Double`, `stepValue: Double`, `sortOrder`)
  - `PactDayLog` (`dateKey: String`, `status: .active | .completed | .paused`, `progressByCommitmentID: [UUID: Double]`, `note: String`, `photoFilename: String?`)
- **Critical Edge Cases**:
  1. **Daylight Saving Time / Timezone Travel**: Day numbering (`Day 1 .. targetDays`) is computed strictly from `Calendar.current.dateComponents([.day], from: startDay, to: currentDay)` on normalized `YYYY-MM-DD` keys minus `pausedDaysCount` — NEVER raw `timeIntervalSince / 86400`, preventing off-by-one or Day-1 reset bugs!
  2. **Pause Day Semantics**: Marking a day `.paused` freezes the pact day counter so a 75-day pact extends its end date by +1 day rather than breaking the streak or falsely advancing day count.
  3. **Mid-Pact Editing**: Editing or adding a commitment only affects today and future days; historical `PactDayLog` completion status remains intact.
  4. **Free Day-7 Gate**: After Day 7 on a free pact, historical Day 1–7 logs remain 100% readable forever (never trapping user data!); advancing to Day 8+ prompts Pro cleanly.
  5. **Demo / Review Mode**: Built-in 1-tap **"Load Sample Day 14 Pact"** toggle in Settings (for App Review 2.1 & Seedance/真机录屏 demo filming without manually tapping 14 days!).

---

## 6. Daily Execution Schedule (12/2 → 12/14 — Hard Cutoff 12/15)

| Dates | Milestone | Deliverable |
|---|---|---|
| **12/1 (Today)** | Owner approves Name + Proposal | Confirm `Pact75` + scope; check Astro/ASA search popularity for `75 day challenge` / `30 day challenge` |
| **12/2–12/3** | Repo scaffold + Core Engine & Unit Tests | `/Users/bytedance/workspace/agent-workspace/Pact75`, `PactCalendarEngine` (DST/Pause/Backfill 100% unit-tested), `SwiftData` models, `TEST_PLAN.md` |
| **12/4–12/6** | Editorial Paper UI (`Today`, `Journey`, `Pacts`) + Widgets | Warm Linen & Wax Seal theme, hydration/page counters, 75-day stamp grid, 4:5 Share Card, `WidgetKit` |
| **12/7–12/8** | StoreKit 2 + XCUITests + Visual QA | 3-tier Paywall (sticky CTA), 100% `TEST_PLAN.md` automated coverage, `preflight_audit.py` 0 errors |
| **12/9–12/11** | ASC Setup + Screenshots + TestFlight | App Icon (Editorial Wax Seal), 5 Apple-editorial screenshots (6.9"), IAP/Subscriptions (all 175 storefronts incl. CHN), TestFlight real-device QA |
| **12/12–12/14** | **Submit v1.0 to App Store Review** | **Hard Stop-Loss: 12/15**; parallel: record real-device footage for Seedance AI short-video pipeline (`12/20–1/15`) |
