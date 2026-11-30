import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.pipCountRailInset) private var railInset
    @Environment(NavigationRouter.self) private var router
    @Environment(StoreManager.self) private var storeManager
    @Environment(\.modelContext) private var modelContext

    @State private var selectedTool: HomeTool?
    @State private var startAfterToolDismissal = false
    @State private var sectionsVisible = false
    @State private var pendingDeletionID: PersistentIdentifier?
    @State private var showDeleteConfirmation = false
    @State private var saveError: String?

    @Query(filter: #Predicate<GameSession> { !$0.isComplete },
           sort: \GameSession.createdAt, order: .reverse)
    private var inProgressGames: [GameSession]

    @Query(filter: #Predicate<GameSession> { $0.isComplete },
           sort: \GameSession.createdAt, order: .reverse)
    private var completedGames: [GameSession]

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: AppTheme.spacing4) {
                    HomeHeader(onSettings: { router.push(.legalSupport) }, onTool: { selectedTool = $0 })
                        .pipCountRailHeader()
                        .staggeredEntrance(visible: sectionsVisible, index: 0)

                    if let trialEnd = storeManager.entitlement.trialEnd, trialEnd > Date() {
                        let days = max(1, Int(ceil(trialEnd.timeIntervalSinceNow / 86_400)))
                        Text("\(days) \(days == 1 ? "day" : "days") left in your trial")
                            .font(PipFont.font(.caption))
                            .foregroundStyle(PipColor.textPrimary)
                            .padding(.horizontal, AppTheme.spacing4)
                            .padding(.vertical, AppTheme.spacing3)
                            .overlay(Rectangle().stroke(PipColor.borderBold, lineWidth: 1))
                            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                            .padding(.horizontal, AppTheme.spacing20)
                            .background(PipColor.surfaceCard)
                    }

                    responsiveDashboard(availableWidth: proxy.size.width)
                }
                .background(PipColor.surfaceDark)
                .frame(minHeight: proxy.size.height, alignment: .top)
                .background(PipColor.surfacePage)
                .pipCountPageContent()
                .pipCountScrollContent()
            }
            .accessibilityIdentifier("home_content_scroll")
        }
        .appBackground()
        .navigationTitle("")
        .toolbar(horizontalSizeClass == .regular ? .visible : .hidden, for: .navigationBar)
        .sheet(item: $selectedTool, onDismiss: {
            if startAfterToolDismissal {
                startAfterToolDismissal = false
                startNewGame()
            }
        }) { tool in
            HomeToolSheet(tool: tool, activeGame: inProgressGames.first, onStartNewGame: { startAfterToolDismissal = true })
                .presentationDetents((tool == .dice || tool == .timer) || dynamicTypeSize.isAccessibilitySize || railInset > 0 ? [.large] : [.medium, .large])
        }
        .confirmationDialog(
            "delete active game?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("delete game", role: .destructive) {
                deletePendingGame()
            }
            Button("cancel", role: .cancel) {}
        } message: {
            Text("this permanently removes the saved game and its rounds")
        }
        .alert(
            "couldn’t update games",
            isPresented: Binding(
                get: { saveError != nil },
                set: { if !$0 { saveError = nil } }
            )
        ) {
            Button("ok", role: .cancel) { saveError = nil }
        } message: {
            Text(saveError ?? "please try again")
        }
        .onAppear { sectionsVisible = true }
    }

    @ViewBuilder
    private func responsiveDashboard(availableWidth: CGFloat) -> some View {
        let wide = availableWidth >= 600 && !dynamicTypeSize.isAccessibilitySize
        let rebuilt = wide && colorScheme == .light
        let layout = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: rebuilt ? 16 : 4)) : AnyLayout(VStackLayout(spacing: AppTheme.spacing4))
        layout {
            VStack(spacing: rebuilt ? 10 : 4) {
                gameActionSection(wide: rebuilt)
                if rebuilt { HomeQuickToolsRow(selectedTool: $selectedTool, wide: true) }
            }
            .frame(maxWidth: .infinity)
            VStack(spacing: rebuilt ? 10 : 4) {
                if rebuilt && !inProgressGames.isEmpty { NewGameButton(wide: true, action: startNewGame) }
                if !rebuilt { HomeQuickToolsRow(selectedTool: $selectedTool, wide: false) }
                if completedGames.isEmpty {
                    HomeEmptyGames(wide: wide, rebuilt: rebuilt, hasActiveGame: !inProgressGames.isEmpty)
                } else {
                    HomeRecentGamesSection(
                        sessions: completedGames,
                        onGameTap: { router.push(.gameDetail($0)) },
                        onSeeAll: {
                            router.selectedTab = .you
                            router.push(.gameHistory)
                        }
                    )
                    .padding(AppTheme.spacing20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(rebuilt ? PipColor.surfaceCard : PipColor.surfacePage, in: RoundedRectangle(cornerRadius: rebuilt ? AppTheme.cornerRadiusLarge : 0))
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, rebuilt ? AppTheme.spacingMedium : 0)
        .background(rebuilt ? PipColor.surfacePage : PipColor.surfaceDark)
    }

    @ViewBuilder
    private func gameActionSection(wide: Bool) -> some View {
        if !inProgressGames.isEmpty {
            HomeActiveGamesSection(
                sessions: inProgressGames,
                wide: wide,
                onGameTap: { router.push(.scoring($0.persistentModelID)) },
                onDelete: requestDelete
            )
            if !wide { NewGameButton(wide: false, action: startNewGame) }
        } else {
            HomeEmptyHero(wide: wide, action: startNewGame)
        }
    }

    private func startNewGame() {
        guard storeManager.canStartNewGame else {
            storeManager.presentPaywall(afterPurchase: { router.push(.gamePicker) })
            return
        }
        router.push(.gamePicker)
    }

    private func requestDelete(_ session: GameSession) {
        pendingDeletionID = session.persistentModelID
        showDeleteConfirmation = true
    }

    private func deletePendingGame() {
        guard let pendingDeletionID,
              let session = inProgressGames.first(where: { $0.persistentModelID == pendingDeletionID }) else {
            return
        }

        modelContext.delete(session)
        do {
            try modelContext.save()
            self.pendingDeletionID = nil
        } catch {
            let message = error.localizedDescription
            modelContext.rollback()
            saveError = message
        }
    }
}

// MARK: - Home hero

private struct HomeHeader: View {
    let onSettings: () -> Void
    let onTool: (HomeTool) -> Void

    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            VStack(spacing: AppTheme.spacing2) {
                HStack(spacing: AppTheme.spacing2) {
                    Rectangle().fill(PipColor.tintRed)
                    Circle().fill(PipColor.tintBlue)
                }
                HStack(spacing: AppTheme.spacing2) {
                    Rectangle().fill(PipColor.tintYellow)
                    Circle().fill(PipColor.surfaceInverse)
                }
            }
            .frame(width: 18, height: 18)
            .accessibilityHidden(true)
            Text("pipcount")
                .font(AppFonts.title)
                .foregroundStyle(PipColor.textPrimary)
            Spacer()
            Text("game night")
                .font(AppFonts.label)
                .foregroundStyle(PipColor.textPrimary)
            Menu {
                Button("settings", systemImage: "gearshape", action: onSettings)
                    .accessibilityIdentifier("legal_support_button")
                Button("pick a starter", systemImage: "shuffle") { onTool(.starter) }
                Button("undo a round", systemImage: "arrow.uturn.backward") { onTool(.undo) }
            } label: {
                Image(systemName: "gearshape")
                    .frame(width: 44, height: 44)
            }
            .foregroundStyle(PipColor.textPrimary)
            .accessibilityLabel("settings and tools")
            .accessibilityIdentifier("home_options_button")
        }
        .padding(.horizontal, AppTheme.spacingMedium)
        .frame(minHeight: 48)
        .background(PipColor.surfacePage)
    }
}


