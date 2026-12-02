import Foundation
@testable import ScoreKeeper

/// Builds unsaved game sessions for engine tests. Players sit in the order
/// given, so `players[0]` is seat 1.
enum EngineTestSupport {
    static func makeSession(
        gameType: GameType,
        names: [String],
        targetScore: Int? = nil,
        phase10SkipOnFail: Bool = false
    ) -> GameSession {
        let session = GameSession(gameType: gameType)
        session.targetScore = targetScore
        session.phase10SkipOnFail = phase10SkipOnFail
        session.players = names.enumerated().map { index, name in
            let player = Player(name: name, colorIndex: index)
            player.session = session
            return player
        }
        return session
    }

    static func appendRound(to session: GameSession, scores: [Int]) {
        let players = session.playersInSeatOrder
        precondition(players.count == scores.count, "one score per player")
        let round = Round(roundNumber: session.currentRoundNumber)
        round.session = session
        round.entries = zip(players, scores).map { player, points in
            let entry = ScoreEntry(playerID: player.id, points: points)
            entry.round = round
            return entry
        }
        session.rounds.append(round)
    }

    /// Appends one Ten Phases round. `phases` is the stage each player has
    /// completed after this round (0 means no stage completed this round).
    static func appendPhaseRound(to session: GameSession, phases: [Int], scores: [Int]) {
        let players = session.playersInSeatOrder
        precondition(players.count == phases.count && players.count == scores.count, "one value per player")
        let round = Round(roundNumber: session.currentRoundNumber)
        round.session = session
        round.entries = players.indices.map { index in
            let entry = ScoreEntry(playerID: players[index].id, points: scores[index])
            entry.phase10Metadata = Phase10Metadata(phaseCompleted: phases[index], leftoverPoints: scores[index])
            entry.round = round
            return entry
        }
        session.rounds.append(round)
    }
}
