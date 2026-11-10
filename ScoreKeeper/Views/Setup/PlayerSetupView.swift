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
            VStack(spacing: 18) {
                SetupPlayerHeader(gameType: gameType)
                    .pipCountRailHeader()
                    .staggeredEntrance(visible: contentVisible, index: 0)

                responsiveForm
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 500, alignment: .topLeading)
            .background(ClubhouseTheme.blue)
            .padding(.bottom, 72)
            .pipCountPageContent(maxWidth: 980)
            .pipCountScrollContent()
        }
        .background(ClubhouseTheme.blue)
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
                    .font(MallowFont.font(.body, weight: .bold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .overlay(Rectangle().stroke(Color.white, lineWidth: 2))
                    .contentShape(Rectangle())
                }
                .accessibilityIdentifier("start_game_button")
                .disabled(!canStart)
                .opacity(canStart ? 1 : 0.55)
                .padding(20)
                .background(ClubhouseTheme.blue)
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
                    .fill(ClubhouseTheme.red)
                    .frame(width: 8, height: 8)
                    .rotationEffect(.degrees(45))

                Text(validationMessage)
                    .font(MallowFont.font(.body, weight: .semibold))
                    .foregroundStyle(Color.white)

                Spacer(minLength: 0)
            }
            .padding(AppTheme.spacingSmall)
            .background(ClubhouseTheme.blue)
            .overlay {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .strokeBorder(ClubhouseTheme.red.opacity(0.22), lineWidth: 1)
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
        if gameType == .generic || gameType == .phase10 {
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

private struct SetupPlayerHeader: View {
    let gameType: GameType

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(gameType.displayName)
                .font(MallowFont.font(.subheadline))
            Text("add players")
                .font(AppFonts.hero)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(ClubhouseTheme.onPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct SavedPlayersBar: View {
    let names: [String]
    let cleanedNames: [String]
    let onTap: ([String]) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            AppSectionHeader(
                title: "your crew",
                systemImage: "person.crop.circle.badge.plus"
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppTheme.spacingSmall) {
                    ForEach(names, id: \.self) { name in
                        let alreadyAdded = cleanedNames.contains { $0.caseInsensitiveCompare(name) == .orderedSame }
                        Button {
                            onTap([name])
                        } label: {
                            PaperChip(isSelected: alreadyAdded) {
                                Label(name, systemImage: alreadyAdded ? "checkmark.circle.fill" : "plus.circle.fill")
                            }
                        }
                        .buttonStyle(PressableButtonStyle())
                        .disabled(alreadyAdded)
                    }
                }
            }
        }
        .padding(12)
        .background(ClubhouseTheme.paperCard)
    }
}

private struct PlayerNameFields: View {
    @Binding var playerNames: [String]
    var focusedIndex: FocusState<Int?>.Binding
    let gameType: GameType
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("your crew · \(playerNames.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count) players")
                        .font(MallowFont.font(.footnote, weight: .bold))
                        .foregroundStyle(Color.white)
                    Text("tap a name to edit a player")
                        .font(AppFonts.label)
                        .foregroundStyle(Color.white)
                }

                Spacer()

                Text("\(playerNames.count)")
                    .font(AppFonts.scoreSmall)
                    .monospacedDigit()
                    .foregroundStyle(ClubhouseTheme.ink)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 6)], spacing: 6) {
                ForEach(playerNames.indices, id: \.self) { index in
                    PlayerNameRow(
                        name: $playerNames[index],
                        index: index,
                        canRemove: playerNames.count > 2,
                        focusedIndex: focusedIndex,
                        onRemove: { removePlayer(at: index) }
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }

    private func removePlayer(at index: Int) {
        if reduceMotion {
            _ = playerNames.remove(at: index)
        } else {
            withAnimation(AppMotion.state) {
                _ = playerNames.remove(at: index)
            }
        }
    }
}

private struct PlayerNameRow: View {
    @Binding var name: String
    let index: Int
    let canRemove: Bool
    var focusedIndex: FocusState<Int?>.Binding
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            PlayerBadge(
                name: name.isEmpty ? "\(index + 1)" : name,
                colorIndex: index,
                size: .small,
                showName: false
            )

            TextField("player \(index + 1)", text: $name)
                .font(AppFonts.headline)
                .foregroundStyle(ClubhouseTheme.ink)
                .textFieldStyle(.plain)
                .focused(focusedIndex, equals: index)
                .autocorrectionDisabled()
                .padding(.horizontal, AppTheme.spacingSmall)
                .padding(.vertical, 12)
                .background(ClubhouseTheme.paperCard)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(ClubhouseTheme.rule).frame(height: 1)
                }
                .accessibilityIdentifier("player_name_field_\(index)")

            if canRemove {
                Button("remove player", systemImage: "minus.circle", action: onRemove)
                    .labelStyle(.iconOnly)
                    .font(MallowFont.font(.title3))
                    .foregroundStyle(ClubhouseTheme.ink)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityIdentifier("remove_player_\(index)_button")
            }
        }
        .padding(.horizontal, 8)
        .frame(minHeight: 48)
        .background(ClubhouseTheme.paperCard)
    }
}

private struct AddPlayerControls: View {
    let gameType: GameType
    let playerCount: Int
    let onAdd: () -> Void
    let onRoster: () -> Void

    var body: some View {
        VStack(spacing: AppTheme.spacingSmall) {
            if playerCount < gameType.maxPlayers {
                controlButton(
                    title: "add player",
                    systemImage: "plus",
                    tint: ClubhouseTheme.blue,
                    action: onAdd
                )
                .accessibilityIdentifier("add_player_button")
            }

            controlButton(
                title: "from roster",
                systemImage: "person.2.fill",
                tint: ClubhouseTheme.yellow,
                action: onRoster
            )
            .accessibilityIdentifier("roster_button")
        }
        .frame(maxWidth: .infinity)
    }

    private func controlButton(
        title: String,
        systemImage: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: systemImage)
                    .font(MallowFont.font(.headline, weight: .bold))
                    .foregroundStyle(ClubhouseTheme.onButton(tint))
                    .frame(width: 38, height: 38)
                    .background(tint, in: Circle())

                Text(title)
                Spacer()
                Image(systemName: "arrow.right")
            }
            .font(MallowFont.font(.body, weight: .bold))
            .foregroundStyle(ClubhouseTheme.ink)
            .padding(.horizontal, AppTheme.spacingMedium)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 66)
            .background(ClubhouseTheme.paperCard)
        }
        .buttonStyle(PressableButtonStyle())
    }
}
