# Pact75 — Product Context (`PRODUCT.md`)

- **App Name**: `Pact75: 75 Day Challenge`
- **Bundle ID**: `com.irvingwangjr.pact75`
- **Platform**: iOS (iPhone-only, iOS 17.0+, SwiftUI + SwiftData + StoreKit 2)
- **Launch Scope**: EN-first (`en-US`), zero HealthKit in v1.0, hard submission cutoff **2026-12-15**

## Target Audience
Self-motivated adults (18–40, US/UK/CA/AU) starting a structured **30, 60, 75, or 90-day personal reset** (especially the Jan 1 & Jan 4 New Year wave), tired of:
- Pay-to-enter weekly subscription traps (`Her 75`: `$7.99/wk`, no free trial, daily crashes)
- Legacy lifetime rug-pulls & broken cloud logins (`75 Hard` official)
- Unforgiving streak bugs that wipe Day 14 back to Day 1 or forbid pausing when sick (`75 Days Challenge`)

## North Star Metric
> **Weekly 7-Day Pact Completers**: Active users who complete 100% of their daily commitments (stamping the day) for **≥ 7 days** within their active pact.

## 30-Second Aha Moment
1. Zero sign-up, zero 20-screen quiz, zero forced paywall.
2. Pick duration (`30 / 60 / 75 / 90` days) → tailor 3–7 daily commitments (check-offs, oz/mL hydration counter, reading page stepper, daily note/photo) → tap **"Sign My Pact"** (tactile wax-seal haptic stamp) → land directly on **Day 1** with interactive hydration & reading controls ready in < 30 seconds.

## Non-Negotiable Compliance & Redlines
1. **Trademark Firewall (Guideline 5.2.1)**: NEVER use `"75 Hard"`, `"75 Soft"`, or `"Andy Frisella"` anywhere in code, store metadata, screenshots, or marketing copy. Never hardcode the copyrighted 5-rule preset as a locked mode.
2. **Apple 4.3(a) Visual Isolation**: Light-first **Editorial Paper & Wax Seal** 3-tab journal (`Today`, `Journey`, `Pacts`). Completely distinct from dark OLED telemetry dashboards (`SubPulse` / `LapPulse`).
3. **100% On-Device Privacy**: `Data Not Collected`. Zero accounts, zero cloud login walls, local SwiftData + local private photo sandbox.
4. **Honest Monetization**: Days 1–7 free (all features, history permanently readable). Pro `$2.99/mo`, `$19.99/yr` (7-day trial), `$29.99` true Lifetime one-time unlock (never rug-pulled).
