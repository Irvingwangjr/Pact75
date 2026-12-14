# Pact75 — Living Test Plan & 100% Coverage Tree (`TEST_PLAN.md`)

> **Studio 100% Coverage Gate (Enforced by `preflight_audit.py` + `ios-ci-qa.yml`)**:
> 1. **Before implementing any new feature, screen, or bugfix**, add its leaf nodes to this tree first.
> 2. **Before committing or shipping to TestFlight**, every leaf node MUST be backed by automated tests (`Pact75Tests`, `Pact75UITests`, or `preflight_audit.py`) and marked `✅` (zero open gaps or unchecked items).

## Feature × State Coverage Tree (legacy coverage inventory)

Checkmarks record test traceability. Keepsake finishing coverage and acceptance gates are listed separately below; individual execution results belong in CI/PR records.

```text
Pact75 Test Coverage Tree (legacy test mappings)
├── 1. 快速签约为主，问卷为可选入口
│   ├── 1.1 Quick Start → 75 days → 3 unchanged defaults → sign → Day 1, strictly <30s … ✅ XCUITest
│   │   └── Extended customization → walking 20→15→20 → fourth promise → letter → sign → Day 1 (untimed) … ✅ XCUITest
│   ├── 1.2 可选问卷与每步跳过 … XCUITest
│   ├── 1.3 25 项 5 分类任务库（零卡路里/体重/节食、零 75 Hard/Soft 商标词） ............... ✅ XCTest (Unit)
│   ├── 1.4 确定性 4 人格映射 + 5 模板生成 + 3 种开始日期 + SwiftData 默认值迁移 .......... ✅ XCTest (Unit)
│   └── 1.5 动效与震动（PactMotion / PactHaptics，减弱动态效果降级保留震动） ............... ✅ XCTest + 📸
│
├── 2. 确定性日历与防丢天数引擎 (PactCalendarEngine + Issue #1)
│   ├── 2.1 YYYY-MM-DD 本地日历跨夏令时/跨时区不漂移、不跳回 Day 1 ......................... ✅ XCTest (Unit)
│   ├── 2.2 休假日暂停保护（Pause Shield 冻结天数并顺延结束日，不断连胜） .................. ✅ XCTest (Unit)
│   ├── 2.3 昨天补打卡（Yesterday Grace Backfill）实时重算连胜与印章墙 .................... ✅ XCTest + XCUITest
│   ├── 2.4 北极星指标（≥7 天完整盖章统计）与 Widget 快照序列化完整性 ...................... ✅ XCTest (Unit)
│   └── 2.5 重复 dateKey 日志防崩溃（uniquingKeysWith 合并） ............................... ✅ XCTest (Unit)
│
├── 3. 今日契约页 & 盖章完成反馈 (Today Tab + Issue #2)
│   ├── 3.1 普通勾选（无删除线）+ 饮水 oz/mL 计量条 + 阅读页数步进 ........................ ✅ XCTest + XCUITest + 📸
│   ├── 3.2 当日全完成弹出 160pt 火漆盖章动画浮层（8 句本地化鼓励文案 + 分享入口） ........ ✅ XCTest + XCUITest + 📸
│   ├── 3.3 昨天切换条补打卡与休假暂停开关即时生效 ........................................ ✅ XCUITest
│   ├── 3.4 免费前 7 天开放，第 8 天优雅引导 Pro（1–7 天历史永久可读） ..................... ✅ XCTest (Unit)
│   └── 3.5 主视图零 Sample 痕迹 + Today Tab 自定义 WaxSealShape 轮廓图标 ................. ✅ XCUITest + 📸
│
├── 4. 75天火漆印收集墙与分享 (Journey Tab + Issue #1 & #2)
│   ├── 4.1 75格火漆印收集墙渲染 + 点击历史日期回看弹窗 ................................... ✅ XCUITest + 📸
│   ├── 4.2 网格详情页复用第 8 天 Pro 校验且仅允许编辑今天/昨天（前天及更早只读） .......... ✅ XCTest (Unit)
│   └── 4.3 4:5 大火漆印里程碑海报（35% 卡片宽 WaxSealView + 零身材对比模板） .............. ✅ XCUITest + 📸
│
├── 5. 多契约库、设置、付费墙与导出 (Pacts Tab & StoreKit 2 + Issue #2)
│   ├── 5.1 「Developer / App Review」折叠区 1 键加载 Day 14 示例契约 ..................... ✅ XCUITest + 📸
│   ├── 5.2 非 Pro 尝试并行开启第 2 个契约 -> 弹出 Paywall ................................ ✅ XCUITest
│   ├── 5.3 Paywall 顶部 56pt WaxSealView + 吸底首屏免滚动 CTA + 恢复购买 ................. ✅ XCUITest + 📸
│   └── 5.4 饮水单位 oz <-> mL 切换 + CSV 仅导出日期和完成计数 ........................................ ✅ XCTest + XCUITest
│
├── 6. 合规、埋点与发版红线 (Compliance & Preflight Gate + Issue #1)
│   ├── 6.1 Localizable.strings 语法 / 占位符 / 商店元数据字数 / 3.1.2(c) EULA 链接 ........ ✅ preflight_audit CI
│   ├── 6.2 隐私清单声明 ProductInteraction + DeviceID 且 QA 静默 PostHog 匿名载荷 ........ ✅ XCTest + preflight CI
│   └── 6.3 商标防火墙（零 75 Hard / 75 Soft）+ 零 HealthKit + AppIcon 接线 ............... ✅ XCTest + preflight CI
│
└── 7. 视觉、多语、触觉 AHAP 与微调契约 (Soft Journal UX + Issue #6)
    ├── 7.1 克制项（Avoid）默认达成 + 未来日期不误判完成 .................................. ✅ XCTest (Unit)
    ├── 7.2 修订契约每周最多 1 次冷却校验（不抹除历史印章） ................................ ✅ XCTest (Unit)
    ├── 7.3 5 语言完整打包（含 25 项任务库与示例契约）+ 拉丁/CJK OFL 字体注册 ............. ✅ XCTest + 📸
    └── 7.4 Core Haptics 10 份 AHAP 打包与 CHHapticPattern 解析 + 降级回退 ................ ✅ XCTest (Unit)
```

