import SwiftUI
import SwiftData

struct WhatsForDinnerScoringView: View {
    @Bindable var session: GameSession
    let showResult: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var callerID: UUID?
    @State private var scoreHapticTrigger = 0
    @State private var showDeck = false
    private let engine = WhatsForDinnerEngine()

    private var roundSubtitle: String {
        if let target = session.targetScore, target > 0 {
            return "stop at \(target) · lowest total wins"
        }
        return "lowest total wins"
    }

    var body: some View {
        ScoringScreenLayout(
            session: session,
            engine: engine,
            actionTitle: "score round",
            actionSystemImage: "pencil.line",
            showsScoreboardHeader: false,
            headerStyle: .compact,
            action: { showDeck = true }
        ) {
            // Keep the totals in the content scroll area so the caller choices
            // remain reachable beneath the fixed header and scoring actions.
            ScoreboardHeader(session: session, engine: engine)

            RoundBanner(
                icon: GameType.whatsForDinner.icon,
                gameType: .whatsForDinner,
                title: "round \(session.currentRoundNumber)",
                subtitle: roundSubtitle
            )
            mealRevealSection
        } footer: {
            RoundHistoryStrip(session: session)
        }
        .fullScreenCover(isPresented: $showDeck) {
            RoundEntryDeckView(
                session: session,
                onSubmit: { roundScores in
                    submitRound(using: roundScores)
                },
                onCancel: { showDeck = false }
            )
        }
        .sensoryFeedback(.impact, trigger: scoreHapticTrigger)
    }

    private var mealRevealSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            AppSectionHeader(title: "meal reveal", systemImage: "person.crop.circle.badge.checkmark")

            Text("strictly lowest caller scores 0 · tied or beaten adds +\(WhatsForDinnerEngine.mealRevealPenalty) · others score leftover cards")
                .font(PipFont.font(.caption))
                .foregroundStyle(PipColor.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppTheme.spacingSmall) {
                    ForEach(session.playersInSeatOrder, id: \.id) { player in
                        let isCaller = callerID == player.id
                        Button {
                            withAnimation(reduceMotion ? AppMotion.fade : AppMotion.state) {
                                callerID = isCaller ? nil : player.id
                            }
                        } label: {
                            VStack(spacing: AppTheme.spacing4) {
                                PlayerBadge(
                                    name: player.name,
                                    colorIndex: player.colorIndex,
                                    size: .small,
                                    showName: true
                                )

                                Image(systemName: isCaller ? "checkmark.circle.fill" : "circle")
                                    .font(AppFonts.label)
                                    .foregroundStyle(PipColor.accentPrimary)
                                    .accessibilityHidden(true)
                            }
                            .padding(AppTheme.spacingSmall)
                            .background(
                                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall)
                                    .fill(isCaller ?
                                          PlayerColors.lightColor(for: player.colorIndex) : .clear)
                            )
                        }
                        .buttonStyle(PressableButtonStyle())
                        .accessibilityAddTraits(isCaller ? .isSelected : [])
                        .accessibilityIdentifier("meal_reveal_\(player.name)")
                        .accessibilityLabel("\(player.name) called Meal Reveal")
                    }
                }
            }
        }
        .padding(AppTheme.spacingMedium)
        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge)
    }

    /// Returns nil after a successful save (the deck then dismisses); returns
    /// a user-facing message when the round cannot be saved, so the deck can
    /// stay open with the confirmed scores intact (PC17-003).
    private func submitRound(using roundScores: [UUID: Int]) -> String? {
        guard !session.isComplete else { return "this game is already complete" }
        // The save boundary rejects incomplete dictionaries; it never
        // substitutes zero for a player who did not confirm a score.
        guard session.players.allSatisfy({ roundScores[$0.id] != nil }) else {
            return "every player needs a confirmed score before this round can save"
        }

        let adjustedScores = WhatsForDinnerEngine.applyingMealReveal(callerID: callerID, to: roundScores)

        let round = Round(roundNumber: session.currentRoundNumber)
        round.session = session

        for player in session.players {
            guard let points = adjustedScores[player.id] else {
                return "every player needs a confirmed score before this round can save"
            }
            let entry = ScoreEntry(playerID: player.id, points: points)
            entry.round = round
            round.entries.append(entry)
        }

        session.rounds.append(round)

        if engine.isGameOver(session: session) {
            session.isComplete = true
            session.completedAt = .now
            session.winnerID = engine.winners(session: session).first
        }

        do {
            try modelContext.save()
        } catch {
            let message = error.localizedDescription
            modelContext.rollback()
            return message
        }

        showDeck = false
        callerID = nil
        scoreHapticTrigger += 1
        if session.isComplete {
            showResult()
        }
        return nil
    }
}
