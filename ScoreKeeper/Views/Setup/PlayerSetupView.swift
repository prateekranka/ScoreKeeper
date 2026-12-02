import SwiftUI
import SwiftData

struct PlayerSetupView: View {
    let gameType: GameType

    @Environment(\.pipCountUsesIsland) private var usesIsland
    @Environment(NavigationRouter.self) private var router
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var storeManager
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Query(sort: \Player.name) private var allPlayers: [Player]
    @State private var playerNames: [String] = ["", ""]
    @FocusState private var focusedIndex: Int?
    @State private var showRoster = false
    @State private var saveError: String?
    @State private var contentVisible = false
    @State private var isStartingGame = false

    private var recentNames: [String] {
        Array(Set(allPlayers.map(\.name)).filter { !$0.isEmpty }).sorted().prefix(20).map { $0 }
    }

    private var canStart: Bool {
        validationMessage == nil
    }

    private var cleanedNames: [String] {
        playerNames.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    }

    private var playableNames: [String] {
        cleanedNames.enumerated().map { index, name in
            name.isEmpty ? "player \(index + 1)" : name
        }
    }

    private var validationMessage: String? {
        let filledNames = cleanedNames.filter { !$0.isEmpty }
        if filledNames.count < gameType.minPlayers {
            return "add at least \(gameType.minPlayers) players"
        }
        if playerNames.count > gameType.maxPlayers {
            return "this game supports up to \(gameType.maxPlayers) players"
        }
        let lowercaseNames = playableNames.map { $0.lowercased() }
        if Set(lowercaseNames).count != lowercaseNames.count {
            return "player names must be unique"
        }
        return nil
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppTheme.spacing18) {
                SetupPlayerHeader(gameType: gameType)
                    .pipCountRailHeader()
                    .staggeredEntrance(visible: contentVisible, index: 0)

                responsiveForm
            }
            .padding(AppTheme.spacing20)
            .frame(maxWidth: .infinity, minHeight: 500, alignment: .topLeading)
            .background(PipColor.tintBlue)
            .padding(.bottom, AppTheme.spacing72)
            .pipCountPageContent(maxWidth: 980)
            .pipCountScrollContent()
        }
        .background(PipColor.tintBlue)
        .navigationTitle("add players")
        .navigationBarTitleDisplayMode(.inline)
        .pipCountIsland {
            PipCountBackButton()
            PipCountIslandButton(title: "continue", systemImage: "arrow.right", identifier: "start_game_button", isSelected: true, action: startGame)
                .disabled(!canStart)
        }
        .safeAreaInset(edge: .bottom) {
            if !usesIsland {
                Button(action: startGame) {
                    HStack {
                        Text("start \(gameType.displayName.lowercased())")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(PipFont.font(.body, weight: .bold))
                    .foregroundStyle(PipColor.textOnAccent)
                    .padding(.horizontal, AppTheme.spacingMedium)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .overlay(Rectangle().stroke(PipColor.textOnAccent, lineWidth: 2))
                    .contentShape(Rectangle())
                }
                .accessibilityIdentifier("start_game_button")
                .disabled(!canStart)
                .opacity(canStart ? 1 : 0.55)
                .padding(AppTheme.spacing20)
                .background(PipColor.tintBlue)
            }
        }
        .sheet(isPresented: $showRoster) {
            PlayerRosterSheet { names in addRosterNames(names) }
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
        .onAppear {
            contentVisible = true
            // Returning from configuration (or a popped flow) must release
            // the start lock so Continue works again (PC17-004).
            isStartingGame = false
        }
    }

    @ViewBuilder
    private var responsiveForm: some View {
        if dynamicTypeSize.isAccessibilitySize {
            stackedPlayerForm
        } else {
            // Use remaining detail width, not size class. A regular iPad
            // still has a narrow column when the native sidebar is open.
            ViewThatFits(in: .horizontal) {
                sideBySidePlayerForm
                stackedPlayerForm
            }
        }
    }

    private var sideBySidePlayerForm: some View {
        HStack(alignment: .top, spacing: AppTheme.spacingLarge) {
            VStack(spacing: AppTheme.spacingMedium) {
                if !recentNames.isEmpty {
                    SavedPlayersBar(
                        names: recentNames,
                        cleanedNames: cleanedNames,
                        onTap: addRosterNames
                    )
                    .staggeredEntrance(visible: contentVisible, index: 1)
                }

                PlayerNameFields(
                    playerNames: $playerNames,
                    focusedIndex: $focusedIndex,
                    gameType: gameType
                )
                .staggeredEntrance(visible: contentVisible, index: 2)
            }
            .frame(minWidth: 280, maxWidth: .infinity)

            VStack(spacing: AppTheme.spacingMedium) {
                AddPlayerControls(
                    gameType: gameType,
                    playerCount: playerNames.count,
                    onAdd: addPlayer,
                    onRoster: { showRoster = true }
                )

                validationBanner
            }
            .frame(width: 330)
            .layoutPriority(1)
            .staggeredEntrance(visible: contentVisible, index: 3)
        }
    }

    private var stackedPlayerForm: some View {
        VStack(spacing: AppTheme.spacingMedium) {
            if !recentNames.isEmpty {
                SavedPlayersBar(
                    names: recentNames,
                    cleanedNames: cleanedNames,
                    onTap: addRosterNames
                )
                .staggeredEntrance(visible: contentVisible, index: 1)
            }

            PlayerNameFields(
                playerNames: $playerNames,
                focusedIndex: $focusedIndex,
                gameType: gameType
            )
            .staggeredEntrance(visible: contentVisible, index: 2)

            AddPlayerControls(
                gameType: gameType,
                playerCount: playerNames.count,
                onAdd: addPlayer,
                onRoster: { showRoster = true }
            )
            .staggeredEntrance(visible: contentVisible, index: 3)

            validationBanner
                .staggeredEntrance(visible: contentVisible, index: 4)
        }
    }

    @ViewBuilder
    private var validationBanner: some View {
        if let validationMessage {
            HStack(spacing: AppTheme.spacingSmall) {
                Rectangle()
                    .fill(PipColor.accentDanger)
                    .frame(width: 8, height: 8)
                    .rotationEffect(.degrees(45))

                Text(validationMessage)
                    .font(PipFont.font(.body, weight: .semibold))
                    .foregroundStyle(PipColor.textOnAccent)

                Spacer(minLength: 0)
            }
            .padding(AppTheme.spacingSmall)
            .background(PipColor.tintBlue)
            .overlay {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .strokeBorder(PipColor.accentDanger.opacity(0.22), lineWidth: 1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func addPlayer() {
        withAnimation(reduceMotion ? AppMotion.fade : AppMotion.state) {
            playerNames.append("")
            focusedIndex = playerNames.count - 1
        }
    }

    private func startGame() {
        // The start action both creates sessions and pushes navigation; a
        // rapid second activation must not create a second game, stack a
        // duplicate destination, or consume another free game (PC17-004).
        guard !isStartingGame else { return }

        guard storeManager.canStartNewGame else {
            storeManager.presentPaywall(afterPurchase: startGame)
            return
        }

        let names = playableNames
        if GameEngineFactory.engine(for: gameType).requiresConfiguration {
            isStartingGame = true
            router.push(.gameConfig(gameType, names))
        } else {
            isStartingGame = true

            guard let session = createSession(names: names) else {
                isStartingGame = false
                return
            }
            storeManager.recordGameStarted()
            router.push(.scoring(session.persistentModelID))
        }
    }

    private func addRosterNames(_ names: [String]) {
        withAnimation(reduceMotion ? AppMotion.fade : AppMotion.state) {
            for name in names where playerNames.count <= gameType.maxPlayers {
                guard !cleanedNames.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) else { continue }
                if let emptyIndex = playerNames.firstIndex(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                    playerNames[emptyIndex] = name
                } else if playerNames.count < gameType.maxPlayers {
                    playerNames.append(name)
                }
            }
        }
    }

    private func createSession(names: [String], winCondition: WinCondition? = nil) -> GameSession? {
        let session = GameSession(gameType: gameType)
        if let wc = winCondition { session.winCondition = wc }
        modelContext.insert(session)

        for (index, name) in names.enumerated() {
            let player = Player(name: name, colorIndex: index)
            player.session = session
            session.players.append(player)
        }

        do {
            try savePlayersToRoster(names: names)
            try modelContext.save()
            return session
        } catch {
            let message = error.localizedDescription
            modelContext.rollback()
            saveError = message
            return nil
        }
    }

    private func savePlayersToRoster(names: [String]) throws {
        for name in names {
            let existing = try modelContext.fetch(
                FetchDescriptor<SavedPlayer>(predicate: #Predicate { $0.name == name })
            ).first

            if let existing {
                existing.gamesPlayed += 1
                existing.lastUsed = .now
            } else {
                let saved = SavedPlayer(name: name, colorIndex: Int.random(in: 0..<PlayerColors.palette.count))
                saved.gamesPlayed = 1
                modelContext.insert(saved)
            }
        }
    }
}

// MARK: - Subviews
