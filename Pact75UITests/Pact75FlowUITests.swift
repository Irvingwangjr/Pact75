import XCTest

final class Pact75FlowUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - 1.1 Full 16-Screen Onboarding Personalized Flow (Must complete <= 90s)

    func testOnboardingFullPersonalizedPathUnderNinetySeconds() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-qaResetState"]
        app.launch()

        // Screen 1: Name (measure interactive flow duration after cold app launch)
        let nameField = app.textFields["onboardingNameField"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 8))
        let start = Date()
        nameField.tap()
        nameField.typeText("Mia")
        app.buttons["onboardingNextButton"].tap()

        // Screens 2..7: 6 Binary Choice Cards ⭐
        for q in 0..<6 {
            let side = (q % 2 == 0) ? "left" : "right"
            let card = app.buttons["binaryChoice_\(q)_\(side)"]
            XCTAssertTrue(card.waitForExistence(timeout: 4))
            card.tap()
        }

        // Screen 8: Past Quit Reason
        let quitBtn = app.buttons["quitReason_missedOneDay"]
        XCTAssertTrue(quitBtn.waitForExistence(timeout: 5))
        quitBtn.tap()
        app.buttons["onboardingNextButton"].tap()

        // Screen 9: Start Date + Intensity
        let intensityBtn = app.buttons["intensity_medium"]
        XCTAssertTrue(intensityBtn.waitForExistence(timeout: 5))
        intensityBtn.tap()
        app.buttons["onboardingNextButton"].tap()

        // Screen 10 (P1): Pact Persona Card
        let personaNext = app.buttons["onboardingNextButton"]
        XCTAssertTrue(personaNext.waitForExistence(timeout: 5))
        personaNext.tap()

        // Screen 11: Daily Commitments Editor + Task Library
        let libraryBtn = app.buttons["openTaskLibraryButton"]
        XCTAssertTrue(libraryBtn.waitForExistence(timeout: 5))
        libraryBtn.tap()
        let libraryDone = app.buttons["taskLibraryDoneButton"]
        XCTAssertTrue(libraryDone.waitForExistence(timeout: 5))
        libraryDone.tap()
        app.buttons["onboardingNextButton"].tap()

        // Screen 12 (P1): Choose Wax Seal Color & Emblem
        let sageBtn = app.buttons["sealColor_sage"]
        XCTAssertTrue(sageBtn.waitForExistence(timeout: 5))
        sageBtn.tap()
        app.buttons["onboardingNextButton"].tap()

        // Screen 13: Sign + Long-Press Wax Seal ⭐ (1.15s hold)
        let sealBtn = app.buttons["onboardingSignPactButton"]
        XCTAssertTrue(sealBtn.waitForExistence(timeout: 5))
        sealBtn.press(forDuration: 1.25)

        // Screen 14: Reminder Explainer -> Not now (avoids OS alert in CI)
        let notNowBtn = app.buttons["onboardingReminderNotNowButton"]
        XCTAssertTrue(notNowBtn.waitForExistence(timeout: 6))
        notNowBtn.tap()

        // Screen 15 (P1): Letter to Day 75 -> Skip
        let skipBtn = app.buttons["onboardingSkipButton"]
        XCTAssertTrue(skipBtn.waitForExistence(timeout: 5))
        skipBtn.tap()

        // Screen 16: Attribution -> TikTok -> Start Day 1
        let tiktok = app.buttons["attribution_TikTok"]
        XCTAssertTrue(tiktok.waitForExistence(timeout: 5))
        tiktok.tap()
        app.buttons["onboardingStartDayOneButton"].tap()

        // Reaches Day 1 Today screen cleanly within 90s budget
        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertTrue(heroDay.label.contains("Day 1 of 75"))
        XCTAssertLessThan(Date().timeIntervalSince(start), 90.0)
    }

    // MARK: - 1.2 Full-Skip Onboarding Path (Must complete <= 30s)

    func testOnboardingFullSkipPathUnderThirtySeconds() {
        let app = XCUIApplication()
        app.launchArguments = ["-qaResetState"]
        app.launch()

        // Measure interactive skip path duration after Screen 1 renders (excludes CI cold-launch overhead)
        let nextBtn = app.buttons["onboardingNextButton"]
        XCTAssertTrue(nextBtn.waitForExistence(timeout: 8))
        let start = Date()
        nextBtn.tap()

        let skipBtn = app.buttons["onboardingSkipButton"]
        for _ in 0..<15 {
            if app.staticTexts["todayHeroDayTitle"].exists { break }
            if skipBtn.exists && skipBtn.isHittable {
                skipBtn.tap()
            } else if skipBtn.waitForExistence(timeout: 2) && skipBtn.isHittable {
                skipBtn.tap()
            } else if app.buttons["onboardingStartDayOneButton"].exists {
                app.buttons["onboardingStartDayOneButton"].tap()
                break
            }
        }

        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertLessThan(Date().timeIntervalSince(start), 30.0)
    }

    // MARK: - 2.3, 3.1, 3.2, 3.3, 3.5 Today Hydration, 160pt Wax Seal Overlay, Backfill & Pause

    func testTodayHydrationWaxSealCelebrationBackfillAndPauseFlow() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-qaSeedSample", "-qaScreen", "today"]
        app.launch()

        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertTrue(heroDay.label.contains("Day 14 of 75"))

        // Zero "Sample" badge visible in main Today view (Issue #2.4)
        XCTAssertFalse(app.staticTexts["Sample"].exists)

        // Complete hydration (+8 oz twice -> 64 oz) & final check-off -> triggers 160pt Wax Seal Overlay!
        let waterAdd = app.buttons["waterAddButton"]
        XCTAssertTrue(waterAdd.waitForExistence(timeout: 5))
        waterAdd.tap()
        waterAdd.tap()

        let finalCheck = app.buttons["checkToggle_4"]
        XCTAssertTrue(finalCheck.waitForExistence(timeout: 5))
        finalCheck.tap()

        let dismissCelebration = app.buttons["celebrationDismissButton"]
        XCTAssertTrue(dismissCelebration.waitForExistence(timeout: 5))
        let hittablePredicate = NSPredicate(format: "isHittable == true")
        expectation(for: hittablePredicate, evaluatedWith: dismissCelebration, handler: nil)
        waitForExpectations(timeout: 4)
        dismissCelebration.tap()

        // Dismiss navigates straight to Journey seal wall; return to Today via floating dock
        let todayTab = app.buttons["floatingTab_today"]
        XCTAssertTrue(todayTab.waitForExistence(timeout: 4))
        todayTab.tap()

        // Switch to Yesterday pill and back to Today cleanly
        let yesterdayPill = app.buttons["yesterdayDatePill"]
        XCTAssertTrue(yesterdayPill.waitForExistence(timeout: 4))
        yesterdayPill.tap()

        let todayPill = app.buttons["todayDatePill"]
        XCTAssertTrue(todayPill.exists)
        todayPill.tap()

        // Activate Pause Day Shield and resume cleanly
        let pauseButton = app.buttons["pauseDayButton"]
        XCTAssertTrue(pauseButton.exists)
        pauseButton.tap()
        XCTAssertTrue(app.staticTexts["Pause Day Shield Active"].waitForExistence(timeout: 4))
        pauseButton.tap()
    }

    // MARK: - 4.1, 4.3, 5.1 Developer Disclosure Sample Toggle, Wax Seal Wall & 4:5 Hero Share Card

    func testSampleDay14JourneyStampWallAndShareCardFlow() {
        let app = XCUIApplication()
        app.launchArguments = ["-qaResetState"]
        app.launch()

        // Fast-skip onboarding to reach TabView
        XCTAssertTrue(app.buttons["onboardingNextButton"].waitForExistence(timeout: 6))
        app.buttons["onboardingNextButton"].tap()
        let skipBtn = app.buttons["onboardingSkipButton"]
        for _ in 0..<15 {
            if app.staticTexts["todayHeroDayTitle"].exists { break }
            if skipBtn.waitForExistence(timeout: 2) && skipBtn.isHittable { skipBtn.tap() }
        }
        XCTAssertTrue(app.staticTexts["todayHeroDayTitle"].waitForExistence(timeout: 6))

        // Switch to Pacts tab via floating capsule dock, switch theme A <-> B, expand Developer / App Review section, toggle Sample Day 14
        app.buttons["floatingTab_pacts"].tap()
        let softGirlBtn = app.buttons["themeOption_softGirl"]
        if !softGirlBtn.isHittable { app.swipeUp() }
        XCTAssertTrue(softGirlBtn.waitForExistence(timeout: 5))
        softGirlBtn.tap()
        app.buttons["themeOption_editorial"].tap()

        let devBtn = app.buttons["developerToolsDisclosureButton"]
        if !devBtn.isHittable { app.swipeUp() }
        XCTAssertTrue(devBtn.waitForExistence(timeout: 5))
        devBtn.tap()

        let sampleToggle = app.switches["samplePactToggle"]
        if !sampleToggle.isHittable { app.swipeUp() }
        XCTAssertTrue(sampleToggle.waitForExistence(timeout: 5))
        sampleToggle.switches.firstMatch.tap()

        // Switch to Journey tab via floating capsule dock and inspect Day 14 cell
        app.buttons["floatingTab_journey"].tap()
        let cell14 = app.buttons["journeyCell_14"]
        XCTAssertTrue(cell14.waitForExistence(timeout: 5))
        cell14.tap()

        let closeDetail = app.buttons["dayDetailCloseButton"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5))
        closeDetail.tap()

        // Open 4:5 Hero Wax Seal Share Card & verify clean dismissal
        let shareBtn = app.buttons["journeyShareCardButton"]
        XCTAssertTrue(shareBtn.waitForExistence(timeout: 5))
        shareBtn.tap()

        let shareClose = app.buttons["shareCardCloseButton"]
        XCTAssertTrue(shareClose.waitForExistence(timeout: 5))
        shareClose.tap()
    }

    // MARK: - 5.2, 5.3, 5.4 Multi-Pact Paywall Gate, Sticky CTA Above-the-Fold & Unit Switch

    func testMultiPactPaywallStickyCTAAndUnitSwitchFlow() {
        let app = XCUIApplication()
        app.launchArguments = ["-qaResetState"]
        app.launch()

        // Fast-skip onboarding to create first active pact
        XCTAssertTrue(app.buttons["onboardingNextButton"].waitForExistence(timeout: 6))
        app.buttons["onboardingNextButton"].tap()
        let skipBtn = app.buttons["onboardingSkipButton"]
        for _ in 0..<15 {
            if app.staticTexts["todayHeroDayTitle"].exists { break }
            if skipBtn.waitForExistence(timeout: 2) && skipBtn.isHittable { skipBtn.tap() }
        }
        XCTAssertTrue(app.staticTexts["todayHeroDayTitle"].waitForExistence(timeout: 6))

        // Switch to Pacts tab via floating capsule dock
        app.buttons["floatingTab_pacts"].tap()

        // Switch Hydration Unit oz -> mL
        let mlButton = app.segmentedControls["waterUnitPicker"].buttons["mL"]
        if !mlButton.isHittable { app.swipeUp() }
        XCTAssertTrue(mlButton.waitForExistence(timeout: 5))
        mlButton.tap()

        // Scroll back up to New Pact button and attempt 2nd active pact on Free -> must present Paywall!
        let newPactBtn = app.buttons["newPactButton"]
        if !newPactBtn.isHittable { app.swipeDown() }
        XCTAssertTrue(newPactBtn.waitForExistence(timeout: 5))
        newPactBtn.tap()

        let paywallTitle = app.staticTexts["paywallTitle"]
        XCTAssertTrue(paywallTitle.waitForExistence(timeout: 5))

        // Verify sticky bottom CTA & Restore Purchases are hittable WITHOUT scrolling
        let purchaseBtn = app.buttons["paywallPurchaseButton"]
        let restoreBtn = app.buttons["paywallRestoreButton"]
        XCTAssertTrue(purchaseBtn.exists && purchaseBtn.isHittable)
        XCTAssertTrue(restoreBtn.exists && restoreBtn.isHittable)

        let lifetimePlan = app.buttons["paywallPlan_lifetime"]
        if lifetimePlan.exists { lifetimePlan.tap() }

        let closeBtn = app.buttons["paywallCancelButton"]
        XCTAssertTrue(closeBtn.exists && closeBtn.isHittable)
        closeBtn.tap()
    }
}
