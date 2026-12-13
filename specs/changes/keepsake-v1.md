# Keepsake v1
People should be able to sign a pact without a questionnaire and earn a single impression each day. Preserve the existing local data, three tabs, subscriptions and translations. Exclude alternate dashboards, new runtime network services and data migration.

1. Make duration → editable promises → signature the default. Offer a skippable guided route that recommends content only. Open Day 1 directly.
2. Use the same rose and sage paper throughout. Separate progress from a completed, unpaused day. Distinguish immediate entries from drafts. Show a saved weekly cue during its intended week.
3. Preserve the June 1 reading target of 10. Change walking from 20 to 15 minutes on June 8, effective June 9. June 14 is locked through midnight. Show June 15 as the next edit date. Week one has 7 seals. A single pause extends August 14 to August 15.
4. Show the trial only for eligible customers with a matching StoreKit offer. History stays readable. Exclude photos and letters from export.
5. Validate the prototype, iOS flows, calendar boundaries, accessibility and all five locales (`en`, `zh-Hans`, `ja`, `de`, `es`). The 54 prototype states are acceptance scenarios, not 54 standalone native pages; keep their inventory separate from the native release checklist.

## Finishing a journal
A finished pact needs a home and a private way to revisit memories. Add a dated photo mosaic, a closing page, explicit local archive with reduced-motion support and two illustrated share layouts. Exclude personal text and photos from the public image. Keep archived records readable, block all later edits and release their active slot. Check the unsealed last day, paused dates, no photos, a missing local file, no earned seals, and export dimensions.

### Native coverage and acceptance
**Why:** Prototype inventory alone cannot establish photo privacy, archive boundaries or export correctness.

**Changes:** Cover empty/missing/ordered albums and duplicate dates, temporary-directory-only photo I/O, archive eligibility and pause extension, archived edit/amend blocking, zero-seal export refusal, 13 earned seals on Day 14, private payload exclusion and both 1080 × 1350 image layouts with deterministic model tests. Cover real UI flows for Journey → album → day, closing → archive → read-only history → new signed pact, share layout switching and partial walking manual edits. Preserve legacy flows and reset seeded UI preferences so prior unit/cover choices cannot leak into fixtures.

**Edge cases:** An unsealed final date is not elapsed; a pause shifts the finish. Archived Pro/sample records remain read-only. Missing media does not remove its dated album entry. Sharing uses earned seals, never the current day number. The walking regression decrements completed 15 minutes to 14 with the native Stepper, saves, reopens to `01:00 left` and verifies the pending seal without waiting for a timer. StoreKit determines actual prices and introductory-offer eligibility; offline fixtures cannot establish either. Simulator coverage does not replace physical-device haptics and performance checks.

**Tasks:** Maintain test-plan leaves and exact test mappings in `TEST_PLAN.md`. Use isolated seeded fixtures for native `album`, `closing`, `archived`, `sharecard` and `sharecard_blue` capture routes. Limit unit image rendering to two positive renders for CI cost. Apply preflight/type-format audits, unit/UI regression coverage, five-locale screenshot inspection, small-screen overflow checks and Reduce Motion review as acceptance gates. See `ux/adaptive/HANDOFF.md` for native-versus-prototype mapping.

**Non-goals:** Data migration, production photo access by QA, and App Store review submission.

## Release automation
**Why:** Adopt AgentDeck's `skip_upload` option and automatic TestFlight upload on qualifying `main` changes, while retaining explicit archive-only and manual release choices.

**Changes and acceptance:**
- A push to `main` triggers the release workflow only when path filters match `Pact75/**`, `Pact75.xcodeproj/**`, `project.yml` or `.github/workflows/ios-release.yml`; documentation-only changes do not trigger this branch upload path.
- Qualifying `main` pushes use the default beta route to upload to TestFlight, subject to the required preflight, test and visual QA gates.
- Retain `v*` tag triggers and `workflow_dispatch` with `beta` / `release` targets. Tag triggers are independent of branch path filters.
- Manual `skip_upload: true` performs an archive-only run, skipping signing and TestFlight / App Store Connect upload; the default remains `false`.
- Uploading a build to TestFlight or App Store Connect does not submit it for App Store review. Automatic review submission is out of scope.

**Tasks:** Keep the trigger paths, manual options and archive/upload separation explicit in `.github/workflows/ios-release.yml`; record individual execution results in CI/PR records rather than this acceptance specification.