## Traceability Checklist (legacy test mappings)

- [x] `1.1` Default Quick Start (`testOnboardingQuickDefaultPathUnderThirtySeconds`): fresh launch/reset → Quick Start → select 75 days → retain exactly three original promises (walking 20 min/day, reading 10 pages/day, water 64 fl oz/day) → sign → visible `Day 1 of 75`. Strict elapsed time **<30.0 seconds**, measured immediately before the Quick Start tap until Day 1 is visible; no edits, task-library visit, added tasks or optional letter, no skipped interactions or animation overrides.
- [x] `1.1` Extended customization (`testOnboardingQuickExtendedCustomizationPath`): independent fresh launch/reset; validate all default targets, adjust walking 20 → 15 → 20, open library and add stretching as the fourth promise, require the optional letter field and type `Keep going.`, sign and validate `Day 1 of 75`. Full interaction/validation coverage is retained separately, without the default-path timing budget.
- [x] `1.2` Guided and skip paths (`testOnboardingOptionalQuizSeeMyMatchPath`, `testOnboardingOptionalQuizSkipPathUnderThirtySeconds`)
- [x] `1.3` 25-task 5-category library contains zero calorie/weight/diet or trademark terms (`Pact75EngineTests.testTaskLibraryZeroDietAndTwentyFiveTasksAcrossFiveCategories`, `Pact75EngineTests.testTrademarkFirewallInTemplatesAndCopy`)
- [x] `1.4` Deterministic 4-persona mapping, 5-template generation, start date options & SwiftData defaults (`Pact75EngineTests.testDeterministicPersonaMappingAndTemplateGeneration`, `Pact75EngineTests.testStartDateOptionsResolution`, `Pact75EngineTests.testSwiftDataDefaultFieldsAndEncouragingQuotes`)
- [x] `1.5` Centralized `PactMotion` & `PactHaptics` with Reduce Motion fade fallback (`Pact75EngineTests.testSwiftDataDefaultFieldsAndEncouragingQuotes`)
- [x] `2.1` DST & timezone-safe YYYY-MM-DD day numbering never resets to Day 1 (`Pact75EngineTests.testDeterministicDayNumberingAcrossDSTAndCalendarDays`)
- [x] `2.2` Pause Day shield freezes day counter and extends target end date cleanly (`Pact75EngineTests.testPauseDayFreezesDayNumberAndPreservesStreak`)
- [x] `2.3` Yesterday backfill updates streak, completion count, and stamp grid live (`Pact75EngineTests.testYesterdayBackfillUpdatesStreakAndGrid`, `Pact75FlowUITests.testTodayHydrationWaxSealCelebrationBackfillAndPauseFlow`)
- [x] `2.4` North Star 7-day completion metric & WidgetSnapshot JSON round-trip (`Pact75EngineTests.testNorthStarMetricAndWidgetSnapshotSerialization`)
- [x] `2.5` Duplicate `dateKey` logs merge safely without crashing snapshot or CSV (`Pact75EngineTests.testDuplicateDateKeyLogsDoNotCrashSnapshotOrCSV`)
- [x] `3.1` Check-off (no strikethrough), oz/mL hydration counter, and reading page stepper (`Pact75EngineTests.testHydrationAndReadingProgressCompletion`, `Pact75FlowUITests.testTodayHydrationWaxSealCelebrationBackfillAndPauseFlow`)
- [x] `3.2` Completing all daily commitments triggers 160pt Wax Seal celebration overlay with 8 localized quotes (`Pact75EngineTests.testSwiftDataDefaultFieldsAndEncouragingQuotes`, `Pact75FlowUITests.testTodayHydrationWaxSealCelebrationBackfillAndPauseFlow`)
- [x] `3.3` Today/Yesterday segmented switcher and Pause Day toggle work live (`Pact75FlowUITests.testTodayHydrationWaxSealCelebrationBackfillAndPauseFlow`)
- [x] `3.4` Free 7-day cap preserves Days 1–7 read access permanently and gates Day 8+ (`Pact75EngineTests.testFreeDaySevenGatePreservesHistoryAndGatesDayEight`)
- [x] `3.5` Zero Sample badge in main Today view & custom `WaxSealShape` Today tab icon (`Pact75FlowUITests.testTodayHydrationWaxSealCelebrationBackfillAndPauseFlow`)
- [x] `4.1` 75-day wax seal collection wall renders and opens day detail sheet on tap (`Pact75FlowUITests.testSampleDay14JourneyStampWallAndShareCardFlow`)
- [x] `4.2` Journey detail sheet enforces Day 8+ Pro paywall & Today/Yesterday-only editable window (`Pact75EngineTests.testJourneyDayEightPaywallAndEditableWindowGuard`)
- [x] `4.3` 4:5 Hero Wax Seal Milestone Share Card opens/closes cleanly without body-comparison copy (`Pact75FlowUITests.testSampleDay14JourneyStampWallAndShareCardFlow`)
- [x] `5.1` Collapsible "Developer / App Review" section loads Sample Day 14 Pact (`Pact75FlowUITests.testSampleDay14JourneyStampWallAndShareCardFlow`)
- [x] `5.2` Non-Pro attempting simultaneous 2nd active pact presents Paywall (`Pact75FlowUITests.testMultiPactPaywallStickyCTAAndUnitSwitchFlow`)
- [x] `5.3` Paywall 56pt WaxSealView badge + sticky above-the-fold CTA & Restore Purchases (`Pact75FlowUITests.testMultiPactPaywallStickyCTAAndUnitSwitchFlow`)
- [x] `5.4` oz <-> mL unit switch and CSV exporter header/rows integrity (`Pact75EngineTests.testCSVExporterHeaderAndRows`, `Pact75FlowUITests.testMultiPactPaywallStickyCTAAndUnitSwitchFlow`)
- [x] `6.1` `Localizable.strings` lint, format-specifier parity, Info.plist, metadata limits & 3.1.2(c) EULA URL (`preflight_audit.py`)
- [x] `6.2` Privacy manifest declares `ProductInteraction` + `DeviceID` and QA suppresses PostHog telemetry (`Pact75EngineTests.testTelemetryPayloadPrivacyAndQASuppression`, `preflight_audit.py`)
- [x] `6.3` Zero trademark strings, zero HealthKit entitlements, wired AppIcon (`Pact75EngineTests.testTrademarkFirewallInTemplatesAndCopy`, `preflight_audit.py`)
- [x] `7.1` Avoid tasks default to kept without falsely completing unlogged future days (`Pact75EngineTests.testAvoidTaskDefaultKeptAndUpcomingSafety`)
- [x] `7.2` Weekly amendment cooldown prevents >1 amendment per 7 days while preserving past seals (`Pact75EngineTests.testPactWeeklyAmendmentGuard`)
- [x] `7.3` All 5 locales (including 25 library tasks & sample pact) and OFL Latin + CJK fonts (`ZCOOLXiaoWei`, `LXGWWenKaiLite`) bundled and registered (`Pact75EngineTests.testFiveLocalesAndBundledFontsPresent`)
- [x] `7.4` All 10 Core Haptics `.ahap` cues bundled in `Pact75.app` and parsed cleanly via `CHHapticPattern(contentsOf:)` (`Pact75EngineTests.testAllTenAHAPFilesBundledAndParseWithCoreHaptics`)