// MARK: - Active games

private struct HomeActiveGamesSection: View {
    let sessions: [GameSession]
    let wide: Bool
    let onGameTap: (GameSession) -> Void
    let onDelete: (GameSession) -> Void

    var body: some View {
        VStack(spacing: AppTheme.spacing5) {
            ScrollView(.horizontal) {
                HStack(spacing: AppTheme.spacing5) {
                    ForEach(sessions) { session in
                        ActiveGameRow(session: session, wide: wide, onResume: { onGameTap(session) }, onDelete: { onDelete(session) })
                            .containerRelativeFrame(.horizontal, count: 8, span: sessions.count > 1 ? 7 : 8, spacing: AppTheme.spacing5)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
        }
        .accessibilityIdentifier("active_games_list")
    }

}


// MARK: - Dashboard, history, stats


private struct HomeStatsSection: View {
    @Environment(NavigationRouter.self) private var router
    @Environment(\.pipCountRailInset) private var railInset
    let sessions: [GameSession]

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            if railInset == 0 {
                Text("stats")
                    .columnHeaderStyle()
            }

            Button {
                router.push(.headToHead)
            } label: {
                QuietLinkRow(title: "head to head", systemImage: "arrow.left.arrow.right")
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("head_to_head_button")

        }
        .padding(AppTheme.spacingMedium)
        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge)
    }
}


// MARK: - Home tools

private struct HomeQuickToolsRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var selectedTool: HomeTool?
    let wide: Bool
    @State private var timer = GameNightTimer.shared

