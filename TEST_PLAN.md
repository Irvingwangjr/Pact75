# Pact75 — Living Test Plan & 100% Coverage Tree (`TEST_PLAN.md`)

> **Studio 100% Coverage Gate (Enforced by `preflight_audit.py` + `ios-ci-qa.yml`)**:
> 1. **Before implementing any new feature, screen, or bugfix**, add its leaf nodes to this tree first.
> 2. **Before committing or shipping to TestFlight**, every leaf node MUST be backed by automated tests (`Pact75Tests`, `Pact75UITests`, or `preflight_audit.py`) and marked `✅` (zero open gaps or unchecked items).

## Feature × State Coverage Tree (18 / 18 = 100% Automated ✅)

```text
Pact75 Test Coverage Tree (100% Automated)
├── 1. 首次启动 & 30秒签约流 (3-Step Onboarding & Wax Seal)
│   ├── 1.1 3步引导（周期 30/60/75/90 -> 自定义习惯 -> 盖火漆印签约）进入 Day 1 .. ✅ XCUITest + 📸
│   └── 1.2 自定义契约模板（零 75 Hard / 75 Soft 商标词泄漏校验） ................ ✅ XCTest (Unit)
│
├── 2. 确定性日历与防丢天数引擎 (PactCalendarEngine)
│   ├── 2.1 YYYY-MM-DD 本地日历跨夏令时/跨时区不漂移、不跳回 Day 1 .............. ✅ XCTest (Unit)
│   ├── 2.2 休假日暂停保护（Pause Shield 冻结天数并顺延结束日，不断连胜） ....... ✅ XCTest (Unit)
│   ├── 2.3 昨天补打卡（Yesterday Grace Backfill）实时重算连胜与印章墙 ......... ✅ XCTest + XCUITest
│   └── 2.4 北极星指标（≥7 天完整盖章统计）与 Widget 快照序列化完整性 ........... ✅ XCTest (Unit)
│
├── 3. 今日契约页 (Today Tab)
│   ├── 3.1 普通勾选 + 饮水 oz/mL 计量条（+8oz/+250mL）+ 阅读页数步进（+5页） .. ✅ XCTest + XCUITest + 📸
│   ├── 3.2 当日全完成触发火漆印章完成态 + 每日笔记保存 ........................ ✅ XCUITest + 📸
│   ├── 3.3 昨天切换条补打卡与休假暂停开关即时生效 ............................. ✅ XCUITest
│   └── 3.4 免费前 7 天全功能开放，第 8 天优雅引导 Pro（1–7 天历史永久可读） ... ✅ XCTest (Unit)
│
├── 4. 75天印章日历墙与分享 (Journey Tab)
│   ├── 4.1 75格实体手账印章墙渲染 + 点击历史日期回看/补打弹窗 ................ ✅ XCUITest + 📸
│   └── 4.2 4:5 纯印章里程碑海报打开/关闭（零身材对比模板合规校验） ............ ✅ XCUITest + 📸
│
├── 5. 多契约库、设置、付费墙与导出 (Pacts Tab & StoreKit 2)
│   ├── 5.1 1键加载「Day 14 示例契约」供审核 2.1 与录屏演示（并支持清除还原） .. ✅ XCUITest + 📸
│   ├── 5.2 非 Pro 尝试并行开启第 2 个契约 -> 弹出 Paywall ..................... ✅ XCUITest
│   ├── 5.3 Paywall 吸底首屏免滚动 CTA + 恢复购买无闪退 + 关闭返回 ............. ✅ XCUITest + 📸
│   └── 5.4 饮水单位 oz <-> mL 切换 + CSV 完整导出（含日期/状态/进度/笔记） .... ✅ XCTest + XCUITest
│
└── 6. 合规与发版红线 (Compliance & Preflight Gate)
    ├── 6.1 Localizable.strings 语法 / 占位符 / 商店元数据字数红线 ............. ✅ preflight_audit CI
    └── 6.2 商标防火墙（零 75 Hard / 75 Soft）+ 零 HealthKit + AppIcon 接线 .... ✅ XCTest + preflight CI
```

