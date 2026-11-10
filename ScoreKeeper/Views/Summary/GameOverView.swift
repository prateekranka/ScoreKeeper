import SwiftData
import SwiftUI

struct GameOverView: View {
    let sessionID: PersistentIdentifier

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.pipCountUsesIsland) private var usesIsland
    @Environment(NavigationRouter.self) private var router
    @Environment(StoreManager.self) private var storeManager
    @Environment(ReviewAskManager.self) private var reviewAskManager
    @Environment(\.modelContext) private var modelContext

    @Query(filter: #Predicate<GameSession> { $0.isComplete })
    private var completedGames: [GameSession]

    @State private var contentVisible = false
    @State private var didEvaluateReviewAsk = false
    @State private var saveError: String?
    @State private var isStartingGame = false

    var body: some View {
        SessionLoader(sessionID: sessionID) { session in
            gameOverContent(session)
                .task(id: session.persistentModelID) {
                    try? await Task.sleep(for: .milliseconds(750))
                    evaluateReviewAskIfNeeded()
                }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            contentVisible = true
        }
        .sensoryFeedback(.success, trigger: contentVisible)
        .alert(
            "couldn’t save rematch",
            isPresented: Binding(
                get: { saveError != nil },
                set: { if !$0 { saveError = nil } }
            )
        ) {
            Button("ok", role: .cancel) { saveError = nil }
        } message: {
            Text(saveError ?? "please try again")
        }
    }

    @ViewBuilder
    private func gameOverContent(_ session: GameSession) -> some View {
        GeometryReader { proxy in
            ScrollView {
                if proxy.size.width >= 600 && !dynamicTypeSize.isAccessibilitySize {
                    tabletLayout(session, availableWidth: proxy.size.width)
                } else {
                    phoneLayout(session)
                }
            }
            .scrollIndicators(.hidden)
            .accessibilityIdentifier("game_over_content_scroll")
        }
        .pipCountIsland {
            PipCountIslandButton(title: "back home", systemImage: "chevron.left", identifier: "home_button", action: router.goHome)
            PipCountIslandButton(title: "play again", systemImage: "arrow.clockwise", identifier: "play_again_button", isSelected: true) {
                playAgain(session)
            }
            shareButton(session)
        }
        .appBackground()
    }

    private func phoneLayout(_ session: GameSession) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            completionHeader(session).pipCountRailHeader()
            resultHero(session)
            standingsCard(session)
            if !usesIsland { actionStack(session) }
            if !usesIsland { shareButton(session) }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .responsiveContentWidth()
        .pipCountScrollContent()
    }

    private func tabletLayout(_ session: GameSession, availableWidth: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            completionHeader(session).pipCountRailHeader()
            HStack(alignment: .top, spacing: 16) {
                resultHero(session).frame(maxWidth: .infinity)
                VStack(spacing: 16) {
                    standingsCard(session)
                    if !usesIsland { actionStack(session) }
                }
                .frame(maxWidth: .infinity)
            }
            if !usesIsland { shareButton(session) }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: min(availableWidth, 1180))
        .frame(maxWidth: .infinity)
        .pipCountScrollContent()
    }

    private func completionHeader(_ session: GameSession) -> some View {
        VStack(spacing: 12) {
            Text("game over")
                .font(AppFonts.headline)
                .frame(maxWidth: .infinity)
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text("\(session.gameType.displayName.lowercased()) · final")
                    Spacer(minLength: 12)
                    Text("\(session.sortedRounds.count.quantityText("round")) · \(durationText(session.completedAt?.timeIntervalSince(session.createdAt) ?? 0))")
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(session.gameType.displayName.lowercased()) · final")
                    Text("\(session.sortedRounds.count.quantityText("round")) · \(durationText(session.completedAt?.timeIntervalSince(session.createdAt) ?? 0))")
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(MallowFont.font(.caption))
        }
        .foregroundStyle(ClubhouseTheme.ink)
    }

    private func resultHero(_ session: GameSession) -> some View {
        let winningPlayers = winners(for: session)
        let title = winningPlayers.count == 1 ? "\(winningPlayers[0].name) wins" : (winningPlayers.isEmpty ? "no winner" : "it’s a tie")
        return VStack(alignment: .leading, spacing: 12) {
            Label("top of the table", systemImage: "arrow.up")
                .font(MallowFont.font(.footnote, weight: .bold))
            Text(title)
                .font(MallowFont.font(size: 48, weight: .black, relativeTo: .largeTitle))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("winner_text")
            if winningPlayers.count > 1 {
                Text(winningPlayers.map(\.name).joined(separator: " · "))
                    .font(AppFonts.body)
            }
            HStack(alignment: .center) {
                if let winner = winningPlayers.first {
                    VStack(spacing: 0) {
                        Text("\(winner.totalScore(in: session))")
                            .font(AppFonts.scoreDisplay)
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                        Text("points").font(MallowFont.font(.caption))
                    }
                    .foregroundStyle(Color.white)
                    .frame(width: 90, height: 90)
                    .background(Color.black, in: Circle())
                }
                Spacer()
                Image("WelcomeDie")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 140, height: 125)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(ClubhouseTheme.onYellow)
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 245, alignment: .leading)
        .background(ClubhouseTheme.yellow, in: UnevenRoundedRectangle(bottomLeadingRadius: 48))
        .accessibilityElement(children: .contain)
    }

    private func standingsCard(_ session: GameSession) -> some View {
        let engine = GameEngineFactory.engine(for: session.gameType)
        return VStack(alignment: .leading, spacing: 0) {
            Text("final scores")
                .font(AppFonts.headline)
                .accessibilityHint(Text(engine.rankingExplanation(session: session)))
                .padding(.bottom, 12)
            ForEach(sortedPlayers(session)) { player in
                HStack(spacing: 12) {
                    Text("\(engine.rank(of: player, in: session))")
                        .font(MallowFont.font(.footnote))
                        .frame(minWidth: 18, alignment: .leading)
                    BauhausPlayerShape(colorIndex: player.colorIndex, size: 15)
                        .accessibilityHidden(true)
                    Text(player.name).font(AppFonts.headline)
                    Spacer(minLength: 8)
                    FinalScoreDigits(value: player.totalScore(in: session))
                }
                .frame(minHeight: 56)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(ClubhouseTheme.rule).frame(height: 1)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .foregroundStyle(ClubhouseTheme.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Game over standings")
    }

    private func actionStack(_ session: GameSession) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) { actionButtons(session) }
            VStack(spacing: 8) { actionButtons(session) }
        }
    }

    @ViewBuilder
    private func actionButtons(_ session: GameSession) -> some View {
        AppActionButton(role: .primary(ClubhouseTheme.red)) {
            playAgain(session)
        } label: {
            Label("play again", systemImage: "arrow.right")
        }
        .accessibilityIdentifier("play_again_button")
        AppActionButton(role: .secondary) {
            router.goHome()
        } label: {
            Label("home", systemImage: "house")
        }
        .accessibilityIdentifier("home_button")
    }

    @ViewBuilder
    private func shareButton(_ session: GameSession) -> some View {
        let engine = GameEngineFactory.engine(for: session.gameType)

        if let shareImage = ScorecardShareCard.shareImage(session: session, engine: engine) {
            ShareLink(item: shareImage, preview: SharePreview("pipcount scorecard", image: shareImage)) {
                shareLabel
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("share_game_recap_button")
        } else {
            ShareLink(item: shareText(session)) {
                shareLabel
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("share_game_recap_button")
        }
    }

    @ViewBuilder
    private var shareLabel: some View {
        if usesIsland {
            PipCountIslandLabel(title: "share game recap", systemImage: "square.and.arrow.up")
        } else {
            HStack(spacing: AppTheme.spacingSmall) {
                Image(systemName: "square.and.arrow.up")
                    .font(MallowFont.font(.headline))

                Text("share game recap")
                    .font(AppFonts.headline)

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(MallowFont.font(.body, weight: .bold))
            }
            .foregroundStyle(ClubhouseTheme.ink)
            .padding(.horizontal, AppTheme.spacingMedium)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 58)
            .scorecardSurface(cornerRadius: AppTheme.cornerRadiusMedium, isInteractive: true)
        }
    }

    private func winners(for session: GameSession) -> [Player] {
        let winnerIDs = Set(GameEngineFactory.engine(for: session.gameType).winners(session: session))
        return session.players.filter { winnerIDs.contains($0.id) }
    }

    private func sortedPlayers(_ session: GameSession) -> [Player] {
        // One ranking rule for the whole app: the engine decides the order so
        // the first row always agrees with the declared winner (PC17-002).
        GameEngineFactory.engine(for: session.gameType).rankedPlayers(session: session)
    }

    private func durationText(_ interval: TimeInterval) -> String {
        guard interval > 0 else { return "—" }
        let totalMinutes = max(Int(interval / 60), 1)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 {
            return minutes == 0 ? "\(hours)h" : "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    private func playAgain(_ session: GameSession) {
        guard !isStartingGame else { return }
        guard storeManager.canStartNewGame else {
            storeManager.presentPaywall(afterPurchase: { playAgain(session) })
            return
        }

        isStartingGame = true
        let newSession = GameSession(gameType: session.gameType)
        newSession.winCondition = session.winCondition
        newSession.targetScore = session.targetScore
        newSession.phase10SkipOnFail = session.phase10SkipOnFail
        modelContext.insert(newSession)

        for player in session.players {
            let clonedPlayer = Player(name: player.name, colorIndex: player.colorIndex)
            clonedPlayer.session = newSession
            newSession.players.append(clonedPlayer)
        }

        do {
            try modelContext.save()
        } catch {
            let message = error.localizedDescription
            modelContext.rollback()
            saveError = message
            isStartingGame = false
            return
        }

        storeManager.recordGameStarted()
        router.goHome()
        router.push(.scoring(newSession.persistentModelID))
    }

    private func evaluateReviewAskIfNeeded() {
        guard !didEvaluateReviewAsk else { return }
        didEvaluateReviewAsk = true
        reviewAskManager.considerReviewAsk(
            completedGameCount: completedGames.count,
            paywallPresentedThisSession: storeManager.paywallPresentedThisSession
        )
    }

    private func shareText(_ session: GameSession) -> String {
        let standings = sortedPlayers(session).enumerated().map { index, player in
            "\(index + 1). \(player.name) — \(player.totalScore(in: session))"
        }.joined(separator: "\n")

        return "pipcount game over — \(session.gameType.displayName)\n\(standings)\n\(session.sortedRounds.count.quantityText("round")) played"
    }
}

private struct FinalScoreDigits: View {
    let value: Int
    @ScaledMetric(relativeTo: .title2) private var digitWidth: CGFloat = 16

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(String(value).enumerated()), id: \.offset) { _, digit in
                Text(String(digit))
                    .frame(width: digitWidth)
            }
        }
        .font(AppFonts.scoreSmall)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value)")
    }
}