    var body: some View {
        let columns = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppTheme.spacing5), count: columns), spacing: AppTheme.spacing5) {
            ForEach([HomeTool.timer, .dice]) { tool in
                HomeToolButton(tool: tool, timer: timer, wide: wide) { selectedTool = tool }
            }
        }
    }

}



private struct HomeToolSheet: View {
    let tool: HomeTool
    let activeGame: GameSession?
    let onStartNewGame: () -> Void

    @Environment(\.pipCountUsesIsland) private var usesIsland
    @Environment(\.dismiss) private var dismiss
    @State private var selectedStarter: Player?

    var body: some View {
        NavigationStack {
            ScrollView {
            VStack(spacing: AppTheme.spacingLarge) {
                if tool == .dice {
                    Image("WelcomeDie")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 120)
                        .accessibilityLabel(tool.title)
                        .accessibilityIdentifier("home_tool_title")
                } else {
                ZStack {
                    Circle()
                        .stroke(PipColor.borderBold.opacity(0.16), lineWidth: 1)
                        .frame(width: 118, height: 118)

                    Rectangle()
                        .fill(tool.tint)
                        .frame(width: 72, height: 72)
                        .rotationEffect(.degrees(tool == .starter ? 45 : 0))

                    Image(systemName: tool.systemImage)
                        .font(AppFonts.size(AppFonts.size34, weight: .bold))
                        .foregroundStyle(PipColor.textOn(tool.tint))
                }
                .accessibilityHidden(true)

                VStack(spacing: AppTheme.spacingSmall) {
                    Text(tool.title)
                        .font(AppFonts.title)
                        .accessibilityIdentifier("home_tool_title")

                }
                }

                ToolSheetContent(
                    tool: tool,
                    activeGame: activeGame,
                    onStartNewGame: onStartNewGame,
                    selectedStarter: $selectedStarter
                )

            }
            .frame(maxWidth: .infinity)
            .padding(AppTheme.spacingLarge)
            .pipCountScrollContent()
            }
            .appBackground()
            .navigationTitle(tool.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(usesIsland ? .hidden : .automatic, for: .navigationBar)
            .pipCountIsland {
                PipCountIslandButton(title: "done", systemImage: "xmark", identifier: "home_tool_done_button") { dismiss() }
            }
            .toolbar {
                if !usesIsland {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("done") { dismiss() }
                    }
                }
            }
        }
    }

}