## Traceability Checklist (18 / 18 Automated)

- [x] `1.1` 3-step onboarding (Duration -> Custom Commitments -> Sign Wax Seal) reaches Day 1 Today screen (`Pact75FlowUITests.testOnboardingSignPactReachesDayOne`)
- [x] `1.2` Preset templates & metadata contain zero trademarked terms (`Pact75EngineTests.testTrademarkFirewallInTemplatesAndCopy`)
- [x] `2.1` DST & timezone-safe YYYY-MM-DD day numbering never resets to Day 1 (`Pact75EngineTests.testDeterministicDayNumberingAcrossDSTAndCalendarDays`)
- [x] `2.2` Pause Day shield freezes day counter and extends target end date cleanly (`Pact75EngineTests.testPauseDayFreezesDayNumberAndPreservesStreak`)
- [x] `2.3` Yesterday backfill updates streak, completion count, and stamp grid live (`Pact75EngineTests.testYesterdayBackfillUpdatesStreakAndGrid`, `Pact75FlowUITests.testTodayHydrationReadingBackfillAndPauseFlow`)
- [x] `2.4` North Star 7-day completion metric & WidgetSnapshot JSON round-trip (`Pact75EngineTests.testNorthStarMetricAndWidgetSnapshotSerialization`)
- [x] `3.1` Check-off, oz/mL hydration counter (+8oz/+250mL), and reading page stepper (+5) (`Pact75EngineTests.testHydrationAndReadingProgressCompletion`, `Pact75FlowUITests.testTodayHydrationReadingBackfillAndPauseFlow`)
- [x] `3.2` Completing all daily commitments stamps Wax Seal and persists daily note (`Pact75FlowUITests.testTodayHydrationReadingBackfillAndPauseFlow`)
- [x] `3.3` Today/Yesterday segmented switcher and Pause Day toggle work live (`Pact75FlowUITests.testTodayHydrationReadingBackfillAndPauseFlow`)
- [x] `3.4` Free 7-day cap preserves Days 1–7 read access permanently and gates Day 8+ cleanly (`Pact75EngineTests.testFreeDaySevenGatePreservesHistoryAndGatesDayEight`)
- [x] `4.1` 75-day stamp grid renders and opens day detail sheet on tap (`Pact75FlowUITests.testSampleDay14JourneyStampWallAndShareCardFlow`)
- [x] `4.2` 4:5 Editorial Wax-Seal Milestone Share Card opens/closes cleanly without body-comparison copy (`Pact75FlowUITests.testSampleDay14JourneyStampWallAndShareCardFlow`)
- [x] `5.1` Pacts tab "Load Sample Day 14 Pact" populates realistic 14-day journal (`Pact75FlowUITests.testSampleDay14JourneyStampWallAndShareCardFlow`)
- [x] `5.2` Non-Pro attempting simultaneous 2nd active pact presents Paywall (`Pact75FlowUITests.testMultiPactPaywallStickyCTAAndUnitSwitchFlow`)
- [x] `5.3` Paywall sticky above-the-fold CTA & Restore Purchases hittable without scroll (`Pact75FlowUITests.testMultiPactPaywallStickyCTAAndUnitSwitchFlow`)
- [x] `5.4` oz <-> mL unit switch and CSV exporter header/rows integrity (`Pact75EngineTests.testCSVExporterHeaderAndRows`, `Pact75FlowUITests.testMultiPactPaywallStickyCTAAndUnitSwitchFlow`)
- [x] `6.1` `Localizable.strings` lint, format-specifier parity, Info.plist & metadata char limits (`preflight_audit.py`)
- [x] `6.2` Zero trademark strings, zero HealthKit entitlements, wired AppIcon (`Pact75EngineTests.testTrademarkFirewallInTemplatesAndCopy`, `preflight_audit.py`)
