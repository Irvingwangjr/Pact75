import XCTest

final class Pact75FlowUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Keepsake finishing: seeded local fixtures, real navigation, no system photo picker

    private func launchSample(screen: String, language: String = "en") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", language == "zh-Hans" ? "zh_CN" : "en_US",
                               "-qaResetState", "-qaSeedSample", "-qaScreen", screen]
        app.launch()
        return app
    }

    private func attachScreen(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication,
                        file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<4 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists && element.isHittable, "Expected a reachable control: \(element)",
                      file: file, line: line)
    }

    private func revealUp(_ element: XCUIElement, in app: XCUIApplication,
                          file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<4 {
            if element.exists && element.isHittable { return }
            app.swipeDown()
        }
        XCTAssertTrue(element.exists && element.isHittable, "Expected a reachable control: \(element)",
                      file: file, line: line)
    }

    private func assertSelected(_ element: XCUIElement, _ selected: Bool,
                                file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "isSelected == %@", NSNumber(value: selected))
        let result = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: 3)
        XCTAssertEqual(result, .completed, file: file, line: line)
    }

    func testPrivateAlbumOpensDatedDayAndDismissesStackedSheets() {
        let app = launchSample(screen: "album")
        let closeAlbum = app.buttons["photoAlbumCloseButton"]
        XCTAssertTrue(closeAlbum.waitForExistence(timeout: 6))
        closeAlbum.tap()
        let openAlbum = app.buttons["openPhotoAlbumButton"]
        reveal(openAlbum, in: app)
        openAlbum.tap()
        XCTAssertTrue(app.staticTexts["photoAlbumTitle"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.otherElements["photoAlbumEmptyState"].exists)
        XCTAssertFalse(app.otherElements["photoAlbumMissingBanner"].exists)
        let tile = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "photoMosaicTile_")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 4))
        tile.tap()
        let closeDay = app.buttons["dayDetailCloseButton"]
        XCTAssertTrue(closeDay.waitForExistence(timeout: 4))
        XCTAssertTrue(app.navigationBars["Day 12 of 75"].exists)
        closeDay.tap()
        XCTAssertTrue(closeAlbum.waitForExistence(timeout: 4))
        closeAlbum.tap()
        XCTAssertTrue(app.buttons["floatingTab_journey"].waitForExistence(timeout: 4))
    }

    func testClosingArchiveTransitionReadOnlyHistoryAndNewPact() {
        let app = launchSample(screen: "closing")
        let archive = app.buttons["archivePactButton"]
        XCTAssertTrue(archive.waitForExistence(timeout: 6))
        XCTAssertTrue(archive.isEnabled)
        archive.tap()
        let newPact = app.buttons["closingStartNewPactButton"]
        XCTAssertTrue(newPact.waitForExistence(timeout: 4))
        XCTAssertFalse(archive.exists)
        let confirmation = app.descendants(matching: .any)["closingArchivedConfirmation"].firstMatch
        reveal(confirmation, in: app)
        XCTAssertTrue(confirmation.exists)

        let photos = app.buttons["closingPhotosRow"]
        reveal(photos, in: app)
        photos.tap()
        let tile = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "photoMosaicTile_")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 4))
        tile.tap()
        let notice = app.descendants(matching: .any)["dayDetailArchivedNotice"].firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 4))
        XCTAssertTrue(app.navigationBars["Day 75 of 75"].exists)
        app.buttons["dayDetailCloseButton"].tap()
        app.buttons["photoAlbumCloseButton"].tap()
        app.buttons["closingPageCloseButton"].tap()
        let today = app.buttons["floatingTab_today"]
        XCTAssertTrue(today.waitForExistence(timeout: 4))
        today.tap()
        XCTAssertTrue(app.descendants(matching: .any)["todayArchivedBanner"].firstMatch.waitForExistence(timeout: 4))
        for identifier in ["goalCheck_0", "pauseDayButton"] {
            let control = app.buttons[identifier]
            XCTAssertTrue(!control.exists || !control.isEnabled)
        }
        let closing = app.buttons["todayOpenClosingPageButton"]
        reveal(closing, in: app)
        closing.tap()
        XCTAssertTrue(newPact.waitForExistence(timeout: 4))
        newPact.tap()
        XCTAssertTrue(app.buttons["onboardingQuickStartButton"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["paywallTitle"].exists)
        completeQuickOnboardingToDayOne(app: app)
        XCTAssertTrue(app.staticTexts["todayHeroDayTitle"].label.contains("Day 1 of 75"))
    }

    func testShareCardSwitchesLayoutsWithoutChangingEarnedCount() {
        let app = launchSample(screen: "journey")
        let openShare = app.buttons["journeyShareCardButton"]
        XCTAssertTrue(openShare.waitForExistence(timeout: 6))
        reveal(openShare, in: app)
        openShare.tap()
        let sweet = app.buttons["shareLayout_sweetPromise"]
        let postcard = app.buttons["shareLayout_postcard"]
        let blue = app.buttons["shareLayout_seaBlue"]
        XCTAssertTrue(sweet.waitForExistence(timeout: 4))
        XCTAssertTrue(postcard.exists)
        XCTAssertTrue(blue.exists)
        assertSelected(sweet, true)
        assertSelected(postcard, false)
        assertSelected(blue, false)

        let headline = app.staticTexts["shareCardHeadline"]
        XCTAssertTrue(headline.waitForExistence(timeout: 4))
        XCTAssertEqual(headline.label, "Day 13 / 75")
        let caption = app.staticTexts["shareCardCaption"]
        XCTAssertTrue(caption.exists)
        XCTAssertFalse(caption.label.lowercased().contains("two weeks"))
        XCTAssertTrue(app.buttons["shareExportButton"].isEnabled)
        XCTAssertFalse(app.staticTexts["sharePrivacyCaption"].exists)
        XCTAssertFalse(app.staticTexts["shareZeroSealNotice"].exists)

        postcard.tap()
        assertSelected(postcard, true)
        assertSelected(sweet, false)
        assertSelected(blue, false)
        XCTAssertEqual(headline.label, "13 days sealed")
        XCTAssertFalse(caption.exists)
        XCTAssertTrue(app.buttons["shareExportButton"].isEnabled)
        XCTAssertFalse(app.staticTexts["sharePrivacyCaption"].exists)
        XCTAssertFalse(app.staticTexts["shareZeroSealNotice"].exists)

        blue.tap()
        assertSelected(blue, true)
        assertSelected(postcard, false)
        assertSelected(sweet, false)
        XCTAssertEqual(headline.label, "13 days sealed")
        XCTAssertTrue(app.buttons["shareExportButton"].isEnabled)
        XCTAssertFalse(app.staticTexts["sharePrivacyCaption"].exists)
        XCTAssertFalse(app.staticTexts["shareZeroSealNotice"].exists)

        sweet.tap()
        assertSelected(sweet, true)
        assertSelected(postcard, false)
        assertSelected(blue, false)
        XCTAssertEqual(headline.label, "Day 13 / 75")
        XCTAssertTrue(caption.exists)
        XCTAssertTrue(app.buttons["shareExportButton"].isEnabled)

        app.buttons["shareCardCloseButton"].tap()
        XCTAssertTrue(app.buttons["floatingTab_journey"].waitForExistence(timeout: 4))
    }

    func testShareCardSweetPromiseCompleteDay14AndZeroSealGuard() {
        // Seeded sharecard_sweet completes Day 14 -> "Day 14 / 75" + "Two weeks of showing up."
        let sweetApp = launchSample(screen: "sharecard_sweet")
        let sweet = sweetApp.buttons["shareLayout_sweetPromise"]
        let postcard = sweetApp.buttons["shareLayout_postcard"]
        let blue = sweetApp.buttons["shareLayout_seaBlue"]
        XCTAssertTrue(sweet.waitForExistence(timeout: 6))
        assertSelected(sweet, true)
        let headline = sweetApp.staticTexts["shareCardHeadline"]
        XCTAssertTrue(headline.waitForExistence(timeout: 4))
        XCTAssertEqual(headline.label, "Day 14 / 75")
        let caption = sweetApp.staticTexts["shareCardCaption"]
        XCTAssertTrue(caption.waitForExistence(timeout: 4))
        XCTAssertEqual(caption.label, "Two weeks of showing up.")
        XCTAssertTrue(sweetApp.buttons["shareExportButton"].isEnabled)
        XCTAssertFalse(sweetApp.staticTexts["sharePrivacyCaption"].exists)
        XCTAssertFalse(sweetApp.staticTexts["shareZeroSealNotice"].exists)
        postcard.tap()
        assertSelected(postcard, true)
        XCTAssertEqual(headline.label, "14 days sealed")
        blue.tap()
        assertSelected(blue, true)
        XCTAssertEqual(headline.label, "14 days sealed")
        sweet.tap()
        assertSelected(sweet, true)
        XCTAssertEqual(headline.label, "Day 14 / 75")
        sweetApp.terminate()

        // Fresh Day 1 pact (zero seals): Sweet Promise default suppresses celebratory caption and disables export.
        let freshApp = XCUIApplication()
        freshApp.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-qaResetState"]
        freshApp.launch()
        completeQuickOnboardingToDayOne(app: freshApp)
        freshApp.buttons["floatingTab_journey"].tap()
        let openShare = freshApp.buttons["journeyShareCardButton"]
        XCTAssertTrue(openShare.waitForExistence(timeout: 6))
        reveal(openShare, in: freshApp)
        openShare.tap()

        let freshSweet = freshApp.buttons["shareLayout_sweetPromise"]
        XCTAssertTrue(freshSweet.waitForExistence(timeout: 4))
        assertSelected(freshSweet, true)
        XCTAssertEqual(freshApp.staticTexts["shareCardHeadline"].label, "Your first seal awaits")
        XCTAssertFalse(freshApp.staticTexts["shareCardCaption"].exists)
        XCTAssertTrue(freshApp.staticTexts["shareZeroSealNotice"].exists)
        XCTAssertFalse(freshApp.staticTexts["sharePrivacyCaption"].exists)
        XCTAssertFalse(freshApp.buttons["shareExportButton"].isEnabled)
        freshApp.buttons["shareLayout_postcard"].tap()
        XCTAssertFalse(freshApp.buttons["shareExportButton"].isEnabled)
        freshApp.buttons["shareLayout_seaBlue"].tap()
        XCTAssertFalse(freshApp.buttons["shareExportButton"].isEnabled)
    }

    func testPartialWalkManualEditReopensWithOneMinuteRemainingAndPendingSeal() {
        let app = launchSample(screen: "today")
        let walk = app.buttons["goalDetails_0"]
        XCTAssertTrue(walk.waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["todayHeroDayTitle"].label.contains("Day 14 of 75"))
        walk.tap()
        XCTAssertTrue(app.staticTexts["00:00 left"].waitForExistence(timeout: 4))
        let manual = app.buttons["walkManualButton"]
        XCTAssertTrue(manual.waitForExistence(timeout: 4))
        manual.tap()
        let stepper = app.steppers["walkManualStepper"]
        XCTAssertTrue(stepper.waitForExistence(timeout: 4))
        XCTAssertTrue(stepper.label.contains("15 / 15") || app.staticTexts["15 / 15 min"].exists)
        // Resolve the native child action; iOS versions vary its label and identifier.
        let decrementAction = stepper.buttons.matching(NSPredicate(
            format: "label CONTAINS[c] 'decrement' OR label CONTAINS[c] 'decrease' OR identifier CONTAINS[c] 'decrement' OR identifier CONTAINS[c] 'decrease'"
        )).firstMatch
        // This fixture launches in English (LTR): the first child is the minus action.
        let decrement = decrementAction.exists ? decrementAction : stepper.buttons.element(boundBy: 0)
        XCTAssertTrue(decrement.exists && decrement.isHittable,
                      "Expected a tappable decrement child.\n\(stepper.debugDescription)")
        decrement.tap()
        let minutesChanged = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                stepper.label.contains("14 / 15") || app.staticTexts["14 / 15 min"].exists
            },
            object: stepper
        )
        XCTAssertEqual(XCTWaiter.wait(for: [minutesChanged], timeout: 3), .completed,
                       "Expected 14 minutes before saving.\n\(stepper.debugDescription)")
        app.buttons["walkManualSave"].tap()
        XCTAssertTrue(walk.waitForExistence(timeout: 4))
        walk.tap()
        XCTAssertTrue(app.staticTexts["01:00 left"].waitForExistence(timeout: 4))
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["pendingSeal"].firstMatch.waitForExistence(timeout: 4))
        XCTAssertFalse(app.descendants(matching: .any)["earnedSeal"].firstMatch.exists)
        XCTAssertFalse(app.buttons["celebrationDismissButton"].exists)
    }

    // MARK: - 1.1 Default Quick Onboarding Flow (Welcome -> 75 days -> 3 unchanged promises -> Sign -> Day 1, < 30s)

    func testOnboardingQuickDefaultPathUnderThirtySeconds() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-qaResetState"]
        app.launch()

        let quickStart = app.buttons["onboardingQuickStartButton"]
        XCTAssertTrue(quickStart.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["onboardingStartQuizButton"].exists)

        let start = Date()
        quickStart.tap()

        let duration75 = app.buttons["durationOption_75"]
        XCTAssertTrue(duration75.waitForExistence(timeout: 5))
        duration75.tap()
        app.buttons["onboardingNextButton"].tap()

        // Keep all three original promises and targets; do not open customization.
        XCTAssertTrue(app.textFields["promiseTitleField_0"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["promiseTitleField_1"].exists)
        XCTAssertTrue(app.textFields["promiseTitleField_2"].exists)
        XCTAssertEqual(app.textFields.matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "promiseTitleField_"
        )).count, 3)
        XCTAssertTrue(app.staticTexts["20 min / day"].exists)
        XCTAssertTrue(app.staticTexts["10 pages / day"].exists)
        XCTAssertTrue(app.staticTexts["64 fl oz / day"].exists)
        app.buttons["onboardingNextButton"].tap()

        // Sign directly without opening or typing the optional letter.
        let signBtn = app.buttons["onboardingSignPactButton"]
        XCTAssertTrue(signBtn.waitForExistence(timeout: 5))
        signBtn.tap()

        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertTrue(heroDay.isHittable)
        let elapsed = Date().timeIntervalSince(start)
        XCTAssertTrue(heroDay.label.contains("Day 1 of 75"))
        XCTAssertLessThan(elapsed, 30.0)
    }

    // Full optional customization coverage is independent of the default-path timing budget.
    func testOnboardingQuickExtendedCustomizationPath() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-qaResetState"]
        app.launch()

        let quickStart = app.buttons["onboardingQuickStartButton"]
        XCTAssertTrue(quickStart.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["onboardingStartQuizButton"].exists)

        quickStart.tap()

        // Step 1: Duration
        let duration75 = app.buttons["durationOption_75"]
        XCTAssertTrue(duration75.waitForExistence(timeout: 5))
        duration75.tap()
        app.buttons["onboardingNextButton"].tap()

        // Step 2: 3–7 Editable Daily Promises (default walking 20 min, reading 10 pages, water 64 fl oz)
        let walkField = app.textFields["promiseTitleField_0"]
        XCTAssertTrue(walkField.waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["promiseTitleField_1"].exists)
        XCTAssertTrue(app.textFields["promiseTitleField_2"].exists)
        XCTAssertTrue(app.staticTexts["20 min / day"].exists)
        XCTAssertTrue(app.staticTexts["10 pages / day"].exists)
        XCTAssertTrue(app.staticTexts["64 fl oz / day"].exists)

        // Adjust walking target 20 -> 15 -> 20 and add a 4th promise from library
        let minusWalk = app.buttons["promiseMinus_0"]
        XCTAssertTrue(minusWalk.exists)
        minusWalk.tap()
        XCTAssertTrue(app.staticTexts["15 min / day"].waitForExistence(timeout: 3))
        app.buttons["promisePlus_0"].tap()

        let addPromiseBtn = app.buttons["openTaskLibraryButton"]
        XCTAssertTrue(addPromiseBtn.exists)
        addPromiseBtn.tap()
        let stretchTask = app.buttons["libraryTask_move.stretch"]
        XCTAssertTrue(stretchTask.waitForExistence(timeout: 5))
        stretchTask.tap()
        let libraryDone = app.buttons["taskLibraryDoneButton"]
        XCTAssertTrue(libraryDone.waitForExistence(timeout: 5))
        libraryDone.tap()
        XCTAssertTrue(app.buttons["promiseRemove_3"].waitForExistence(timeout: 5))

        app.buttons["onboardingNextButton"].tap()

        // Step 3: Review + Optional Letter + Tap Sign -> Day 1 directly
        let letterToggle = app.buttons["onboardingLetterToggleButton"]
        XCTAssertTrue(letterToggle.waitForExistence(timeout: 5))
        if !letterToggle.isHittable { app.swipeUp() }
        letterToggle.tap()
        let letterTextView = app.textViews["onboardingLetterField"]
        let letterTextField = app.textFields["onboardingLetterField"]
        if letterTextView.waitForExistence(timeout: 3) {
            if !letterTextView.isHittable { app.swipeUp() }
            letterTextView.tap()
            letterTextView.typeText("Keep going.")
        } else {
            XCTAssertTrue(letterTextField.waitForExistence(timeout: 2),
                          "Opening the optional letter must expose an editable field.")
            if !letterTextField.isHittable { app.swipeUp() }
            letterTextField.tap()
            letterTextField.typeText("Keep going.")
        }

        let signBtn = app.buttons["onboardingSignPactButton"]
        XCTAssertTrue(signBtn.waitForExistence(timeout: 5))
        signBtn.tap()

        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertTrue(heroDay.label.contains("Day 1 of 75"))
    }

    // MARK: - 1.2 Optional Secondary Quiz Flow (Skip throughout + last "See my match" -> Duration -> Promises -> Sign)

    func testOnboardingOptionalQuizSeeMyMatchPath() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-qaResetState"]
        app.launch()

        let quizBtn = app.buttons["onboardingStartQuizButton"]
        XCTAssertTrue(quizBtn.waitForExistence(timeout: 8))
        quizBtn.tap()

        for q in 0..<4 {
            XCTAssertTrue(app.buttons["onboardingSkipButton"].waitForExistence(timeout: 4))
            let card = app.buttons["fitChoice_\(q)_\(q % 3)"]
            XCTAssertTrue(card.waitForExistence(timeout: 4))
            card.tap()

            if q < 3 {
                app.buttons["onboardingNextButton"].tap()
            } else {
                let seeMatchBtn = app.buttons["onboardingSeeMyMatchButton"]
                XCTAssertTrue(seeMatchBtn.waitForExistence(timeout: 4))
                seeMatchBtn.tap()
            }
        }

        XCTAssertTrue(app.buttons["onboardingSkipButton"].waitForExistence(timeout: 4))
        let useMatchBtn = app.buttons["onboardingUseMatchButton"]
        XCTAssertTrue(useMatchBtn.waitForExistence(timeout: 5))
        useMatchBtn.tap()

        // Duration -> Promises -> Review -> Sign -> Day 1
        let nextBtn = app.buttons["onboardingNextButton"]
        XCTAssertTrue(nextBtn.waitForExistence(timeout: 5))
        nextBtn.tap()
        XCTAssertTrue(nextBtn.waitForExistence(timeout: 5))
        nextBtn.tap()

        let signBtn = app.buttons["onboardingSignPactButton"]
        XCTAssertTrue(signBtn.waitForExistence(timeout: 5))
        signBtn.tap()

        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertTrue(heroDay.label.contains("Day 1 of 75"))
    }

    // MARK: - 1.3 Optional Secondary Quiz Skip Path (<= 30s)

    func testOnboardingOptionalQuizSkipPathUnderThirtySeconds() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-qaResetState"]
        app.launch()

        let quizBtn = app.buttons["onboardingStartQuizButton"]
        XCTAssertTrue(quizBtn.waitForExistence(timeout: 8))
        let start = Date()
        quizBtn.tap()

        let skipBtn = app.buttons["onboardingSkipButton"]
        XCTAssertTrue(skipBtn.waitForExistence(timeout: 5))
        skipBtn.tap()

        let duration75 = app.buttons["durationOption_75"]
        XCTAssertTrue(duration75.waitForExistence(timeout: 5))
        app.buttons["onboardingNextButton"].tap()
        XCTAssertTrue(app.buttons["onboardingNextButton"].waitForExistence(timeout: 5))
        app.buttons["onboardingNextButton"].tap()

        let signBtn = app.buttons["onboardingSignPactButton"]
        XCTAssertTrue(signBtn.waitForExistence(timeout: 5))
        signBtn.tap()

        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertLessThan(Date().timeIntervalSince(start), 30.0)
    }

    private func completeQuickOnboardingToDayOne(app: XCUIApplication) {
        let quickStart = app.buttons["onboardingQuickStartButton"]
        XCTAssertTrue(quickStart.waitForExistence(timeout: 8))
        quickStart.tap()

        let nextBtn = app.buttons["onboardingNextButton"]
        XCTAssertTrue(nextBtn.waitForExistence(timeout: 5))
        nextBtn.tap()

        XCTAssertTrue(nextBtn.waitForExistence(timeout: 5))
        nextBtn.tap()

        let signBtn = app.buttons["onboardingSignPactButton"]
        XCTAssertTrue(signBtn.waitForExistence(timeout: 5))
        signBtn.tap()

        XCTAssertTrue(app.staticTexts["todayHeroDayTitle"].waitForExistence(timeout: 6))
    }

    // MARK: - 2.3, 3.1, 3.2, 3.3, 3.5 Today Hydration, 160pt Wax Seal Overlay, Backfill & Pause

    func testTodayHydrationWaxSealCelebrationBackfillAndPauseFlow() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-qaResetState", "-qaSeedSample", "-qaScreen", "today"]
        app.launch()

        let heroDay = app.staticTexts["todayHeroDayTitle"]
        XCTAssertTrue(heroDay.waitForExistence(timeout: 6))
        XCTAssertTrue(heroDay.label.contains("Day 14 of 75"))

        // Zero "Sample" badge visible in main Today view (Issue #2.4)
        XCTAssertFalse(app.staticTexts["Sample"].exists)

        // Complete hydration (32 oz + four 8 oz servings) & final check-off -> triggers 160pt Wax Seal Overlay!
        let waterDetails = app.buttons["goalDetails_2"]
        XCTAssertTrue(waterDetails.waitForExistence(timeout: 5))
        waterDetails.tap()
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 4))
        close.tap()
        let waterAdd = app.buttons["waterAddButton"]
        XCTAssertTrue(waterAdd.waitForExistence(timeout: 5))
        for _ in 0..<4 { waterAdd.tap() }

        let finalCheck = app.buttons["goalCheck_1"]
        XCTAssertTrue(finalCheck.waitForExistence(timeout: 5))
        if !finalCheck.isHittable { app.swipeUp() }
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

        func exposePauseControl() {
            // Hittability alone does not guarantee the floating dock is clear.
            app.swipeUp()
            for _ in 0..<3 {
                if pauseButton.isHittable && pauseButton.frame.maxY < todayTab.frame.minY {
                    break
                }
                app.swipeUp()
            }
            XCTAssertTrue(pauseButton.isHittable)
            XCTAssertLessThan(pauseButton.frame.maxY, todayTab.frame.minY)
        }

        exposePauseControl()
        let unpausedLabel = pauseButton.label
        pauseButton.tap()
        XCTAssertTrue(app.staticTexts["Day paused"].waitForExistence(timeout: 4))
        exposePauseControl()
        pauseButton.tap()
        expectation(for: NSPredicate(format: "label == %@", unpausedLabel), evaluatedWith: pauseButton, handler: nil)
        waitForExpectations(timeout: 4)
    }

    // MARK: - 4.1, 4.3, 5.1 Developer Disclosure Sample Toggle, Wax Seal Wall & 4:5 Hero Share Card

    func testSampleDay14JourneyStampWallAndShareCardFlow() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-qaResetState"]
        app.launch()

        // Complete quick onboarding to reach TabView
        completeQuickOnboardingToDayOne(app: app)

        // Switch to Pacts tab via floating capsule dock, select a cover, expand Developer / App Review section, toggle Sample Day 14
        app.buttons["floatingTab_pacts"].tap()
        XCTAssertFalse(app.buttons["themeOption_softGirl"].exists)
        let cover = app.buttons["journalCover_1"]
        if !cover.isHittable { app.swipeUp() }
        XCTAssertTrue(cover.waitForExistence(timeout: 5))
        cover.tap()
        XCTAssertTrue(cover.isSelected)

        let pactsTab = app.buttons["floatingTab_pacts"]
        func exposeAboveDock(_ element: XCUIElement) {
            for _ in 0..<3 {
                if element.isHittable && app.frame.contains(element.frame)
                    && element.frame.maxY < pactsTab.frame.minY { break }
                app.swipeUp()
            }
            XCTAssertTrue(element.isHittable)
            XCTAssertTrue(app.frame.contains(element.frame))
            XCTAssertLessThan(element.frame.maxY, pactsTab.frame.minY)
        }

        let devBtn = app.buttons["developerToolsDisclosureButton"]
        // Use Settings' 148pt bottom padding even when the dock-covered button is hittable.
        app.swipeUp()
        XCTAssertTrue(devBtn.waitForExistence(timeout: 5))
        exposeAboveDock(devBtn)
        devBtn.tap()

        let sampleToggle = app.switches["samplePactToggle"].firstMatch
        XCTAssertTrue(sampleToggle.waitForExistence(timeout: 5))
        exposeAboveDock(sampleToggle)
        // SwiftUI may expose the actual switch as a child on iOS 18/26+.
        let switchChild = sampleToggle.switches.firstMatch
        let sampleSwitch = switchChild.exists ? switchChild : sampleToggle
        exposeAboveDock(sampleSwitch)
        XCTAssertTrue(sampleSwitch.isEnabled)
        sampleSwitch.tap()
        expectation(for: NSPredicate(format: "isEnabled == true AND value == %@", "1"),
                    evaluatedWith: sampleSwitch, handler: nil)
        waitForExpectations(timeout: 5)

        // Switch to Journey tab via floating capsule dock and inspect Day 14 cell
        app.buttons["floatingTab_journey"].tap()
        let browse = app.buttons["browseJournal"]
        XCTAssertTrue(browse.waitForExistence(timeout: 6))
        browse.tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5))
        app.buttons["journalDone"].tap()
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
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-qaResetState"]
        app.launch()

        // Complete quick onboarding to create first active pact
        completeQuickOnboardingToDayOne(app: app)

        // Switch to Pacts tab via floating capsule dock
        app.buttons["floatingTab_pacts"].tap()

        // Switch Hydration Unit oz -> mL
        let mlButton = app.segmentedControls["waterUnitPicker"].buttons["mL"]
        if !mlButton.isHittable { app.swipeUp() }
        XCTAssertTrue(mlButton.waitForExistence(timeout: 5))
        mlButton.tap()

        // Keep the removed English privacy-copy regression covered in an English session.
        reveal(app.descendants(matching: .any)["legalPrivacyLink"].firstMatch, in: app)
        XCTAssertEqual(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "100% on-device")).count,
            0
        )

        // Scroll back up to New Pact button and attempt 2nd active pact on Free -> must present Paywall!
        let newPactBtn = app.buttons["newPactButton"]
        revealUp(newPactBtn, in: app)
        newPactBtn.tap()

        let paywallTitle = app.staticTexts["paywallTitle"]
        XCTAssertTrue(paywallTitle.waitForExistence(timeout: 5))

        // Verify sticky bottom CTA & Restore Purchases are hittable WITHOUT scrolling
        let purchaseBtn = app.buttons["paywallPurchaseButton"]
        let restoreBtn = app.buttons["paywallRestoreButton"]
        XCTAssertTrue(purchaseBtn.exists && purchaseBtn.isHittable)
        XCTAssertTrue(restoreBtn.exists && restoreBtn.isHittable)

        XCTAssertTrue(app.buttons["viewJournalButton"].isHittable)
        let lifetimePlan = app.buttons["paywallPlan_lifetime"]
        if lifetimePlan.exists { lifetimePlan.tap() }

        let closeBtn = app.buttons["paywallCancelButton"]
        XCTAssertTrue(closeBtn.exists && closeBtn.isHittable)
        closeBtn.tap()
    }

    // MARK: - Product Copy Review: Pacts Disclosure/CSV, Reminder Picker, Cooldown Parity & Editable Amend Cleanup

    func testPactsCopyCleanupDisclosureReminderAndCooldownDateParity() {
        let app = launchSample(screen: "pacts", language: "zh-Hans")

        // 1) Cooldown Amend row displays the exact same journal.nextEdit date as AmendPactSheetView
        let amendBtn = app.buttons["amendPactButton"]
        XCTAssertTrue(amendBtn.waitForExistence(timeout: 6))
        let amendRowLabel = amendBtn.label
        amendBtn.tap()

        let cooldownNotice = app.staticTexts["amendCooldownNotice"]
        XCTAssertTrue(cooldownNotice.waitForExistence(timeout: 4))
        XCTAssertFalse(app.staticTexts["amendSubtitle"].exists)
        XCTAssertFalse(app.buttons["amendResealButton"].exists)
        XCTAssertTrue(
            amendRowLabel.contains(cooldownNotice.label),
            "Expected Pacts amend row '\(amendRowLabel)' to match sheet cooldown notice '\(cooldownNotice.label)'."
        )
        let closeAmend = app.buttons["amendCloseButton"]
        XCTAssertTrue(closeAmend.waitForExistence(timeout: 4))
        closeAmend.tap()
        XCTAssertTrue(amendBtn.waitForExistence(timeout: 4))

        // 2) Data & export disclosure is collapsed by default and reveals privacy note + CSV action when expanded
        let dataDisclosure = app.descendants(matching: .any)["dataAndExportDisclosure"].firstMatch
        reveal(dataDisclosure, in: app)
        XCTAssertFalse(app.staticTexts["dataExportPrivacyNote"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["exportCSVLink"].firstMatch.exists)
        attachScreen("PactsSettings", in: app)

        dataDisclosure.tap()
        let privacyNote = app.staticTexts["dataExportPrivacyNote"]
        XCTAssertTrue(privacyNote.waitForExistence(timeout: 4))
        let exportCSV = app.descendants(matching: .any)["exportCSVLink"].firstMatch
        XCTAssertTrue(exportCSV.waitForExistence(timeout: 4))
        reveal(exportCSV, in: app)
        attachScreen("PactsDataExpanded", in: app)

        // 3) Legal links remain present (removed English copy is checked in the English settings flow).
        let privacyLink = app.descendants(matching: .any)["legalPrivacyLink"].firstMatch
        let termsLink = app.descendants(matching: .any)["legalTermsLink"].firstMatch
        reveal(privacyLink, in: app)
        XCTAssertTrue(privacyLink.exists)
        XCTAssertTrue(termsLink.exists)

        // 4) Daily reminder toggle hides DatePicker when off and reveals it when enabled
        let reminderToggle = app.switches["dailyReminderToggle"]
        revealUp(reminderToggle, in: app)
        XCTAssertFalse(app.descendants(matching: .any)["dailyReminderTimePicker"].firstMatch.exists)

        let switchControl = reminderToggle.switches.firstMatch.exists ? reminderToggle.switches.firstMatch : reminderToggle
        switchControl.tap()
        let timePicker = app.descendants(matching: .any)["dailyReminderTimePicker"].firstMatch
        XCTAssertTrue(timePicker.waitForExistence(timeout: 4))

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allowButton = springboard.buttons["Allow"]
        if allowButton.waitForExistence(timeout: 2) {
            allowButton.tap()
        } else if springboard.alerts.firstMatch.exists {
            springboard.alerts.firstMatch.buttons.firstMatch.tap()
        }
    }

    func testWelcomeFootnoteRemovedAndEditableAmendSheetCleanup() {
        // 1) Welcome screen removes quick.welcome.footnote layout
        let welcomeApp = XCUIApplication()
        welcomeApp.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-qaResetState", "-qaScreen", "onboarding"]
        welcomeApp.launch()
        XCTAssertTrue(welcomeApp.buttons["onboardingQuickStartButton"].waitForExistence(timeout: 6))
        XCTAssertEqual(
            welcomeApp.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "30 seconds")).count,
            0
        )
        welcomeApp.terminate()

        // 2) Editable Pacts amend row is title-only; Amend sheet shows subtitle, single-line check task,
        //    clean unmodified preset title without stale number, preserved custom title, and clear save CTA
        let app = launchSample(screen: "amend_editable", language: "zh-Hans")
        let amendBtn = app.buttons["amendPactButton"]
        XCTAssertTrue(amendBtn.waitForExistence(timeout: 6))
        XCTAssertFalse(amendBtn.label.contains("·"))
        amendBtn.tap()

        XCTAssertTrue(app.staticTexts["amendSubtitle"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.staticTexts["amendCooldownNotice"].exists)

        // The first three realistic presets use clean localized titles, with targets only below.
        for (index, title, target) in [(0, "运动", "45"), (1, "每日喝水", "64"), (2, "每日阅读", "10")] {
            let rowTitle = app.staticTexts["amendRowTitle_\(index)"]
            XCTAssertTrue(rowTitle.waitForExistence(timeout: 4))
            XCTAssertEqual(rowTitle.label, title)
            XCTAssertTrue(app.staticTexts["amendRowSubtitle_\(index)"].label.contains(target))
        }
        attachScreen("EditPact", in: app)
        let waterTitle = app.staticTexts["amendRowTitle_1"]

        // Existing .check task omits duplicated check-type second line.
        let checkTitle = app.staticTexts["amendRowTitle_3"]
        reveal(checkTitle, in: app)
        XCTAssertFalse(app.staticTexts["amendRowSubtitle_3"].exists)

        // Custom-named quantitative task is never stripped.
        let customTitle = app.staticTexts["amendRowTitle_4"]
        reveal(customTitle, in: app)
        XCTAssertEqual(customTitle.label, "Custom 25 min run")

        let resealBtn = app.buttons["amendResealButton"]
        reveal(resealBtn, in: app)
        XCTAssertFalse(resealBtn.isEnabled)
        XCTAssertTrue(app.staticTexts["amendRuleFooter"].exists)

        // Increment water target 64 -> 72 oz: title stays clean without stale "64" and reseal CTA enables
        let plusWater = app.buttons["amendPlus_1"]
        revealUp(plusWater, in: app)
        plusWater.tap()
        XCTAssertEqual(waterTitle.label, "每日喝水")
        let waterSubtitle = app.descendants(matching: .any)["amendRowSubtitle_1"].firstMatch
        XCTAssertTrue(waterSubtitle.waitForExistence(timeout: 3))
        XCTAssertTrue(waterSubtitle.label.contains("72"))

        reveal(resealBtn, in: app)
        XCTAssertTrue(resealBtn.isEnabled)
        app.buttons["amendCloseButton"].tap()
    }
}