private struct ToolSheetContent: View {
    let tool: HomeTool
    let activeGame: GameSession?
    let onStartNewGame: () -> Void
    @Binding var selectedStarter: Player?
    @Environment(NavigationRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        switch tool {
        case .timer:
            PipCountTimerTool()
        case .undo:
            AppActionButton(role: .primary) {
                if let activeGame {
                    dismiss()
                    router.push(.scoring(activeGame.persistentModelID))
                } else {
                    onStartNewGame()
                    dismiss()
                }
            } label: {
                Label(activeGame == nil ? "start new game" : "resume game", systemImage: "play.fill")
            }
            .accessibilityHint(tool == .timer ? "Open the scoring tools to use the timer" : "Open scoring to undo the last round")
        case .dice:
            PipCountDiceTool()
        case .starter:
            VStack(spacing: AppTheme.spacingSmall) {
                Text(selectedStarter?.name ?? "pick from the active game")
                    .font(AppFonts.scoreSmall)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)

                AppActionButton(role: .green, action: pickStarter) {
                    Label("pick starter", systemImage: "shuffle")
                }
                .disabled(activeGame?.players.isEmpty ?? true)
            }
        }
    }

    private func pickStarter() {
        let nextStarter = activeGame?.players.randomElement()
        if reduceMotion {
            selectedStarter = nextStarter
        } else {
            withAnimation(AppMotion.state) { selectedStarter = nextStarter }
        }
    }
}

// MARK: - Player library

struct SavedPlayersView: View {
    @Environment(\.pipCountRailInset) private var railInset
    @Environment(NavigationRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: \SavedPlayer.lastUsed, order: .reverse) private var savedPlayers: [SavedPlayer]
    @Query(sort: \GameSession.createdAt, order: .reverse) private var allGames: [GameSession]
    @Query(filter: #Predicate<GameSession> { $0.isComplete },
           sort: \GameSession.createdAt, order: .reverse)
    private var completedGames: [GameSession]
    @State private var contentVisible = false
    @State private var showAddPlayer = false