## Keepsake v1 verification matrix
- Setup → default path in three steps, guided skip, editable quantitative goals, immediate Day 1.
- Diary → empty seal through partial progress, last goal celebration, undo, paused state, selected serving and single reading input.
- Calendar → June 8 amendment, June 14 locked, June 15 available, first-week totals, planned finish and weekly cue.
- Access → trial eligibility and price, readable history, private export exclusions and local deletion notice.
- Visual review → 54 prototype states, small-screen layouts and five-language strings audit.

## Closing and sharing — native coverage
The following leaves map product acceptance criteria to deterministic model tests, real navigation flows and visual capture routes.
- Archive eligibility → before/at/after the last day, unsealed last day, pause-shifted finish, archived read-only and released active slot; deterministic XCTest plus closing → archive → history → new-pact XCUITest.
- Private album → empty, missing local file, deterministic chronological ordering and album → day navigation; isolated temporary photo storage only, never the user's photo directory.
- Milestone → zero, 13 earned, 14 consecutive, paused (including Day 1 or mid-pact across 15 calendar days) and gapped seals across 30/60/75/90 durations, all three layouts (Sweet Promise default + Postcard + Sea blue), clean share preview with zero defensive privacy caption on shareable layouts while preserving zero-seal hint/heart/export suppression, 1080 × 1350 pixel renders with Dynamic Type invariance on the fixed artwork canvas (and permanent `SweetPromise14` attachment); XCTest and 3-layout XCUITest.
- Partial walk → seeded Day 14 `goalDetails_0` starts complete at 15 minutes; open `walkManualButton`, decrement `walkManualStepper`, save with `walkManualSave`, reopen and assert `01:00` remaining; seal stays pending.
- Visual routes → seeded `album`, `closing`, `archived`, `sharecard`, `sharecard_blue` and `sharecard_sweet` (complete Day 14) in all five locales (`en`, `zh-Hans`, `ja`, `de`, `es`), with every generated image inspected for visual correctness and overflow.

