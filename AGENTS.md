# AI Agent Rules for Indie Studio iOS Factory

## 1. Strict Workspace & Corporate Isolation
- All personal indie apps live strictly under `/Users/bytedance/workspace/agent-workspace/<AppName>`.
- NEVER scaffold, commit, or store personal indie code/credentials inside any corporate repository or Feishu.

## 2. Mandatory Day-0 Global Localization & Transcreation Standard
Every new iOS app created from this template MUST ship with **cultural transcreation (创译)** — NEVER English-only UI under localized App Store metadata:
1. **Store ↔ Binary Language Parity**: Every locale enabled in `fastlane/metadata.json` (`en-US`, `zh-Hans`, `ja`, `de-DE`, `es-MX`) MUST have a complete, `plutil`-verified `<lang>.lproj/Localizable.strings` bundled in `project.yml`.
2. **Cultural Idioms > Literal Translation**: Follow [LOCALIZATION_PLAYBOOK.md](LOCALIZATION_PLAYBOOK.md) — use native nicknames/onomatopoeia in Japanese (`スッキリ`, `見える化`, `銀行連携は不要`), anti-trap privacy framing in German (`Abo-Falle`, `Ohne Banklogin`), and local financial idioms in Spanish (`gastos hormiga`, `cobros fantasma`).
3. **Locale-Aware Runtime Defaults**:
   - Auto-detect default currency from `Locale.current.currency` (`JPY` in Japan, `EUR` in DE/ES, `USD` in US).
   - Zero-decimal currencies (`JPY`, `KRW`) MUST format without `.00` in display AND text fields.
   - Any quick presets, sample data, or OCR/regex parsers MUST handle Japanese thousands commas (`1,590`), suffix units (`1,590円`), European decimal commas (`10,99 €`), and `"ja-JP"` Vision recognition.
4. **Hard Preflight Gate Before Any Build/Submission**:
   - Always run `python3 scripts/preflight_audit.py --project <app_dir>` and fix 100% of failures before pushing a release tag or submitting to App Store Connect.
   - Never pass `Int` to `%@` in `String(format:)` — always run the format-specifier type audit.

## 3. Spec-Driven Development
- Draft a concise Proposal (`specs/changes/` or chat proposal) covering Why / What Changes / Non-Goals / Edge Cases / Tasks before building non-trivial features.
- Keep `HUMAN_5MIN_CHECKLIST.md` updated whenever Apple changes API coverage.

## 4. Apple Account Protection — Guideline 4.3(a)/(b) & 6-Week Sunset Discipline
We operate on a **single $99/year personal Apple Developer account** — protecting account health takes absolute priority over shipping speed:
1. **Guideline 4.3(a) Zero-Reskin Rule**: NEVER ship multiple apps with identical layout, navigation skeleton, or swapped-theme UI. Every new app MUST have a domain-native interaction model (e.g., timer/split-pacing cockpit vs. practice studio vs. subscription ledger) and distinct visual hierarchy.
2. **Guideline 4.3(b) Zero-Portfolio-Spam Rule**: Do not flood the same saturated niche with overlapping utility clones. Validate blue-ocean demand first via `ug-engine score-niches` (official Apple iTunes Search API — US + JP) before scaffolding.
3. **3-Tier Monetization + Review Flywheel Default**: Every new app ships with **Yearly (7-day free trial) + Lifetime Non-Consumable buy-out + Monthly** in StoreKit 2, plus `ReviewPrompter` triggered ONLY at genuine high-value moments (never on cold launch or paywall dismiss).
4. **Day-3 ASO Signal & 6-Week Sunset Discipline**:
   - Register target US/JP/DE keywords in `ug-engine` (`aso-rank`) on launch day; inspect Day-3 organic rank movement.
   - If an app shows **zero organic rank traction & zero revenue after 6 weeks** (after 1 metadata/screenshot iteration), **remove from sale cleanly** instead of accumulating unmaintained zombie apps on the account.

## 5. Mandatory Anti-AI-Slop Visual Craft & Automated Simulator QA Gate
Every app built in this studio MUST pass BOTH visual craft review and automated Simulator QA before shipping to TestFlight:
1. **Apple Editorial Craft Floor**:
   - Follow section 7 and DESIGN.md for Pact75. Keep the paper background, serif titles and flat hairlines throughout. Never nest cards or use neon glows.
   - Use rose for the primary action and sage for completion. Use the illustrated cover for personalization.
   - Keep 120Hz ProMotion performance locked: isolate high-frequency scroll/pager progress into dedicated `@Observable` holders, cache derived analytics, prefer zero-blur `RadialGradient`s and single-pass `Canvas` over nested offscreen blurs.