    var body: some View {
        GeometryReader { geometry in
        ScrollView {
            VStack(alignment: .leading, spacing: railInset > 0 ? 12 : AppTheme.spacingLarge) {
                VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
                    tableOverview(wide: geometry.size.width >= 600 && !dynamicTypeSize.isAccessibilitySize)
                        .pipCountRailHeader()
                        .staggeredEntrance(visible: contentVisible, index: 0)
                    Spacer(minLength: 24)
                    Text("history and stats stay open after the trial")
                        .font(PipFont.font(.caption))
                        .foregroundStyle(PipColor.textSecondary)
                }
                .frame(minHeight: max(0, geometry.size.height - 48), alignment: .topLeading)

                AppActionButton(role: .primary) {
                    showAddPlayer = true
                } label: {
                    Text("add player")
                }
                .accessibilityIdentifier("add_new_player_button")
                .staggeredEntrance(visible: contentVisible, index: 2)

                Text("saved players")
                    .columnHeaderStyle()
                    .foregroundStyle(PipColor.textLink)

                if savedPlayers.isEmpty {
                    VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                        Text("no players saved yet")
                            .font(AppFonts.title)
                            .foregroundStyle(PipColor.textPrimary)

                    }
                    .padding(AppTheme.spacingLarge)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge)
                    .staggeredEntrance(visible: contentVisible, index: 1)
                } else {
                    LazyVGrid(columns: playerColumns, spacing: AppTheme.spacingMedium) {
                        ForEach(Array(savedPlayers.enumerated()), id: \.element.persistentModelID) { index, player in
                            SavedPlayerCard(player: player, index: index)
                        }
                    }
                    .staggeredEntrance(visible: contentVisible, index: 1)
                }

                if !completedGames.isEmpty {
                    HomeStatsSection(sessions: completedGames)
                        .staggeredEntrance(visible: contentVisible, index: 3)
                }
            }
            .padding(.horizontal, AppTheme.spacingMedium)
            .padding(.top, AppTheme.spacingSmall)
            .padding(.bottom, AppTheme.spacingXLarge)
            .pipCountPageContent()
            .pipCountScrollContent()
        }
        .accessibilityIdentifier("players_content_scroll")
        .appBackground()
        .navigationTitle("")
        .toolbar(horizontalSizeClass == .regular ? .visible : .hidden, for: .navigationBar)
        .sheet(isPresented: $showAddPlayer) {
            AddSavedPlayerSheet()
        }
        .onAppear { contentVisible = true }
        }
    }

    private func tableOverview(wide: Bool) -> some View {
        let activeGame = allGames.first { !$0.isComplete }
        let comparableGames = completedGames.filter { $0.gameType == .generic }
        let scores = comparableGames.flatMap { session in
            session.players.map { $0.totalScore(in: session) }
        }
        let hasComparableScores = !completedGames.isEmpty && comparableGames.count == completedGames.count
            && Set(comparableGames.map(\.winConditionRaw)).count == 1
        let bestScore = hasComparableScores
            ? (comparableGames.first?.winCondition == .lowestScore ? scores.min() : scores.max())
            : nil
        let minutes = completedGames.reduce(0) { total, session in
            total + max(0, Int((session.completedAt?.timeIntervalSince(session.createdAt) ?? 0) / 60))
        }
        let items: [(String, String)] = [
            ("games finished", "\(completedGames.count)"),
            ("current round", activeGame.map { "\($0.currentRoundNumber)" } ?? "—"),
            ("best recorded score", bestScore.map(String.init) ?? "—"),
            ("minutes recorded", "\(minutes)")
        ]
        return VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
            Text("the table so far")
                .font(AppFonts.display)
                .foregroundStyle(PipColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppTheme.spacing8), count: wide ? 4 : 2), spacing: AppTheme.spacing8) {
                ForEach(items, id: \.0) { item in
                    VStack(alignment: .leading, spacing: AppTheme.spacing4) {
                        Text(item.1).font(AppFonts.scoreDisplay)
                        Text(item.0).font(PipFont.font(.footnote))
                    }
                    .foregroundStyle(PipColor.textPrimary)
                    .padding(AppTheme.spacingMedium)
                    .frame(maxWidth: .infinity, minHeight: 95, alignment: .leading)
                    .background(PipColor.surfaceSunken)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var playerColumns: [GridItem] {
        horizontalSizeClass == .regular
            ? [GridItem(.flexible()), GridItem(.flexible())]
            : [GridItem(.flexible())]
    }

}


private struct AddSavedPlayerSheet: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var savedPlayers: [SavedPlayer]

    @State private var playerName = ""
    @State private var saveError: String?
    @FocusState private var isNameFocused: Bool

    private var trimmedName: String {
        playerName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var isDuplicate: Bool {
        savedPlayers.contains { $0.name.caseInsensitiveCompare(trimmedName) == .orderedSame }
    }

    private var canSave: Bool {
        !trimmedName.isEmpty && !isDuplicate
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
                AppTextField("player name", text: $playerName, style: .playerName) {
                    $0.autocorrectionDisabled().focused($isNameFocused)
                }
                    .accessibilityIdentifier("add_saved_player_name_field")

                if isDuplicate {
                    Text("that name is already saved")
                        .font(PipFont.font(.body, weight: .semibold))
                        .foregroundStyle(PipColor.textDanger)
                }
            }
            .padding(AppTheme.spacingMedium)
            .navigationTitle("add player")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("save") { savePlayer() }
                        .disabled(!canSave)
                        .accessibilityIdentifier("add_saved_player_save_button")
                }
            }
            .alert(
                "couldn’t save player",
                isPresented: Binding(
                    get: { saveError != nil },
                    set: { if !$0 { saveError = nil } }
                )
            ) {
                Button("ok", role: .cancel) { saveError = nil }
            } message: {
                Text(saveError ?? "please try again")
            }
            .onAppear { isNameFocused = true }
        }
        .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.medium, .large])
    }

    private func savePlayer() {
        let saved = SavedPlayer(
            name: trimmedName,
            colorIndex: Int.random(in: 0..<PlayerColors.palette.count)
        )
        modelContext.insert(saved)

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveError = error.localizedDescription
        }
    }
}
