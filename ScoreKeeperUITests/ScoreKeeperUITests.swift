import XCTest

@MainActor
final class ScoreKeeperUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        UITestLaunch.launch(app, account: .unlocked)
    }

    override func tearDown() async throws {
        app.terminate()
        app = nil
    }

    // MARK: - Test 0: First launch onboarding

    func testOnboardingSkipAndStartFlows() throws {
        launchOnboarding()

        assertOnboardingTitle("more play\nless maths")
        app.buttons["onboarding_skip_button"].tap()
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))

        launchOnboarding()

        assertOnboardingTitle("more play\nless maths")
        app.buttons["onboarding_primary_button"].tap()
        assertOnboardingTitle("set up in seconds")
        app.buttons["onboarding_primary_button"].tap()
        assertOnboardingTitle("every night becomes history")
        app.buttons["onboarding_primary_button"].tap()
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))
    }

    // MARK: - Test 1: Create Generic Game and navigate to scoring

    func testCreateGenericGameAndScore() throws {
        navigateToGenericScoring(playerNames: ["alice", "bob", "charlie"])

        // Verify scoring screen is shown
        XCTAssertTrue(app.buttons["end_game_button"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["submit_round_button"].waitForExistence(timeout: 2))

        // Verify player names are visible
        XCTAssertTrue(app.staticTexts["alice"].exists)
        XCTAssertTrue(app.staticTexts["bob"].exists)
        XCTAssertTrue(app.staticTexts["charlie"].exists)

        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 10))
        app.buttons["recognize_score_button"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["deck_no_ink_hint"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["submit_round_button"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["round 1"].exists)
        XCTAssertFalse(app.staticTexts["winner_text"].exists)
        XCTAssertFalse(app.staticTexts["round 2"].exists)

        // Submit a round (all zeros is fine)
        completeRound(playerNames: ["alice", "bob", "charlie"])

        // End Game
        endGameViaAlert()

        // Game Over: verify winner text
        let winnerText = app.staticTexts["winner_text"]
        XCTAssertTrue(winnerText.waitForExistence(timeout: 2))
        XCTAssertTrue(winnerText.exists)
    }

    // MARK: - Test 2: Create Ten Phases Game → Score → End

    func testCreatePhase10GameAndScore() throws {
        navigateToScoring(gameTileID: "game_tile_phase10", playerNames: ["alice", "bob"])

        // Submit one round for Ten Phases through the handwriting deck.
        completeRound(playerNames: ["alice", "bob"], gameType: "phase10")

        // End Game
        endGameViaAlert()

        // Game Over: verify
        XCTAssertTrue(app.staticTexts["winner_text"].waitForExistence(timeout: 2))
    }

    // MARK: - Test 3: Create game, navigate to scoring, verify screen

    func testResumeInProgressGame() throws {
        navigateToGenericScoring(playerNames: ["alice", "bob"])

        completeRound(playerNames: ["alice", "bob"])
        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["alice"].exists)
        XCTAssertTrue(app.staticTexts["bob"].exists)

        app.buttons["scoring_home_button"].tap()
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))

        let activeRows = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'active_game_'"))
        XCTAssertTrue(activeRows.element(boundBy: 0).waitForExistence(timeout: 3))
        XCTAssertEqual(activeRows.count, 1)

        let firstSlider = activeRows.element(boundBy: 0)
        let sliderStart = firstSlider.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5))
        let sliderEnd = firstSlider.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5))
        sliderStart.press(forDuration: 0.1, thenDragTo: sliderEnd)

        XCTAssertTrue(app.buttons["submit_round_button"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["alice"].exists)
        XCTAssertTrue(app.staticTexts["bob"].exists)
        XCTAssertFalse(app.staticTexts["winner_text"].exists)
    }

    // MARK: - Test 4: Play Again

    func testPlayAgain() throws {
        navigateToGenericScoring(playerNames: ["alice", "bob"])

        completeRound(playerNames: ["alice", "bob"])

        // End Game
        endGameViaAlert()

        // Swipe up to reveal buttons at bottom
        app.swipeUp()

        // Verify Game Over screen and tap Play Again
        let playAgainButton = app.buttons["play_again_button"]
        XCTAssertTrue(playAgainButton.waitForExistence(timeout: 3))
        playAgainButton.tap()
        waitUntilHittable(app.buttons["end_game_button"])

        // Verify we're back on scoring screen with same players
        XCTAssertTrue(app.buttons["end_game_button"].waitForExistence(timeout: 5))
    }

    func testGameFinishedElsewhereRoutesDinnerScoringToResult() throws {
        assertGameFinishedElsewhereRoutesToResult(gameTileID: "game_tile_whatsForDinner", gameType: "whatsForDinner")
    }

    func testGameFinishedElsewhereRoutesTenPhasesScoringToResult() throws {
        assertGameFinishedElsewhereRoutesToResult(gameTileID: "game_tile_phase10", gameType: "phase10")
    }

    private func assertGameFinishedElsewhereRoutesToResult(gameTileID: String, gameType: String) {
        relaunch(arguments: ["-end-game-elsewhere"])
        navigateToScoring(gameTileID: gameTileID, playerNames: ["mina", "omar"])
        completeRound(playerNames: ["mina", "omar"], gameType: gameType)
        XCTAssertTrue(app.staticTexts["winner_text"].waitForExistence(timeout: 10))
        let roundCount = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '1 round'")).firstMatch
        XCTAssertTrue(roundCount.waitForExistence(timeout: 5))
        let home = app.buttons["home_button"]
        if !home.isHittable { app.swipeUp() }
        XCTAssertTrue(home.waitForExistence(timeout: 5))
        home.tap()
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 5))
        let activeGames = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'active_game_'"))
        XCTAssertEqual(activeGames.count, 0)
    }

    // MARK: - Test 5: Game history

    func testGameHistory() throws {
        // Complete first game
        navigateToGenericScoring(playerNames: ["alice", "bob"])
        completeRound(playerNames: ["ada", "ben"])
        endGameViaAlert()
        app.swipeUp()
        let homeButton = app.buttons["home_button"]
        XCTAssertTrue(homeButton.waitForExistence(timeout: 3))
        homeButton.tap()
        waitUntilHittable(app.buttons["new_game_button"])

        // Complete second game
        let newGameButton = app.buttons["new_game_button"]
        XCTAssertTrue(newGameButton.waitForExistence(timeout: 3))
        ScoreDeckUITestSupport.tapButtonInSafeArea(newGameButton, in: app)
        tapGameTile("game_tile_generic")
        fillPlayerNames(["charlie", "Diana"])
        app.buttons["start_game_button"].tap()
        app.buttons["start_game_button"].tap()
        completeRound(playerNames: ["ada", "ben"])
        endGameViaAlert()
        app.swipeUp()
        let homeButton2 = app.buttons["home_button"]
        XCTAssertTrue(homeButton2.waitForExistence(timeout: 3))
        homeButton2.tap()
        app.buttons["tab_history"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["history_card_0"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["history_card_1"].exists)
    }

    // MARK: - Test 6: Cautious user fixes invalid setup

    func testPlayerSetupValidatesDuplicateNames() throws {
        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        tapGameTile("game_tile_generic")

        fillPlayerNames(["alex", "alex"])

        XCTAssertTrue(app.staticTexts["player names must be unique"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["start_game_button"].isEnabled)

        replaceText(in: app.textFields["player_name_field_1"], with: "jordan")

        XCTAssertFalse(app.staticTexts["player names must be unique"].exists)
        XCTAssertTrue(app.buttons["start_game_button"].isEnabled)
    }

    // MARK: - Test 7: Score-focused user adjusts points

    // MARK: - Test 8: What's for Dinner player records a meal reveal

    func testWhatsForDinnerMealRevealFlow() throws {
        navigateToScoring(gameTileID: "game_tile_whatsForDinner", playerNames: ["mina", "nora", "omar"])

        let caller = app.buttons["meal_reveal_mina"]
        let scoreButton = app.buttons["submit_round_button"]
        let origin = app.coordinate(withNormalizedOffset: .zero)
        for _ in 0..<4 {
            if caller.frame.maxY <= scoreButton.frame.minY { break }
            let footerTop = scoreButton.frame.minY
            origin.withOffset(CGVector(dx: app.frame.midX, dy: footerTop - 30))
                .press(forDuration: 0.1, thenDragTo: origin.withOffset(CGVector(dx: app.frame.midX, dy: footerTop - 150)))
        }
        XCTAssertLessThanOrEqual(caller.frame.maxY, scoreButton.frame.minY)
        caller.tap()
        XCTAssertFalse(app.descendants(matching: .any)["round_entry_deck"].exists)
        XCTAssertTrue(app.staticTexts["caller"].firstMatch.waitForExistence(timeout: 2))

        // Every game uses the handwriting deck for the round now.
        completeRound(playerNames: ["mina", "nora", "omar"])

        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["rounds"].exists)
    }

    // MARK: - Test 9: Repeat user chooses saved roster players

    func testRosterReuseAddsSavedPlayers() throws {
        completeGenericGame(playerNames: ["riley", "sam"])

        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))
        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        tapGameTile("game_tile_phase10")
        app.buttons["roster_button"].tap()

        let riley = app.buttons["roster_player_riley"]
        let sam = app.buttons["roster_player_sam"]
        XCTAssertTrue(riley.waitForExistence(timeout: 3))
        XCTAssertTrue(sam.waitForExistence(timeout: 3))

        riley.tap()
        sam.tap()
        app.buttons["add (2)"].tap()

        XCTAssertTrue(waitForTextFields(["player_name_field_0", "player_name_field_1"], toContain: ["riley", "sam"]))
        XCTAssertTrue(app.buttons["start_game_button"].isEnabled)
    }

    // MARK: - Test 10: Theme and stats user explores completed data

    func testThemeToggleAndHeadToHeadStatsNavigation() throws {
        XCTAssertFalse(app.buttons["theme_button"].exists)
        openSettings()
        XCTAssertTrue(app.buttons["theme_dark_button"].waitForExistence(timeout: 3))
        app.buttons["theme_dark_button"].tap()
        app.buttons["theme_system_button"].tap()
        app.navigationBars.buttons.firstMatch.tap()

        completeGenericGame(playerNames: ["taylor", "morgan"])

        // Stats now belongs to the Players page, directly below Add Player.
        // Open that page before locating the Head to Head control. The dock
        // tab may not exist yet: navigation from the game-over screen runs
        // through the router's ~175ms deferral, so wait instead of an
        // instant exists check.
        let playersTab = app.buttons["tab_stats"]
        if playersTab.waitForExistence(timeout: 5) {
            playersTab.tap()
            usleep(400_000)
        }

        let headToHeadButton = app.buttons["head_to_head_button"]
        XCTAssertTrue(headToHeadButton.waitForExistence(timeout: 5))

        let playersScrollView = app.scrollViews
            .containing(.button, identifier: "head_to_head_button")
            .firstMatch
        let dockTop = app.frame.height - 130
        let safeTop: CGFloat = 80

        var pushed = false
        for _ in 0..<12 {
            let frame = headToHeadButton.frame
            let visibleTop = max(frame.minY, safeTop)
            let visibleBottom = min(frame.maxY, dockTop)
            let visibleHeight = visibleBottom - visibleTop
            // The button's AX frame is only ~34pt tall (QuietLinkRow label +
            // padding), so a 40/44pt clearance threshold could never be met
            // even when the button was fully visible. Require ~2/3 of it.
            if headToHeadButton.isHittable, visibleHeight >= 24 {
                // Native tap first — XCUI resolves the hit point itself and
                // this is what worked before the dock was added.
                headToHeadButton.tap()
                if app.navigationBars["head to head"].waitForExistence(timeout: 2) {
                    pushed = true
                    break
                }
                // Fallback 1: tap the visible label text (fresh query, own hit area).
                let rowLabel = app.staticTexts["head to head"]
                if rowLabel.exists && rowLabel.isHittable {
                    rowLabel.tap()
                    if app.navigationBars["head to head"].waitForExistence(timeout: 2) {
                        pushed = true
                        break
                    }
                }
                // Fallback 2: explicit coordinate inside the visible band.
                let point = CGPoint(x: frame.midX, y: (visibleTop + visibleBottom) / 2)
                let normalized = CGVector(
                    dx: point.x / app.frame.width,
                    dy: point.y / app.frame.height
                )
                app.coordinate(withNormalizedOffset: normalized).tap()
                if app.navigationBars["head to head"].waitForExistence(timeout: 2) {
                    pushed = true
                    break
                }
                // Swallowed — the tap likely landed on the dock. Re-open Players and retry.
                if app.buttons["tab_stats"].exists {
                    app.buttons["tab_stats"].tap()
                    usleep(400_000)
                }
            } else if frame.minY < safeTop {
                // Overshot past the top of the screen: ease back down.
                playersScrollView.swipeDown(velocity: .fast)
                usleep(300_000)
            } else {
                // Below the fold or behind the dock: scroll the Players view.
                playersScrollView.swipeUp(velocity: .fast)
                usleep(300_000)
            }
        }
        XCTAssertTrue(pushed, "Head to Head screen never appeared")
        // The redesigned picker's menu button carries the full label
        // "player one, select a player" / "player two, select a player".
        let playerOnePicker = app.buttons["player one, select a player"]
        XCTAssertTrue(playerOnePicker.waitForExistence(timeout: 3))
        playerOnePicker.tap()
        app.buttons["taylor"].firstMatch.tap()
        let playerTwoPicker = app.buttons["player two, select a player"]
        XCTAssertTrue(playerTwoPicker.waitForExistence(timeout: 3))
        playerTwoPicker.tap()
        app.buttons["morgan"].firstMatch.tap()

        XCTAssertTrue(app.staticTexts["1 game together"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["1 game together"].exists)
    }

    // MARK: - Test 11: History is reachable with one completed game


    func testPlayerStatsNavigationFromStatsEntry() throws {
        completeGenericGame(playerNames: ["taylor", "morgan"])

        XCTAssertFalse(app.buttons["head_to_head_button"].exists)
        app.buttons["tab_stats"].tap()
        let addPlayerButton = app.buttons["add_new_player_button"]
        XCTAssertTrue(addPlayerButton.waitForExistence(timeout: 3))
        XCTAssertEqual(addPlayerButton.label, "add player")

        // Scroll to find the saved player card (chip row was removed; the
        // saved player card now opens the player history).
        let savedPlayerButton = app.buttons["saved_player_taylor"]
        var found = false
        for _ in 0..<6 {
            if savedPlayerButton.exists && savedPlayerButton.isHittable {
                found = true
                break
            }
            app.swipeUp(velocity: .fast)
        }
        XCTAssertTrue(found || savedPlayerButton.exists, "saved_player_taylor not found after scrolling")
        XCTAssertTrue(savedPlayerButton.waitForExistence(timeout: 3))
        savedPlayerButton.tap()

        XCTAssertTrue(app.navigationBars["player history"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["games"].exists)
        XCTAssertTrue(app.staticTexts["wins"].exists)
    }

    // MARK: - Test 13: Exhausted free games shows paywall

    func testFreeGamesExhaustedShowsPaywallWhenStartingNewGame() throws {
        relaunch(account: .exhausted)

        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        XCTAssertTrue(app.descendants(matching: .any)["paywall_main"].waitForExistence(timeout: 5))
        let action = app.buttons.matching(NSPredicate(format: "identifier IN %@", ["paywall_primary_button", "paywall_retry_button"])).firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["start_game_button"].exists)
        app.buttons["paywall_close_button"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["paywall_main"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["new_game_button"].isHittable)
    }

    // MARK: - Test 14: Pro unlock bypasses paywall

    func testUnlockedProDoesNotShowPaywallWhenStartingNewGame() throws {
        relaunch(account: .unlocked)

        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        tapGameTile("game_tile_whatsForDinner")
        fillPlayerNames(["ada", "ben"])
        app.buttons["start_game_button"].tap()

        XCTAssertTrue(app.buttons["end_game_button"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["paywall_main"].exists)
    }

    // MARK: - Test 16: Active games remain individually resumable

    func testActiveGamesListShowsEveryResumableGame() throws {
        navigateToGenericScoring(playerNames: ["alice", "bob"])
        app.buttons["scoring_home_button"].tap()
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))

        navigateToGenericScoring(playerNames: ["cara", "dan"])
        app.buttons["scoring_home_button"].tap()

        let activeList = app.descendants(matching: .any)["active_games_list"]
        XCTAssertTrue(activeList.waitForExistence(timeout: 3))
        // The games render as a swipeable carousel with the next card
        // peeking in from the right edge.
        XCTAssertTrue(app.descendants(matching: .any)["active_games_carousel"].waitForExistence(timeout: 3))

        let activeRows = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'active_game_'"))
        XCTAssertEqual(activeRows.count, 2)
        XCTAssertTrue(activeRows.element(boundBy: 0).exists)
        XCTAssertTrue(activeRows.element(boundBy: 1).exists)

        let firstGame = activeRows.element(boundBy: 0)
        XCTAssertTrue(firstGame.isHittable)
        firstGame.press(forDuration: 1)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'delete_active_game_'")).firstMatch.waitForExistence(timeout: 3))
        app.tap()
        firstGame.tap()

        XCTAssertTrue(app.buttons["submit_round_button"].waitForExistence(timeout: 3))
    }

    // MARK: - Test 17: Target score completes after a qualifying submitted round

    func testTargetScoreConfigurationCompletesGenericGame() throws {
        playQualifyingGenericRound(expectSaveFailure: false)
    }

    func testQualifyingGenericRoundSaveFailureRetriesOnceAndFinishes() throws {
        relaunch(arguments: ["-fail-first-round-save"])
        playQualifyingGenericRound(expectSaveFailure: true)
    }

    private func playQualifyingGenericRound(expectSaveFailure: Bool) {
        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        tapGameTile("game_tile_generic")
        fillPlayerNames(["alice", "bob"])
        app.buttons["start_game_button"].tap()

        let targetField = app.textFields["target_score_field"]
        XCTAssertTrue(targetField.waitForExistence(timeout: 2))
        targetField.tap()
        targetField.typeText("5")

        app.buttons["start_game_button"].tap()
        XCTAssertTrue(app.buttons["submit_round_button"].waitForExistence(timeout: 3))

        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 10))
        ScoreDeckUITestSupport.dismissDeckTutorialIfPresent(in: app)
        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("5", in: app)
        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("0", in: app)
        if expectSaveFailure {
            app.buttons["submit_round_button"].tap()
            let alert = app.alerts["couldn’t save round"]
            XCTAssertTrue(alert.waitForExistence(timeout: 5))
            XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].exists)
            XCTAssertFalse(app.staticTexts["winner_text"].exists)
            alert.buttons["try again"].tap()
        }
        if !expectSaveFailure { ScoreDeckUITestSupport.waitForDeckToClose(in: app) }

        XCTAssertTrue(app.staticTexts["winner_text"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["end_game_button"].exists)
    }

    // MARK: - Test 18: Saved roster deletion is explicit

    func testSavedRosterDeletionRequiresConfirmation() throws {
        completeGenericGame(playerNames: ["alice", "bob"])

        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        tapGameTile("game_tile_generic")
        app.buttons["roster_button"].tap()

        let deleteAlice = app.buttons["delete_roster_player_alice"]
        XCTAssertTrue(deleteAlice.waitForExistence(timeout: 3))
        deleteAlice.tap()

        let destructiveButton = app.buttons["delete alice"]
        XCTAssertTrue(destructiveButton.waitForExistence(timeout: 2))
        destructiveButton.tap()

        XCTAssertTrue(app.buttons["roster_player_alice"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["roster_player_bob"].exists)
    }

    // MARK: - Test 19: Generic scoring ignores the retired handwriting flag

    func testRapidDuplicateSubmitCreatesOnlyOneRound() throws {
        navigateToGenericScoring(playerNames: ["mina", "omar"])

        let submit = app.buttons["submit_round_button"]
        XCTAssertTrue(submit.waitForExistence(timeout: 3))
        submit.tap()
        submit.tap()

        completeOpenDeck(playerNames: ["mina", "omar"])

        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["round 3"].waitForExistence(timeout: 1))
        XCTAssertFalse(app.staticTexts["winner_text"].exists)
    }

    // MARK: - Test 20: deck requires every player's confirmed score (PC17-001)

    func testDeckRequiresEveryConfirmedScoreBeforeSubmitting() throws {
        navigateToGenericScoring(playerNames: ["mina", "omar"])

        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 10))
        ScoreDeckUITestSupport.dismissDeckTutorialIfPresent(in: app)

        app.buttons["deck_player_omar"].tap()
        XCTAssertTrue(ScoreDeckUITestSupport.playerPosition(2, of: 2, in: app).waitForExistence(timeout: 5))

        // Confirm a typed score for omar (the last card).
        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("7", in: app)

        // The deck must stay open and return to mina instead of submitting a
        // round that invents a zero for the skipped player.
        XCTAssertTrue(ScoreDeckUITestSupport.playerPosition(1, of: 2, in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].exists)

        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("3", in: app)
        ScoreDeckUITestSupport.waitForDeckToClose(in: app)
        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["winner_text"].exists)
    }

    // MARK: - Test 21: rapid Start taps create exactly one game (PC17-004)

    func testRapidStartTapsCreateExactlyOneGame() throws {
        let newGame = app.buttons["new_game_button"]
        XCTAssertTrue(newGame.waitForExistence(timeout: 3))
        ScoreDeckUITestSupport.tapButtonInSafeArea(newGame, in: app)
        tapGameTile("game_tile_generic")
        fillPlayerNames(["ada", "ben"])
        app.buttons["start_game_button"].tap()
        XCTAssertTrue(app.segmentedControls["win_condition_picker"].waitForExistence(timeout: 2))

        // Two activations inside the transition window must not create two
        // games or stack two scoring destinations.
        let configStart = app.buttons["start_game_button"]
        XCTAssertTrue(configStart.waitForExistence(timeout: 5))
        configStart.doubleTap()

        // Whichever screen the double activation lands on, exactly one game
        // must exist; the deck may have intercepted the second tap.
        XCTAssertTrue(
            app.buttons["submit_round_button"].waitForExistence(timeout: 10)
                || app.buttons["end_game_button"].waitForExistence(timeout: 5),
            "scoring screen did not appear after the double activation"
        )
        let deck = app.descendants(matching: .any)["round_entry_deck"]
        if deck.waitForExistence(timeout: 3) {
            let cancel = app.buttons["round_deck_cancel_button"]
            if cancel.waitForExistence(timeout: 3) {
                cancel.tap()
            }
        }
        XCTAssertTrue(app.buttons["scoring_home_button"].waitForExistence(timeout: 5))
        app.buttons["scoring_home_button"].tap()
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))

        let activeRows = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'active_game_'"))
        XCTAssertTrue(activeRows.element(boundBy: 0).waitForExistence(timeout: 3))
        XCTAssertEqual(activeRows.count, 1)
    }

    // MARK: - Test 22: a failed round save keeps the draft for retry (PC17-003)

    func testFailedRoundSaveKeepsDraftAndRetrySucceeds() throws {
        relaunch(arguments: ["-fail-first-round-save"])
        navigateToGenericScoring(playerNames: ["ada", "ben"])

        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 10))
        ScoreDeckUITestSupport.dismissDeckTutorialIfPresent(in: app)

        ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)
        ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)

        app.buttons["submit_round_button"].tap()
        // The first save fails: the deck must stay open with every confirmed
        // score, and Retry must succeed without re-entering anything.
        let alert = app.alerts["couldn’t save round"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["try again"].tap()
        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 5))
    }

    func testPhase10CancelledStageDraftDoesNotAdvanceOnNextSubmission() throws {
        navigateToScoring(gameTileID: "game_tile_phase10", playerNames: ["alice", "bob"])
        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 10))
        ScoreDeckUITestSupport.dismissDeckTutorialIfPresent(in: app)
        completeCurrentStageInDeck()
        app.buttons["round_deck_cancel_button"].tap()
        ScoreDeckUITestSupport.waitForDeckToClose(in: app)

        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.switches.matching(NSPredicate(format: "identifier BEGINSWITH 'stage_toggle_'")).firstMatch.value as? String, "0")
        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("7", in: app)
        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("3", in: app)
        ScoreDeckUITestSupport.waitForDeckToClose(in: app)
        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts.matching(identifier: "stage 0/10").count, 2)

        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 10))
        completeCurrentStageInDeck()
        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("2", in: app)
        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("0", in: app)
        ScoreDeckUITestSupport.waitForDeckToClose(in: app)
        XCTAssertTrue(app.staticTexts["round 3"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts.matching(identifier: "stage 1/10").count, 1)
        XCTAssertEqual(app.staticTexts.matching(identifier: "stage 0/10").count, 1)
    }

    func testPhase10FailedSaveRetainsStageDraftAndAdvancesOnceOnRetry() throws {
        relaunch(arguments: ["-fail-first-round-save"])
        navigateToScoring(gameTileID: "game_tile_phase10", playerNames: ["alice", "bob"])
        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 10))
        ScoreDeckUITestSupport.dismissDeckTutorialIfPresent(in: app)
        completeCurrentStageInDeck()
        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("7", in: app)
        ScoreDeckUITestSupport.typeScoreForCurrentPlayer("3", in: app)
        let alert = app.alerts["couldn’t save round"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["try again"].tap()
        ScoreDeckUITestSupport.waitForDeckToClose(in: app)
        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["round 3"].exists)
        XCTAssertEqual(app.staticTexts.matching(identifier: "stage 1/10").count, 1)
        XCTAssertEqual(app.staticTexts.matching(identifier: "stage 0/10").count, 1)
    }

    private func completeCurrentStageInDeck() {
        let toggle = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH 'stage_toggle_'")).firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        let control = toggle.switches.firstMatch
        XCTAssertTrue(control.exists)
        control.tap()
        XCTAssertEqual(toggle.value as? String, "1")
    }

    // MARK: - Helpers

    private func relaunch(account: UITestLaunch.Account = .unlocked, arguments: [String] = []) {
        app.terminate()
        app = XCUIApplication()
        UITestLaunch.launch(app, account: account, arguments: arguments)
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))
    }

    private func launchOnboarding() {
        app.terminate()
        app = XCUIApplication()
        UITestLaunch.launch(app, account: .unlocked, arguments: ["-reset-onboarding"])
    }

    private func assertOnboardingTitle(_ title: String) {
        let pageTitle = app.staticTexts["onboarding_page_title"]
        XCTAssertTrue(pageTitle.waitForExistence(timeout: 3))
        XCTAssertEqual(pageTitle.label, title)
    }

    private func navigateToGenericScoring(playerNames: [String]) {
        let newGame = app.buttons["new_game_button"]
        XCTAssertTrue(newGame.waitForExistence(timeout: 3))
        ScoreDeckUITestSupport.tapButtonInSafeArea(newGame, in: app)
        tapGameTile("game_tile_generic")
        fillPlayerNames(playerNames)
        app.buttons["start_game_button"].tap()
        XCTAssertTrue(app.segmentedControls["win_condition_picker"].waitForExistence(timeout: 1))
        app.buttons["start_game_button"].tap()
        XCTAssertTrue(app.buttons["end_game_button"].waitForExistence(timeout: 3))
    }

    private func navigateToScoring(gameTileID: String, playerNames: [String]) {
        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        tapGameTile(gameTileID)
        fillPlayerNames(playerNames)

        // Scoreboard and Ten Phases include a game config step before scoring.
        if gameTileID == "game_tile_generic" || gameTileID == "game_tile_phase10" {
            app.buttons["start_game_button"].tap()
            XCTAssertTrue(app.navigationBars["game settings"].waitForExistence(timeout: 2))
        }
        app.buttons["start_game_button"].tap()

        XCTAssertTrue(app.buttons["end_game_button"].waitForExistence(timeout: 3))
    }

    private func tapGameTile(_ identifier: String) {
        let tile = app.buttons[identifier]
        XCTAssertTrue(tile.waitForExistence(timeout: 3))
        ScoreDeckUITestSupport.tapButtonInSafeArea(tile, in: app)
    }

    private func fillPlayerNames(_ names: [String]) {
        for (index, name) in names.enumerated() {
            if index >= 2 {
                if app.keyboards.firstMatch.exists {
                    app.textFields["player_name_field_\(index - 1)"].typeText("\n")
                }
                ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["add_player_button"], in: app)
            }
            let fieldIdentifier = "player_name_field_\(index)"
            let field = app.textFields[fieldIdentifier]
            guard field.waitForExistence(timeout: 2) else {
                XCTFail("Missing \(fieldIdentifier). Current hierarchy:\n\(app.debugDescription)")
                return
            }
            tapTextFieldInSafeArea(field, identifier: fieldIdentifier)
            field.typeText(name)
        }
    }

    // MARK: - Screenshot tour

    func testScreenshotTour() throws {
        let directory = try screenshotDirectory()

        func snap(_ name: String) throws {
            try saveScreenshot(name, directory: directory)
        }

        launchOnboarding()
        XCTAssertTrue(app.staticTexts["onboarding_page_title"].waitForExistence(timeout: 3))
        try snap("01-onboarding-1")
        app.buttons["onboarding_primary_button"].tap()
        waitForOnboardingTitle("set up in seconds")
        try snap("02-onboarding-2")
        app.buttons["onboarding_primary_button"].tap()
        waitForOnboardingTitle("every night becomes history")
        try snap("03-onboarding-3")
        app.buttons["onboarding_primary_button"].tap()
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))
        try snap("04-home-empty")

        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        XCTAssertTrue(app.buttons["game_tile_generic"].waitForExistence(timeout: 2))
        try snap("05-game-picker")

        tapGameTile("game_tile_generic")
        fillPlayerNames(["mina", "omar", "jules"])
        try snap("06-player-setup")

        app.buttons["start_game_button"].tap()
        XCTAssertTrue(app.segmentedControls["win_condition_picker"].waitForExistence(timeout: 2))
        try snap("07-game-config")

        app.buttons["start_game_button"].tap()
        XCTAssertTrue(app.buttons["end_game_button"].waitForExistence(timeout: 3))
        try snap("08-scoring-initial")

        // Open the deck
        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 3))
        try snap("09-scoring-deck-mina")

        // Dismiss tutorial if shown
        if app.buttons["got it"].waitForExistence(timeout: 1) {
            app.buttons["got it"].tap()
        }

        // Mina: draw a zero and recognize so the confirmation card is real
        // (a blank canvas now shows the inline no-ink hint instead).
        ScoreDeckUITestSupport.drawEllipseZero(in: app)
        app.buttons["recognize_score_button"].tap()
        let confirmation = ScoreDeckUITestSupport.acceptButton(in: app)
        if confirmation.waitForExistence(timeout: 15) {
            try snap("09-scoring-confirm-mina")
            confirmation.tap()
        } else if ScoreDeckUITestSupport.rejectionCard(in: app).exists {
            ScoreDeckUITestSupport.useManualValue("0", in: app)
        } else {
            ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)
        }
        XCTAssertTrue(ScoreDeckUITestSupport.playerPosition(2, of: 3, in: app).waitForExistence(timeout: 5))
        try snap("09-scoring-deck-omar")

        // Omar and Jules — same flow; accepting Jules submits the round.
        ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)
        XCTAssertTrue(ScoreDeckUITestSupport.playerPosition(3, of: 3, in: app).waitForExistence(timeout: 5))
        try snap("09-scoring-deck-jules")
        ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)
        ScoreDeckUITestSupport.waitForDeckToClose(in: app)
        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 5))

        try snap("09-scoring-round2")

        app.buttons["end_game_button"].tap()
        if app.alerts.buttons["end game"].waitForExistence(timeout: 2) {
            app.alerts.buttons["end game"].tap()
        }
        XCTAssertTrue(app.staticTexts["winner_text"].waitForExistence(timeout: 5))
        try snap("10-game-over")

        if app.buttons["home_button"].waitForExistence(timeout: 2) {
            app.buttons["home_button"].tap()
        } else if app.buttons["Home"].waitForExistence(timeout: 2) {
            app.buttons["Home"].tap()
        }
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))
        try snap("11-home-with-history")

        openSettings()
        if app.buttons["theme_dark_button"].waitForExistence(timeout: 3) {
            app.buttons["theme_dark_button"].tap()
            app.navigationBars.buttons.firstMatch.tap()
            waitUntilHittable(app.buttons["new_game_button"])
            try snap("12-home-theme-toggled")
            openSettings()
            app.buttons["theme_system_button"].tap()
            app.navigationBars.buttons.firstMatch.tap()
        }

        relaunch(account: .exhausted)
        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["new_game_button"], in: app)
        XCTAssertTrue(app.descendants(matching: .any)["paywall_main"].waitForExistence(timeout: 5))
        try snap("13-paywall")

        relaunch(arguments: ["-force-review-ask"])
        navigateToGenericScoring(playerNames: ["ada", "ben"])
        completeRound(playerNames: ["ada", "ben"])
        app.buttons["end_game_button"].tap()
        if app.alerts.buttons["end game"].waitForExistence(timeout: 2) {
            app.alerts.buttons["end game"].tap()
        }
        XCTAssertTrue(app.staticTexts["winner_text"].waitForExistence(timeout: 3))
        try snap("14-review-eligible-game-over")
    }

    func testScreenshotTourExtended() throws {
        let directory = try screenshotDirectory()
        relaunch(account: .unlocked)
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))

        func snap(_ name: String) throws {
            try saveScreenshot(name, directory: directory)
        }

        func dismissToolSheet(named title: String) {
            let sheetNavigationBar = app.navigationBars[title]
            let headline = app.descendants(matching: .any).matching(identifier: "home_tool_title").firstMatch
            XCTAssertTrue(headline.waitForExistence(timeout: 3))
            XCTAssertEqual(headline.label, title)
            let islandDone = app.buttons["home_tool_done_button"]
            let done = islandDone.exists ? islandDone : sheetNavigationBar.buttons.matching(NSPredicate(format: "label ==[c] 'done'")).firstMatch
            XCTAssertTrue(done.waitForExistence(timeout: 3))
            XCTAssertTrue(done.isHittable)
            done.tap()
            XCTAssertTrue(headline.waitForNonExistence(timeout: 5))
            XCTAssertFalse(done.exists)
        }

        func assertHome() {
            XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))
            XCTAssertFalse(app.navigationBars["timer"].exists)
            XCTAssertFalse(app.navigationBars["dice"].exists)
            XCTAssertFalse(app.navigationBars["starter"].exists)
            XCTAssertFalse(app.navigationBars["undo"].exists)
        }

        // Tool sheets from Home
        let timerTool = app.buttons["open game timer"]
        XCTAssertTrue(timerTool.waitForExistence(timeout: 3))
        ScoreDeckUITestSupport.tapButtonInSafeArea(timerTool, in: app)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "home_tool_title").firstMatch.waitForExistence(timeout: 5))
        try snap("15-tool-timer")
        dismissToolSheet(named: "timer")
        assertHome()

        ScoreDeckUITestSupport.tapButtonInSafeArea(app.buttons["roll dice"], in: app)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "home_tool_title").firstMatch.waitForExistence(timeout: 5))
        try snap("16-tool-dice")
        dismissToolSheet(named: "dice")
        assertHome()

        app.buttons["home_options_button"].tap()
        app.buttons["pick a starter"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "home_tool_title").firstMatch.waitForExistence(timeout: 5))
        try snap("17-tool-starter")
        dismissToolSheet(named: "starter")
        assertHome()

        app.buttons["home_options_button"].tap()
        app.buttons["undo a round"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "home_tool_title").firstMatch.waitForExistence(timeout: 5))
        try snap("18-tool-undo")
        dismissToolSheet(named: "undo")
        assertHome()

        // Complete a game, snapping the end-game confirmation on the way
        navigateToGenericScoring(playerNames: ["taylor", "morgan"])
        completeRound(playerNames: ["ada", "ben"])
        app.buttons["end_game_button"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 2))
        try snap("19-end-game-confirm")
        app.alerts.buttons["end game"].tap()
        XCTAssertTrue(app.staticTexts["winner_text"].waitForExistence(timeout: 5))
        app.swipeUp()
        XCTAssertTrue(app.buttons["home_button"].waitForExistence(timeout: 3))
        app.buttons["home_button"].tap()
        XCTAssertTrue(app.buttons["new_game_button"].waitForExistence(timeout: 3))

        // Game history + detail
        app.buttons["tab_history"].tap()
        waitUntilHittable(app.descendants(matching: .any)["history_card_0"])
        try snap("20-game-history")

        let firstCard = app.descendants(matching: .any)["history_card_0"]
        if !firstCard.exists || !firstCard.isHittable { app.swipeUp() }
        XCTAssertTrue(firstCard.waitForExistence(timeout: 3))
        firstCard.tap()
        XCTAssertTrue(app.descendants(matching: .any)["game_detail_view"].waitForExistence(timeout: 5))
        try snap("21-game-detail")
        app.navigationBars.buttons.firstMatch.tap()
        waitUntilHittable(app.buttons["tab_stats"])

        // Head to head
        app.buttons["tab_stats"].tap()
        let h2h = app.buttons["head_to_head_button"]
        for _ in 0..<4 where !h2h.isHittable { app.swipeUp() }
        XCTAssertTrue(h2h.waitForExistence(timeout: 3))
        // A tap that lands while the scroll view is still decelerating only stops the scroll.
        sleep(1)
        h2h.tap()
        if !app.navigationBars["head to head"].waitForExistence(timeout: 2) { h2h.tap() }
        XCTAssertTrue(app.navigationBars["head to head"].waitForExistence(timeout: 3))
        app.buttons["player one, select a player"].tap()
        app.buttons["taylor"].tap()
        app.buttons["player two, select a player"].tap()
        app.buttons["morgan"].tap()
        XCTAssertTrue(app.staticTexts["1 game together"].waitForExistence(timeout: 2))
        try snap("22-head-to-head")
        app.navigationBars.buttons.firstMatch.tap()
        waitUntilHittable(app.buttons["add_new_player_button"])

        // Player stats
        let playerStats = app.buttons["saved_player_taylor"]
        if !playerStats.waitForExistence(timeout: 1) { app.swipeUp() }
        XCTAssertTrue(playerStats.waitForExistence(timeout: 3))
        playerStats.tap()
        XCTAssertTrue(app.navigationBars["player history"].waitForExistence(timeout: 3))
        waitUntilHittable(app.navigationBars["player history"])
        try snap("23-player-stats")
        app.navigationBars.buttons.firstMatch.tap()
        waitUntilHittable(app.buttons["tab_home"])

        // Dark mode: the tour starts in forced light, so select dark in More.
        openSettings()
        let darkTheme = app.buttons["theme_dark_button"]
        XCTAssertTrue(darkTheme.waitForExistence(timeout: 3))
        darkTheme.tap()
        app.navigationBars.buttons.firstMatch.tap()
        waitUntilHittable(app.buttons["new_game_button"])
        try snap("24-home-dark")

        navigateToGenericScoring(playerNames: ["ada", "ben"])
        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 3))
        ScoreDeckUITestSupport.dismissDeckTutorialIfPresent(in: app)
        ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)
        ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)
        ScoreDeckUITestSupport.waitForDeckToClose(in: app)
        XCTAssertTrue(app.staticTexts["round 2"].waitForExistence(timeout: 5))
        try snap("25-scoring-dark")

        app.buttons["end_game_button"].tap()
        if app.alerts.buttons["end game"].waitForExistence(timeout: 2) {
            app.alerts.buttons["end game"].tap()
        }
        XCTAssertTrue(app.staticTexts["winner_text"].waitForExistence(timeout: 5))
        try snap("26-game-over-dark")

        // Restore theme to system.
        app.swipeUp()
        if app.buttons["home_button"].waitForExistence(timeout: 3) {
            app.buttons["home_button"].tap()
        }
        openSettings()
        if app.buttons["theme_system_button"].waitForExistence(timeout: 3) {
            app.buttons["theme_system_button"].tap()
        }
    }

    private func openSettings() {
        if !app.buttons["home_options_button"].exists, app.buttons["tab_home"].exists {
            app.buttons["tab_home"].tap()
        }
        XCTAssertTrue(app.buttons["home_options_button"].waitForExistence(timeout: 5))
        app.buttons["home_options_button"].tap()
        XCTAssertTrue(app.buttons["legal_support_button"].waitForExistence(timeout: 3))
        app.buttons["legal_support_button"].tap()
    }

    private func screenshotDirectory() throws -> URL {
        let root = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] ?? NSTemporaryDirectory()
        let directory = URL(fileURLWithPath: root).appendingPathComponent("PipCount-\(name)-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let attachment = XCTAttachment(string: directory.path)
        attachment.name = "Screenshot directory"
        attachment.lifetime = .keepAlways
        add(attachment)
        return directory
    }

    private func saveScreenshot(_ name: String, directory: URL) throws {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        try screenshot.pngRepresentation.write(to: directory.appendingPathComponent("\(name).png"), options: .atomic)
    }

    private func waitForOnboardingTitle(_ title: String) {
        let predicate = NSPredicate(format: "exists == true AND label == %@", title)
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: app.staticTexts["onboarding_page_title"])], timeout: 5), .completed)
    }

    private func waitUntilHittable(_ element: XCUIElement) {
        let predicate = NSPredicate(format: "exists == true AND hittable == true")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: 5), .completed)
    }

    private func replaceText(in field: XCUIElement, with text: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 1))
        field.tap()
        field.press(forDuration: 1.0)

        if app.menuItems["Select All"].waitForExistence(timeout: 1) {
            app.menuItems["Select All"].tap()
        } else {
            field.tap(withNumberOfTaps: 3, numberOfTouches: 1)
        }

        field.typeText(text)
    }

    private func waitForTextField(_ identifier: String, toEqual value: String, timeout: TimeInterval = 2) -> Bool {
        let field = app.textFields[identifier]
        guard field.waitForExistence(timeout: timeout) else { return false }

        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if field.value as? String == value {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }

        return field.value as? String == value
    }

    private func waitForTextFields(_ identifiers: [String], toContain expectedValues: Set<String>, timeout: TimeInterval = 2) -> Bool {
        let fields = identifiers.map { app.textFields[$0] }
        guard fields.allSatisfy({ $0.waitForExistence(timeout: timeout) }) else { return false }

        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            let values = Set(fields.compactMap { $0.value as? String })
            if expectedValues.isSubset(of: values) {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }

        return expectedValues.isSubset(of: Set(fields.compactMap { $0.value as? String }))
    }

    private func tapTextFieldInSafeArea(_ element: XCUIElement, identifier: String) {
        let appFrame = app.frame
        let safeTop: CGFloat = 120

        for _ in 0..<6 {
            let keyboard = app.keyboards.firstMatch
            let safeBottom = keyboard.exists ? keyboard.frame.minY - 12 : appFrame.height - 120
            let frame = element.frame
            let visibleTop = max(frame.minY, safeTop)
            let visibleBottom = min(frame.maxY, safeBottom)

            if visibleBottom - visibleTop >= 44 {
                let point = CGPoint(x: frame.midX, y: (visibleTop + visibleBottom) / 2)
                let normalizedPoint = CGVector(
                    dx: (point.x - appFrame.minX) / appFrame.width,
                    dy: (point.y - appFrame.minY) / appFrame.height
                )
                app.coordinate(withNormalizedOffset: normalizedPoint).tap()
                return
            }

            if frame.maxY <= safeTop + 44 {
                app.swipeDown(velocity: .fast)
            } else {
                app.swipeUp(velocity: .fast)
            }
        }

        XCTFail("Text field never exposed a safe 44-point focus area: \(identifier)")
    }

    private func waitForHittable(_ element: XCUIElement, timeout: TimeInterval = 3) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if element.isHittable { return true }
            usleep(100_000)
        }
        return element.isHittable
    }

    private func scrollToHittable(_ element: XCUIElement, maxSwipes: Int = 5) -> Bool {
        for _ in 0..<maxSwipes {
            if element.exists && element.isHittable {
                return true
            }
            app.swipeUp(velocity: .fast)
        }
        return element.exists && element.isHittable
    }

    private func completeOpenDeck(playerNames: [String]) {
        XCTAssertTrue(app.descendants(matching: .any)["round_entry_deck"].waitForExistence(timeout: 10))
        if app.buttons["got it"].waitForExistence(timeout: 3) { app.buttons["got it"].tap() }
        else if app.buttons["skip"].waitForExistence(timeout: 1) { app.buttons["skip"].tap() }

        // A blank canvas no longer yields a phantom zero to accept; the
        // recognizer answers with the inline no-ink hint. Draw a zero on each
        // card and commit it, falling back to manual entry when the ink is
        // rejected.
        for _ in playerNames {
            ScoreDeckUITestSupport.commitZeroForCurrentPlayer(in: app)
        }

        // The deck dismisses with a short exit animation; wait until it is
        // fully closed before interacting with the scoring screen beneath.
        ScoreDeckUITestSupport.waitForDeckToClose(in: app)
    }

    private func completeRound(playerNames: [String], gameType: String = "generic") {
        if !app.staticTexts["inline_round_heading"].exists { app.buttons["submit_round_button"].tap() }
        // Every game opens the handwriting deck for a round now. The typed
        // fallback inside the deck keeps the round completable without ink.
        completeOpenDeck(playerNames: playerNames)
    }

    private func completeGenericGame(playerNames: [String]) {
        navigateToGenericScoring(playerNames: playerNames)
        completeRound(playerNames: playerNames)
        endGameViaAlert()
        let homeButton = app.buttons["home_button"]
        XCTAssertTrue(homeButton.waitForExistence(timeout: 5))
        homeButton.tap()
    }

    /// Taps End Game and confirms the system alert, retrying once if the
    /// deck's exit animation races the tap (a late submit can re-open the
    /// deck over the scoring screen).
    private func endGameViaAlert() {
        let confirm = app.alerts.buttons["end game"]
        for _ in 0..<3 {
            guard !confirm.waitForExistence(timeout: 2) else {
                confirm.tap()
                if confirm.waitForExistence(timeout: 1) { continue }
                return
            }
            // Alert not up yet: either the tap was swallowed by a transition
            // or the deck re-opened. Dismiss it if present, then retry.
            if app.buttons["round_deck_cancel_button"].exists {
                app.buttons["round_deck_cancel_button"].tap()
            }
            _ = app.buttons["end_game_button"].waitForExistence(timeout: 3)
            app.buttons["end_game_button"].tap()
        }
        XCTFail("End Game confirmation never appeared")
    }
}