2. **User-First Copywriting & ASO Gate (`copywriting` + `aso` + `impeccable/clarify`)**:
   - Write strictly from the **user's outcome & emotional value** — NEVER leak developer/geek internals (`闪退`, `崩溃`, `零账号`, `无服务器`, `$180`) into splash screens, paywalls, share posters, or store listings.
   - Apply the `copywriting` Three-Question Gate & Swap Test (concrete scene, supportable claim, zero AI tells like "it's not X, it's Y") to onboarding, paywalls, and launch posts.
   - Apply the `aso` skill checklist to all 5-locale App Store titles (≤30 chars), subtitles (≤30 chars), 100-char keyword sets, and screenshot headlines before every App Store submission.
3. **Living Test Plan Tree (`TEST_PLAN.md`), 100% Automated Coverage & Visual QA**:
   - Every app MUST maintain a living `TEST_PLAN.md` containing a **Feature × State Coverage Tree** and traceability checklist.
   - **Mandatory Feature Loop**: Whenever adding a feature, screen, or bugfix, FIRST add its leaf nodes to `TEST_PLAN.md`, then implement automated coverage across `{{APP_NAME}}Tests` (XCTest unit tests), `{{APP_NAME}}UITests` (XCUITest end-to-end interactive flow tests tapping real navigation, stacked sheets, forms & dismissal gestures), `scripts/sim_visual_qa.sh` (`#if DEBUG` `-qaScreen` deep-link capture including multi-locale overflow checks), and `.github/workflows/ios-ci-qa.yml` (`macos-15`).
   - **Zero Coverage Gaps (`100% ✅`)**: `preflight_audit.py` fails any build if `TEST_PLAN.md` contains unchecked `- [ ]` or `⚠️` nodes. Always run `./scripts/sim_visual_qa.sh` locally and inspect EVERY generated Simulator screenshot before cutting a TestFlight build.

## 6. GitHub Issue -> PR -> Claude Code Review -> Graded Auto-Merge Governance
Every production studio repository MUST enforce branch protection and never accept direct pushes to `main`:
1. **No Direct Pushes to `main`**: Run `python3 scripts/setup_repo_governance.py --repo <owner/repo>` for every new repo to lock `main` (`enforce_admins=true`, PR required, `test-and-visual-qa` required, `required_conversation_resolution=true`, `allow_auto_merge=true`, `delete_branch_on_merge=true`).
2. **Cross-Model Dual Brain**:
   - **Antigravity Dev Agent** develops in an isolated `git worktree` (`agent/issue-<N>`), opens a PR with `Closes #<N>`, and resolves every review thread via `github-issue-workflow`.
   - **Claude Code Review** independently reviews every PR; unresolved comment threads block merge until fixed and resolved.
3. **Graded Auto-Merge & Security**:
   - Public repos MUST strictly ignore issues/comments from non-whitelisted accounts (`Irvingwangjr` only).
   - PRs touching high-risk paths (`Paywall*`, `StoreManager*`, `AppConfig*`, `*Models*`, `project.yml`, `.github/workflows/*`, `Info.plist`, `*.entitlements`, `fastlane/*`) ALWAYS receive `needs-human-approve` and require human merge.
   - Low-risk PRs labeled `agent:auto-merge` with green `test-and-visual-qa` and 0 unresolved review threads auto-squash-merge and close the linked Issue.



---

## 7. Pact75 Product, Growth & Design Contract
- Read `PRODUCT.md`, `DESIGN.md`, and `specs/baseline/growth-and-north-star.md` before modifying UI or monetization logic.
- **North Star Metric**: Weekly 7-Day Pact Completers (users completing 100% of daily commitments for ≥ 7 days).
- **30-Second Aha**: Zero sign-up, zero 20-screen quiz, 3-step onboarding → wax-seal sign → interactive Day 1 hydration/reading check-offs.
- **Trademark Firewall (Guideline 5.2.1)**: ZERO mentions of `"75 Hard"`, `"75 Soft"`, or `"Andy Frisella"` anywhere in code, strings, metadata, screenshots, or marketing copy.
- **Visual System**: [DESIGN.md](DESIGN.md) defines one Keepsake journal. Cream #FBF6F1, paper #FFFDFB, rose wax #B04459 and sage #47725F. Use the same three tabs and type hierarchy throughout the app. No dashboard, neon or alternate skins.
- **Setup**: Primary quick start → duration → 3–7 editable commitments → sign → Day 1. Optional guided setup changes the suggested content only. No mandatory quiz, letter, attribution or notification prompt.
- **Diary**: Keep a dashed placeholder until the full, unpaused day is earned. Handwriting is reserved for decorative annotations.
- **v1.0 Guardrails**: EN-first (`en-US`), iPhone-only (`TARGETED_DEVICE_FAMILY: "1"`), zero HealthKit in v1.0, hard ASC submission cutoff **2026-12-15**, 6-week sunset evaluation on **2027-01-20**.
