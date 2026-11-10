import XCTest

@MainActor
final class LegalSupportAndReviewUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        UITestLaunch.launch(app, account: .unlocked)

        if app.buttons["onboarding_skip_button"].waitForExistence(timeout: 1) {
            app.buttons["onboarding_skip_button"].tap()
        }

        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))
    }

    override func tearDown() async throws {
        app.terminate()
        app = nil
    }

    func testLegalSupportLinksAreReachable() throws {
        openMore()
        for (identifier, host) in [("privacy_policy_link", "privacy.contenthelper.in"), ("support_link", "support.contenthelper.in")] {
            let link = app.descendants(matching: .any)[identifier]
            for _ in 0..<6 {
                if link.exists && link.isHittable { break }
                app.swipeUp()
            }
            XCTAssertTrue(link.waitForExistence(timeout: 3))
            ScoreDeckUITestSupport.tapButtonInSafeArea(link, in: app)
            let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
            let foreground = NSPredicate(format: "state == %d", XCUIApplication.State.runningForeground.rawValue)
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: foreground, object: safari)], timeout: 10), .completed)
            let address = safari.textFields.matching(NSPredicate(format: "identifier IN %@", ["URL", "Address", "Address and Search"])).firstMatch
            XCTAssertTrue(address.waitForExistence(timeout: 5))
            address.tap()
            let destination = NSPredicate(format: "value CONTAINS %@", host)
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: destination, object: address)], timeout: 5), .completed)
            let attachment = XCTAttachment(screenshot: safari.screenshot())
            attachment.name = "\(identifier)-destination"
            attachment.lifetime = .keepAlways
            add(attachment)
            app.activate()
            XCTAssertTrue(app.buttons["theme_light_button"].waitForExistence(timeout: 5))
        }
    }

    func testMoreUpgradeOpensPaywallForGrandfatheredUser() throws {
        app.terminate()
        UITestLaunch.launch(app, account: .grandfathered(starts: 24))
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 5))
        openMore()
        let upgrade = app.buttons["more_upgrade_button"]
        XCTAssertTrue(upgrade.waitForExistence(timeout: 5))
        ScoreDeckUITestSupport.tapButtonInSafeArea(upgrade, in: app)
        XCTAssertTrue(app.descendants(matching: .any)["paywall_main"].waitForExistence(timeout: 5))
        app.buttons["paywall_close_button"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["paywall_main"].waitForNonExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["new_game_button"].isHittable)
    }

    func testEligibleReviewUsesNativeRequestWithoutCustomSheet() throws {
        app.terminate()
        app = XCUIApplication()
        UITestLaunch.launch(app, account: .unlocked, arguments: ["-force-review-ask"])

        if app.buttons["onboarding_skip_button"].waitForExistence(timeout: 1) {
            app.buttons["onboarding_skip_button"].tap()
        }
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))

        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        app.buttons["game_tile_generic"].tap()
        fillPlayerNames(["ada", "ben"])
        app.buttons["start_game_button"].tap()
        XCTAssertTrue(app.segmentedControls["win_condition_picker"].waitForExistence(timeout: 2))
        app.buttons["start_game_button"].tap()
        XCTAssertTrue(app.buttons["end_game_button"].waitForExistence(timeout: 3))

        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 5))
        ScoreDeckUITestSupport.dismissDeckTutorialIfPresent(in: app)
        ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)
        ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)
        ScoreDeckUITestSupport.waitForDeckToClose(in: app)
        app.buttons["end_game_button"].tap()
        XCTAssertTrue(app.alerts.buttons["end game"].waitForExistence(timeout: 5))
        app.alerts.buttons["end game"].tap()

        XCTAssertTrue(app.staticTexts["winner_text"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["review_ask_rate_button"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["review_ask_later_button"].exists)
        XCTAssertFalse(app.staticTexts["How was game night?"].exists)
    }

    private func openMore() {
        let options = app.buttons["home_options_button"]
        XCTAssertTrue(options.waitForExistence(timeout: 5))
        options.tap()
        let more = app.buttons["legal_support_button"]
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        ScoreDeckUITestSupport.tapButtonInSafeArea(more, in: app)
        XCTAssertTrue(app.buttons["theme_light_button"].waitForExistence(timeout: 5))
    }

    private func fillPlayerNames(_ names: [String]) {
        for (index, name) in names.enumerated() {
            let field = app.textFields["player_name_field_\(index)"]
            XCTAssertTrue(field.waitForExistence(timeout: 2))
            field.tap()
            field.typeText(name)
        }
    }
}
