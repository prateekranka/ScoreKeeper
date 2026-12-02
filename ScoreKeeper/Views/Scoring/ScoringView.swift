import SwiftUI
import SwiftData

struct ScoringView: View {
    let sessionID: PersistentIdentifier
    @Environment(\.modelContext) private var modelContext
    @Environment(NavigationRouter.self) private var router
    @Environment(\.pipCountUsesIsland) private var usesIsland
    @State private var showEndGameAlert = false
    @State private var saveError: String?
    @State private var didRouteToGameOver = false

    var body: some View {
        SessionLoader(sessionID: sessionID) { session in
            scoringContent(session)
        }
    }

    @ViewBuilder
    private func scoringContent(_ session: GameSession) -> some View {
        let engine = GameEngineFactory.engine(for: session.gameType)

        Group {
            switch session.gameType {
            case .generic:
                GenericScoringView(session: session, showResult: { routeToResult(session) })
            case .whatsForDinner:
                WhatsForDinnerScoringView(session: session, showResult: { routeToResult(session) })
            case .phase10:
                Phase10ScoringView(session: session, showResult: { routeToResult(session) })
            }
        }
        .environment(\.pipCountEndGame, { showEndGameAlert = true })
        .appBackground()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if session.gameType == .generic {
                ToolbarItem(placement: .principal) {
                    Text(session.gameType.displayName.lowercased())
                        .font(AppFonts.headline)
                        .foregroundStyle(PipColor.textPrimary)
                }
            }
            if !usesIsland || session.gameType == .generic {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        router.goHome()
                    } label: {
                        Image(systemName: "house")
                    }
                    .accessibilityLabel("Home")
                    .accessibilityIdentifier("scoring_home_button")
                    .foregroundStyle(PipColor.textPrimary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("end game") {
                        showEndGameAlert = true
                    }
                    .accessibilityIdentifier("end_game_button")
                    .font(AppFonts.body)
                    .foregroundStyle(PipColor.textDanger)
                }
            }
        }
        .alert("end game?", isPresented: $showEndGameAlert) {
            Button("cancel", role: .cancel) {}
            Button("end game", role: .destructive) {
                endGame(session, engine: engine)
            }
        } message: {
            Text("this will finish the current game and determine the winner")
        }
        .alert(
            "couldn’t save game",
            isPresented: Binding(
                get: { saveError != nil },
                set: { if !$0 { saveError = nil } }
            )
        ) {
            Button("ok", role: .cancel) { saveError = nil }
        } message: {
            Text(saveError ?? "please try again")
        }
        .navigationBarBackButtonHidden(true)
        .onAppear { routeToResult(session) }
        .onChange(of: session.isComplete) { _, _ in routeToResult(session) }
        .task(id: session.rounds.count) {
            // UI-test seam: simulate completion from another window after the first round.
            let arguments = ProcessInfo.processInfo.arguments
            guard arguments.contains("-in-memory-store"), arguments.contains("-end-game-elsewhere"),
                  session.rounds.count == 1, !session.isComplete else { return }
            do {
                try await Task.sleep(for: .seconds(1))
            } catch {
                return
            }
            guard !session.isComplete, session.rounds.count == 1 else { return }
            _ = completeAndSave(session, engine: engine)
        }
    }

    private func endGame(_ session: GameSession, engine: GameEngine) {
        guard completeAndSave(session, engine: engine) else { return }
        routeToResult(session)
    }

    @discardableResult
    private func completeAndSave(_ session: GameSession, engine: GameEngine) -> Bool {
        guard !session.isComplete else { return true }
        session.isComplete = true
        session.completedAt = .now
        let winnerIDs = engine.winners(session: session)
        session.winnerID = winnerIDs.first
        do {
            try modelContext.save()
        } catch {
            let message = error.localizedDescription
            modelContext.rollback()
            saveError = message
            return false
        }
        return true
    }

    private func routeToResult(_ session: GameSession) {
        guard session.isComplete, !didRouteToGameOver else { return }
        didRouteToGameOver = true
        router.push(.gameOver(session.persistentModelID))
    }
}

// MARK: - Session Loader

struct SessionLoader<Content: View>: View {
    let sessionID: PersistentIdentifier
    @ViewBuilder let content: (GameSession) -> Content
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        if let session = fetchSession() {
            content(session)
        } else {
            ContentUnavailableView("Game Not Found", systemImage: "exclamationmark.triangle")
                .pipCountIsland { PipCountBackButton() }
        }
    }

    private func fetchSession() -> GameSession? {
        let descriptor = FetchDescriptor<GameSession>(
            predicate: #Predicate<GameSession> { session in
                session.persistentModelID == sessionID
            }
        )

        return try? modelContext.fetch(descriptor).first
    }
}
