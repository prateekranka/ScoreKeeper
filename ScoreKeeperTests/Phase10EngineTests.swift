import XCTest
@testable import ScoreKeeper

final class Phase10EngineTests: XCTestCase {
    private let engine = Phase10Engine()

    // MARK: 10-round speed variant (phase10SkipOnFail == true)

    func testSpeedVariantIsNotOverAfterNineRounds() {
        let session = makeSession(speed: true)
        playSpeedRounds(9, in: session)

        XCTAssertFalse(engine.isGameOver(session: session))
    }

    func testSpeedVariantEndsAfterExactlyTenRoundsAndLowestScoreWins() {
        let session = makeSession(speed: true)
        // Ada 5 per round = 50, Ben 3 per round = 30, Cal 8 per round = 80.
        playSpeedRounds(10, in: session, scores: [5, 3, 8])

        XCTAssertEqual(session.rounds.count, 10)
        XCTAssertTrue(engine.isGameOver(session: session))
        XCTAssertEqual(engine.winners(session: session), [playerID(session, 1)])
        XCTAssertEqual(engine.rankedPlayers(session: session).map(\.name), ["ben", "ada", "cal"])
    }

    func testSpeedVariantEndsAtRoundTenEvenWhenStagesWereNotRecorded() {
        let session = makeSession(speed: true)
        for _ in 1...10 {
            EngineTestSupport.appendPhaseRound(to: session, phases: [0, 0, 0], scores: [4, 6, 2])
        }

        XCTAssertTrue(engine.isGameOver(session: session))
        XCTAssertEqual(engine.winners(session: session), [playerID(session, 2)])
    }

    func testSpeedVariantSharesTheWinOnTiedLowestScore() {
        let session = makeSession(speed: true)
        playSpeedRounds(10, in: session, scores: [2, 2, 9])

        XCTAssertTrue(engine.isGameOver(session: session))
        XCTAssertEqual(Set(engine.winners(session: session)), Set([playerID(session, 0), playerID(session, 1)]))
    }

    func testSpeedVariantExplainsLowestScoreRule() {
        let session = makeSession(speed: true)

        XCTAssertEqual(engine.rankingExplanation(session: session), "10 rounds · lowest score wins")
    }

    // MARK: Official rules (phase10SkipOnFail == false)

    func testOfficialRulesKeepGoingPastTenRoundsWhenNobodyFinishesStageTen() {
        let session = makeSession(speed: false)
        // Everyone fails a stage on every third round, so after 12 rounds the
        // leader has completed stage 8 only.
        var completed = [0, 0, 0]
        for round in 1...12 {
            if round % 3 != 0 { completed = completed.map { $0 + 1 } }
            EngineTestSupport.appendPhaseRound(to: session, phases: completed, scores: [5, 5, 5])
        }

        XCTAssertEqual(session.rounds.count, 12)
        XCTAssertEqual(completed, [8, 8, 8])
        XCTAssertFalse(engine.isGameOver(session: session))
    }

    func testOfficialRulesEndWhenFirstPlayerCompletesStageTenAfterRoundTen() {
        let session = makeSession(speed: false)
        // Ada fails twice, so she finishes stage 10 on round 12.
        for round in 1...12 {
            let adaCompleted = max(0, round - 2)
            let benCompleted = max(0, round - 4)
            EngineTestSupport.appendPhaseRound(
                to: session,
                phases: [adaCompleted, benCompleted, 0],
                scores: [10, 5, 1]
            )
            if round == 11 {
                XCTAssertFalse(engine.isGameOver(session: session), "nobody has stage 10 after round 11")
            }
        }

        XCTAssertTrue(engine.isGameOver(session: session))
        // Ada has the highest total (120) but is the only player to finish stage 10.
        XCTAssertEqual(engine.winners(session: session), [playerID(session, 0)])
    }

    func testOfficialRulesBreakStageTenTieWithLowestScore() {
        let session = makeSession(speed: false)
        for round in 1...10 {
            EngineTestSupport.appendPhaseRound(to: session, phases: [round, round, round - 1], scores: [9, 4, 0])
        }

        // Ada and Ben both finish stage 10; Ben has fewer points (40 vs 90).
        // Cal has 0 points but only reached stage 9.
        XCTAssertTrue(engine.isGameOver(session: session))
        XCTAssertEqual(engine.winners(session: session), [playerID(session, 1)])
        XCTAssertEqual(engine.rankedPlayers(session: session).map(\.name), ["ben", "ada", "cal"])
    }

    func testOfficialRulesExplainStagesFirst() {
        let session = makeSession(speed: false)

        XCTAssertEqual(engine.rankingExplanation(session: session), "most stages wins. ties go to the fewest points")
    }

    func testTenPhasesNeedsTheGameSettingsStep() {
        XCTAssertTrue(engine.requiresConfiguration)
        XCTAssertTrue(GameEngineFactory.engine(for: .phase10).requiresConfiguration)
    }

    // MARK: Helpers

    private func makeSession(speed: Bool) -> GameSession {
        EngineTestSupport.makeSession(gameType: .phase10, names: ["ada", "ben", "cal"], phase10SkipOnFail: speed)
    }

    /// Mirrors Phase10ScoringView in the speed variant: every player moves to
    /// the next stage each round, whatever they laid down.
    private func playSpeedRounds(_ count: Int, in session: GameSession, scores: [Int] = [5, 5, 5]) {
        for _ in 0..<count {
            let stage = session.rounds.count + 1
            EngineTestSupport.appendPhaseRound(to: session, phases: Array(repeating: stage, count: scores.count), scores: scores)
        }
    }

    private func playerID(_ session: GameSession, _ seat: Int) -> UUID {
        session.playersInSeatOrder[seat].id
    }
}