### Native finishing traceability
| Leaf | Implemented automation |
|---|---|
| Album empty, missing/blank filename | `testPhotoAlbumEmptyAndMissingFiles` — injected existence lookup; no disk access |
| Album ordering and duplicate dates | `testPhotoAlbumNewestFirstAndLatestDuplicateWins` — newest-first and newest record wins |
| Photo storage isolation | `testPhotoStorageIsolatedRoundTripAndInvalidFiles` — unique temporary directories, image round trip, corrupt/missing files, path rejection and isolated deletion |
| Archive eligibility | `testArchiveEligibilityBeforeOnAndAfterFinalDay` — before start, before finish, unsealed final date, elapsed period, sealed final date and already archived |
| Pause extension / archived read-only | `testPauseExtendsArchiveBoundaryAndArchivedJournalIsReadOnly` — August 14 → 15, edit/amend gates including Pro/sample, unchanged history and released active slot |
| Sharing zero / privacy / earned count | `testShareZeroSealsCannotExportInEitherLayout`, `testShareUsesThirteenEarnedSealsAndExcludesPrivateContent` — all three layouts, Sweet Promise default, zero-seal heart/export suppression, private field isolation |
| Sweet Promise progress, durations, pauses, gaps & assets | `testShareSweetPromiseProgressDurationsGapsAndAssets` — 30/60/75/90 durations (`snapshot.cells.count`), contiguous calendar-day check from `startDateKey` through last earned seal, Day 14 consecutive two-weeks caption, mid-pact & Day 1 paused-day fallback (14 seals across 15 calendar days → `14 / 75` + neutral seals-earned caption without pause disclosure), Day 1/Day 2 gap honesty, zero-seal snapshot, `SweetPromisePaper` 1080×1350 asset check |
| All three exported layouts + `SweetPromise14` + Dynamic Type canvas parity | `testShareLayoutsRenderExact1080By1350Pixels` — Sweet Promise, Postcard & Sea blue 1080×1350 renders, distinct PNGs, permanent `SweetPromise14` `XCTAttachment`, byte-identical fixed-format canvas output across nonstandard Dynamic Type (`.xSmall`, `.accessibility5`) |
| Album navigation / stacked dismissal | `testPrivateAlbumOpensDatedDayAndDismissesStackedSheets` — real Journey album entry, Day 12 and dismissal |
| Closing → archive → read-only → new pact | `testClosingArchiveTransitionReadOnlyHistoryAndNewPact` — Day 75 archive, album/day notice, archived Today and signed Day 1 |
| Layout switching & Sweet Promise Day 14 / zero guard | `testShareCardSwitchesLayoutsWithoutChangingEarnedCount`, `testShareCardSweetPromiseCompleteDay14AndZeroSealGuard` — Sweet default, 3-layout switching, 13-earned vs complete Day 14, shareable caption removal, accessibility traits, zero-seal notice & disabled export |
| Pacts copy cleanup, disclosure/CSV, reminder & cooldown parity | `testPactsCopyCleanupDisclosureReminderAndCooldownDateParity` — cooldown row & Amend sheet date parity (`journal.nextEdit`), collapsed-by-default accessible `Data & export` disclosure revealing `journal.privacy` + `exportCSVLink`, legal links without `legal.onDeviceNotice`, reminder toggle revealing time picker only when enabled |
| Welcome footnote removal & editable Amend sheet cleanup | `testWelcomeFootnoteRemovedAndEditableAmendSheetCleanup` — welcome footnote removed, editable Pacts amend row title-only, editable `amend.subtitle`, hold-to-save CTA footer, existing `.check` row single-line, unmodified quantitative preset clean display without stale number, custom title preserved verbatim |
| Partial walking entry | `testPartialWalkManualEditReopensWithOneMinuteRemainingAndPendingSeal` — 15 → 14 using native Stepper decrement, save/reopen `01:00 left`, no earned seal |
| Visual captures | `scripts/sim_visual_qa.sh`: six finishing routes (`album`, `closing`, `archived`, `sharecard`, `sharecard_blue`, `sharecard_sweet`); `QA_LANG` controls each invocation, use separate `QA_OUT_DIR` per locale |

