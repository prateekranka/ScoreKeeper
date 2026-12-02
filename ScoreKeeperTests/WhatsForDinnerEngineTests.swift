import XCTest
@testable import ScoreKeeper

final class WhatsForDinnerEngineTests: XCTestCase {
    private let engine = WhatsForDinnerEngine()
    private let ada = UUID()
    private let ben = UUID()
    private let cal = UUID()

    // MARK: Meal Reveal

    func testCallerWithStrictlyLowestHandScoresZeroAndOthersKeepLeftoverCards() {
        let scores = [ada: 3, ben: 5, cal: 8]

        let adjusted = WhatsForDinnerEngine.applyingMealReveal(callerID: ada, to: scores)

        XCTAssertEqual(adjusted[ada], 0)
        XCTAssertEqual(adjusted[ben], 5)
        XCTAssertEqual(adjusted[cal], 8)
    }

    func testCallerTiedForLowestTakesPenaltyOnTopOfHand() {
        let scores = [ada: 5, ben: 5, cal: 9]

        let adjusted = WhatsForDinnerEngine.applyingMealReveal(callerID: ada, to: scores)

        XCTAssertEqual(adjusted[ada], 5 + WhatsForDinnerEngine.mealRevealPenalty)
        XCTAssertEqual(adjusted[ada], 15)
        XCTAssertEqual(adjusted[ben], 5)
        XCTAssertEqual(adjusted[cal], 9)
    }

    func testCallerBeatenByAnotherPlayerTakesPenaltyOnTopOfHand() {
        let scores = [ada: 7, ben: 4, cal: 12]

        let adjusted = WhatsForDinnerEngine.applyingMealReveal(callerID: ada, to: scores)

        XCTAssertEqual(adjusted[ada], 17)
        XCTAssertEqual(adjusted[ben], 4)
        XCTAssertEqual(adjusted[cal], 12)
    }

    func testCallerWithZeroHandAndOthersAboveZeroScoresZero() {
        let adjusted = WhatsForDinnerEngine.applyingMealReveal(callerID: ada, to: [ada: 0, ben: 1])

        XCTAssertEqual(adjusted, [ada: 0, ben: 1])
    }

    func testNoCallerLeavesEveryScoreUnchanged() {
        let scores = [ada: 3, ben: 5]

        XCTAssertEqual(WhatsForDinnerEngine.applyingMealReveal(callerID: nil, to: scores), scores)
    }

    func testCallerWithoutAnEnteredScoreLeavesEveryScoreUnchanged() {
        let scores = [ada: 3, ben: 5]

        XCTAssertEqual(WhatsForDinnerEngine.applyingMealReveal(callerID: cal, to: scores), scores)
    }

    // MARK: Stop point

    func testGameIsNotOverBeforeAnyRound() {
        let session = makeSession(targetScore: 50)

        XCTAssertFalse(engine.isGameOver(session: session))
    }

    func testGameContinuesWhileEveryoneIsBelowStopPoint() {
        let session = makeSession(targetScore: 50)
        appendRound(to: session, scores: [20, 30, 49])

        XCTAssertFalse(engine.isGameOver(session: session))
    }

    func testReachingStopPointOfFiftyEndsGameAndCrownsLowestTotal() {
        let session = makeSession(targetScore: 50)
        appendRound(to: session, scores: [20, 10, 30])
        appendRound(to: session, scores: [15, 25, 20])

        // Totals: ada 35, ben 35, cal 50. Cal reaches the stop point exactly.
        XCTAssertTrue(engine.isGameOver(session: session))
        XCTAssertEqual(Set(engine.winners(session: session)), Set([playerID(session, 0), playerID(session, 1)]))
    }

    func testPassingStopPointOfOneHundredEndsGameAndCrownsLowestTotal() {
        let session = makeSession(targetScore: 100)
        appendRound(to: session, scores: [40, 12, 55])
        appendRound(to: session, scores: [35, 20, 60])

        // Totals: ada 75, ben 32, cal 115.
        XCTAssertTrue(engine.isGameOver(session: session))
        XCTAssertEqual(engine.winners(session: session), [playerID(session, 1)])
    }

    func testManualGameWithoutStopPointNeverEndsByItself() {
        let session = makeSession(targetScore: nil)
        appendRound(to: session, scores: [500, 0, 250])

        XCTAssertFalse(engine.isGameOver(session: session))

        session.isComplete = true
        XCTAssertTrue(engine.isGameOver(session: session))
    }

    func testMealRevealPenaltyCanPushCallerOverStopPoint() {
        let session = makeSession(targetScore: 50)
        appendRound(to: session, scores: [40, 10, 20])

        let players = session.playersInSeatOrder
        let entered = [players[0].id: 5, players[1].id: 5, players[2].id: 9]
        let adjusted = WhatsForDinnerEngine.applyingMealReveal(callerID: players[0].id, to: entered)
        appendRound(to: session, scores: players.map { adjusted[$0.id] ?? 0 })

        // Ada tied Ben, so Ada takes 5 + 10 = 15 for a total of 55.
        XCTAssertTrue(engine.isGameOver(session: session))
        XCTAssertEqual(engine.winners(session: session), [players[1].id])
    }

    func testDinnerNeedsTheGameSettingsStep() {
        XCTAssertTrue(engine.requiresConfiguration)
        XCTAssertTrue(GameEngineFactory.engine(for: .whatsForDinner).requiresConfiguration)
    }

    // MARK: Helpers

    private func makeSession(targetScore: Int?) -> GameSession {
        EngineTestSupport.makeSession(gameType: .whatsForDinner, names: ["ada", "ben", "cal"], targetScore: targetScore)
    }

    private func appendRound(to session: GameSession, scores: [Int]) {
        EngineTestSupport.appendRound(to: session, scores: scores)
    }

    private func playerID(_ session: GameSession, _ seat: Int) -> UUID {
        session.playersInSeatOrder[seat].id
    }
}
