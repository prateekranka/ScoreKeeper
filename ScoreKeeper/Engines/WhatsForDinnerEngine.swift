import Foundation

struct WhatsForDinnerEngine: GameEngine {
    let gameType: GameType = .whatsForDinner
    let requiresConfiguration = true

    static let defaultTargetScore = 100
    static let mealRevealPenalty = 10

    func totalScore(for entries: [ScoreEntry]) -> Int {
        entries.reduce(0) { $0 + $1.points }
    }

    func isGameOver(session: GameSession) -> Bool {
        guard !session.isComplete else { return true }
        guard let targetScore = session.targetScore, targetScore > 0 else { return false }
        guard !session.rounds.isEmpty else { return false }

        return session.players.contains { player in
            player.totalScore(in: session) >= targetScore
        }
    }

    func winners(session: GameSession) -> [UUID] {
        // Lowest total score wins
        let playerScores = session.playersInSeatOrder.map { player in
            (player.id, player.totalScore(in: session))
        }

        guard !playerScores.isEmpty else { return [] }
        guard playerScores.contains(where: { $0.1 != 0 }) else { return [] }

        let lowestScore = playerScores.map(\.1).min() ?? 0
        return playerScores.filter { $0.1 == lowestScore }.map(\.0)
    }

    /// Applies the Meal Reveal rule to a round's entered leftover card totals:
    /// - If the caller has the strictly lowest hand total, the caller scores 0
    ///   while every other player scores the cards they have left.
    /// - If any other player ties or beats the caller's hand total, the caller
    ///   takes a +10 penalty on top of their hand while everyone else scores
    ///   their leftover cards.
    static func applyingMealReveal(callerID: UUID?, to scores: [UUID: Int]) -> [UUID: Int] {
        guard let callerID, let callerPoints = scores[callerID] else { return scores }
        let otherScores = scores.filter { $0.key != callerID }.values
        guard !otherScores.isEmpty else { return scores }

        var adjusted = scores
        let isStrictlyLowest = otherScores.allSatisfy { $0 > callerPoints }
        adjusted[callerID] = isStrictlyLowest ? 0 : callerPoints + mealRevealPenalty
        return adjusted
    }
}