### Acceptance gates and verification limits
- Run the preflight/type-format audit before any build and resolve all failures.
- Build and run unit/UI suites with Swift 5.9 / Xcode 16.2, including the existing legacy flows. Model cases use fixed dates; UI cases use QA in-memory launches, no timer waits and no system photo picker.
- Run the visual harness for `en`, `zh-Hans`, `ja`, `de`, `es`; inspect every generated image, small-screen overflow and Reduce Motion archive behavior. Capture completion is not visual approval.
- The 54 prototype states are acceptance scenarios, not standalone native pages; validate their mapping to shared views and native interactions.
- StoreKit prices and introductory-offer eligibility require store-backed validation; offline fixtures do not establish a customer's eligibility. The free first week and StoreKit trial are separate access rules.
- Simulator automation does not replace physical-device haptics and performance testing.

## Standalone marketing website — coverage plan
Scope: `docs/index.html`, served by GitHub Pages at `/Pact75/`; browser coverage in `scripts/site-smoke.cjs`, separate from native iOS coverage.

- Browser layout and language → exercise Chromium (local Chrome channel) at 1440×1000 EN desktop, 390×844 zh touch/mobile, 320×740 reduced-motion/no-WebGL narrow mobile, and 820×1180 tablet; check EN↔zh switching, text-only localization, horizontal overflow, and browser errors. Use `WEBKIT=1` to include installed Playwright WebKit at 390×844 with mobile/touch emulation.
- Interactive ritual → click/tap each of the three commitments; verify Day 1 seal/export guards at 0–2 checks, readiness at three, and sample PNG availability only after sealing. Undo and reset must restore guards. Use real interactions without forced/hidden clicks or injected completion state.
- Duration and sharing → choose 30/60/75/90 days, switch all four prints, download sealed sample PNGs and read IHDR bytes for 1080 × 1350 dimensions; open generated invitation/preset URLs in a fresh browser page at `#ritual`, verify intended days/print with zero checks, reject invalid choices to defaults, and allow only public days/cover fields (no private fields).
- Discovery and exits → click hero phone, all journal tabs and next/previous, unfold/refold sample letter and open/close FAQ panels; assert beta href without clicking it, relative privacy/terms hrefs and support mailto in both languages. Allow only read-only static requests within the supplied website origin/path.
- Rendering and motion → require hero WebGL context creation/render visibility in the enabled desktop case; intercept WebGL getContext to return null in the narrow reduced-motion case and verify visible seal-image fallback plus usable ritual, gallery and PNG export. Report JavaScript/console/network failures; check enabled WebGL and fallback separately.
- Execution and visual review → run `node scripts/site-smoke.cjs [url]` (default `http://127.0.0.1:4875/Pact75/`; Playwright supplied through `NODE_PATH`, installed browsers through `PLAYWRIGHT_BROWSERS_PATH`; optional `WEBKIT=1`). Inspect every screenshot and downloaded card in `build/site-smoke/<browser-width>*.png`, outside `docs`, for layout, legibility, artwork, and clipping. Record Chromium/WebKit results and visual review separately.

## YouTube campaign automation

Run `python3 -B -m unittest discover -s marketing/tests` from the app root. The suite uses test credentials and disposable Git repositories.

- [x] Verify channel, campaign, Drive ancestry and media hash before sending a video. Reject previously published masters and ambiguous retries.
- [x] Persist reservations before upload and resume verification by video ID. Round-trip state on an isolated branch and reject symlinks.
- [x] Record public metrics at actual publication age, handle missing counts and skipped windows, and preserve existing observations on reruns.

## Website attribution and daily conversion report

- [x] Run `node scripts/attribution-test.cjs` for the four TestFlight links, tagged and referred sources, campaign allowlist, same-page deduplication, privacy signals, previews and failed requests.
- [x] Run `python3 -B -m unittest discover -s marketing/tests` with age installed for Shanghai day boundaries, same-load event ordering, independent app counts, missing data, channel verification, temporary encryption keys, tamper rejection and private output.
- [x] Keep daily.yml on main in growth. Verify only ciphertext is uploaded. No visitor or conversion data goes to the public growth-data branch.
- [x] Shared PostHog project → require the Pact75 client label on both the web and app event queries. Ignore unlabeled events and matching names or IDs from other products.
