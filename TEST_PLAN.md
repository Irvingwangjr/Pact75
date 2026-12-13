# Pact75 — Living Test Plan & 100% Coverage Tree (`TEST_PLAN.md`)

> **Studio 100% Coverage Gate (Enforced by `preflight_audit.py` + `ios-ci-qa.yml`)**:
> 1. **Before implementing any new feature, screen, or bugfix**, add its leaf nodes to this tree first.
> 2. **Before committing or shipping to TestFlight**, every leaf node MUST be backed by automated tests (`Pact75Tests`, `Pact75UITests`, or `preflight_audit.py`) and marked `✅` (zero open gaps or unchecked items).

## Feature × State Coverage Tree (29 / 29 = 100% Automated ✅)

```text
Pact75 Test Coverage Tree (100% Automated)
├── 1. 快速签约为主，问卷为可选入口
│   ├── 1.1 选择周期 → 编辑 3–7 个承诺 → 签约 → Day 1  … XCUITest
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

## Traceability Checklist (29 / 29 Automated)

- [x] `1.1` Quick setup (`testOnboardingQuickDefaultPathUnderThirtySeconds`)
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
