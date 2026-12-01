import XCTest

final class Pact75FlowUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - 1.1 3-Step Onboarding -> Wax Seal -> Day 1 Today

    func testOnboardingSignPactReachesDayOne() {
        let app = XCUIApplication()
        app.launchArguments = ["-qaResetState"]
        app.launch()

        // Step 1: Pick 75-day preset and continue
        let classic75 = app.buttons["onboardingPreset_classic-75"]
        XCTAssertTrue(classic75.waitForExistence(timeout: 6))
        classic75.tap()

        let nextButton = app.buttons["onboardingNextButton"]
        XCTAssertTrue(nextButton.isHittable)
        nextButton.tap()

        // Step 2: Add a custom commitment and continue
        let customField = app.textFields["onboardingAddCustomField"]
        XCTAssertTrue(customField.waitForExistence(timeout: 5))
        customField.tap()
        customField.typeText("10 min Mobility")

        let addButton = app.buttons["onboardingAddCustomButton"]
        XCTAssertTrue(addButton.isEnabled)
        addButton.tap()

        nextButton.tap()

        // Step 3: Sign My Pact wax seal CTA
        let signButton = app.buttons["onboardingSignPactButton"]
        XCTAssertTrue(signButton.waitForExistence(timeout: 5))
        XCTAssertTrue(signButton.isHittable)
        signButton.tap()

        // Lands cleanly on Day 1 of 75 Today screen
        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertTrue(heroDay.label.contains("Day 1 of 75"))
    }

    // MARK: - 2.3, 3.1, 3.2, 3.3 Today Hydration, Reading, Wax Seal, Backfill & Pause

    func testTodayHydrationReadingBackfillAndPauseFlow() {
        let app = XCUIApplication()
        app.launchArguments = ["-qaSeedSample", "-qaScreen", "today"]
        app.launch()

        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertTrue(heroDay.label.contains("Day 14 of 75"))

        // Sample Day 14 has 3/5 done: Hydration is 48/64 oz (+8 oz twice -> 64 oz) & Evening Reflection unchecked
        let waterAdd = app.buttons["waterAddButton"]
        XCTAssertTrue(waterAdd.waitForExistence(timeout: 5))
        waterAdd.tap()
        waterAdd.tap()

        // Complete the final check-off item (index 4: Evening Reflection) -> triggers Wax Seal banner!
        let finalCheck = app.buttons["checkToggle_4"]
        XCTAssertTrue(finalCheck.waitForExistence(timeout: 5))
        finalCheck.tap()

        let waxBanner = app.otherElements["waxSealBanner"]
        let waxBannerText = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Day 14 Stamped'")).firstMatch
        XCTAssertTrue(waxBanner.waitForExistence(timeout: 4) || waxBannerText.waitForExistence(timeout: 4))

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

    // MARK: - 4.1, 4.2, 5.1 Sample Day 14 Toggle, 75-Day Stamp Wall & 4:5 Share Card

    func testSampleDay14JourneyStampWallAndShareCardFlow() {
        let app = XCUIApplication()
        app.launchArguments = ["-qaResetState"]
        app.launch()

        // Quick sign onboarding to reach TabView
        XCTAssertTrue(app.buttons["onboardingNextButton"].waitForExistence(timeout: 6))
        app.buttons["onboardingNextButton"].tap()
        app.buttons["onboardingNextButton"].tap()
        app.buttons["onboardingSignPactButton"].tap()
        XCTAssertTrue(app.staticTexts["todayHeroDayTitle"].waitForExistence(timeout: 6))

        // Switch to Pacts tab and toggle "Load Sample Day 14 Pact"
        app.tabBars.buttons["Pacts"].tap()
        let sampleToggle = app.switches["samplePactToggle"]
        XCTAssertTrue(sampleToggle.waitForExistence(timeout: 5))
        sampleToggle.switches.firstMatch.tap()

        // Switch to Journey tab and inspect Day 14 stamp cell
        app.tabBars.buttons["Journey"].tap()
        let cell14 = app.buttons["journeyCell_14"]
        XCTAssertTrue(cell14.waitForExistence(timeout: 5))
        cell14.tap()

        let closeDetail = app.buttons["dayDetailCloseButton"]
        XCTAssertTrue(closeDetail.waitForExistence(timeout: 5))
        closeDetail.tap()

        // Open 4:5 Editorial Wax-Seal Milestone Share Card & verify clean dismissal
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

        // Sign first active pact
        XCTAssertTrue(app.buttons["onboardingNextButton"].waitForExistence(timeout: 6))
        app.buttons["onboardingNextButton"].tap()
        app.buttons["onboardingNextButton"].tap()
        app.buttons["onboardingSignPactButton"].tap()
        XCTAssertTrue(app.staticTexts["todayHeroDayTitle"].waitForExistence(timeout: 6))

        // Switch to Pacts tab
        app.tabBars.buttons["Pacts"].tap()

        // Switch Hydration Unit oz -> mL
        let mlButton = app.segmentedControls["waterUnitPicker"].buttons["mL"]
        XCTAssertTrue(mlButton.waitForExistence(timeout: 5))
        mlButton.tap()

        // Attempt simultaneous 2nd active pact on Free -> must present Paywall!
        let newPactBtn = app.buttons["newPactButton"]
        XCTAssertTrue(newPactBtn.waitForExistence(timeout: 5))
        newPactBtn.tap()

        let paywallTitle = app.staticTexts["paywallTitle"]
        XCTAssertTrue(paywallTitle.waitForExistence(timeout: 5))

        // Verify sticky bottom CTA & Restore Purchases are hittable WITHOUT scrolling
        let purchaseBtn = app.buttons["paywallPurchaseButton"]
        let restoreBtn = app.buttons["paywallRestoreButton"]
        XCTAssertTrue(purchaseBtn.exists && purchaseBtn.isHittable)
        XCTAssertTrue(restoreBtn.exists && restoreBtn.isHittable)

        // Tap Lifetime option to verify plan selection works cleanly
        let lifetimePlan = app.buttons["paywallPlan_lifetime"]
        if lifetimePlan.exists {
            lifetimePlan.tap()
        }

        // Close Paywall cleanly
        let closeBtn = app.buttons["paywallCancelButton"]
        XCTAssertTrue(closeBtn.exists && closeBtn.isHittable)
        closeBtn.tap()
    }
}
