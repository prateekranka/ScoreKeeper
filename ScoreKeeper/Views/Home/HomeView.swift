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
                VStack(spacing: 4) {
                    HomeHeader(onSettings: { router.push(.legalSupport) }, onTool: { selectedTool = $0 })
                        .pipCountRailHeader()
                        .staggeredEntrance(visible: sectionsVisible, index: 0)

                    if let trialEnd = storeManager.entitlement.trialEnd, trialEnd > Date() {
                        let days = max(1, Int(ceil(trialEnd.timeIntervalSinceNow / 86_400)))
                        Text("\(days) \(days == 1 ? "day" : "days") left in your trial")
                            .font(MallowFont.font(.caption))
                            .foregroundStyle(ClubhouseTheme.ink)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 3)
                            .overlay(Rectangle().stroke(ClubhouseTheme.ink, lineWidth: 1))
                            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                            .padding(.horizontal, 20)
                            .background(ClubhouseTheme.paperCard)
                    }

                    responsiveDashboard(availableWidth: proxy.size.width)
                }
                .background(Color(light: 0x141414, dark: 0x101010))
                .frame(minHeight: proxy.size.height, alignment: .top)
                .background(ClubhouseTheme.paper)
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
        let layout = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: rebuilt ? 16 : 4)) : AnyLayout(VStackLayout(spacing: 4))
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
                        onSeeAll: { router.selectedTab = .history }
                    )
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(rebuilt ? ClubhouseTheme.paperCard : ClubhouseTheme.paper, in: RoundedRectangle(cornerRadius: rebuilt ? 28 : 0))
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, rebuilt ? 16 : 0)
        .background(rebuilt ? ClubhouseTheme.paper : Color(light: 0x141414, dark: 0x101010))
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
        HStack(spacing: 10) {
            VStack(spacing: 2) {
                HStack(spacing: 2) {
                    Rectangle().fill(ClubhouseTheme.red)
                    Circle().fill(ClubhouseTheme.blue)
                }
                HStack(spacing: 2) {
                    Rectangle().fill(ClubhouseTheme.yellow)
                    Circle().fill(ClubhouseTheme.ink)
                }
            }
            .frame(width: 18, height: 18)
            .accessibilityHidden(true)
            Text("pipcount")
                .font(AppFonts.title)
                .foregroundStyle(ClubhouseTheme.ink)
            Spacer()
            Text("game night")
                .font(AppFonts.label)
                .foregroundStyle(ClubhouseTheme.ink)
            Menu {
                Button("settings", systemImage: "gearshape", action: onSettings)
                    .accessibilityIdentifier("legal_support_button")
                Button("pick a starter", systemImage: "shuffle") { onTool(.starter) }
                Button("undo a round", systemImage: "arrow.uturn.backward") { onTool(.undo) }
            } label: {
                Image(systemName: "gearshape")
                    .frame(width: 44, height: 44)
            }
            .foregroundStyle(ClubhouseTheme.ink)
            .accessibilityLabel("settings and tools")
            .accessibilityIdentifier("home_options_button")
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .background(ClubhouseTheme.paper)
    }
}

private struct HomeEmptyHero: View {
    let wide: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                Text("your table is ready")
                    .font(MallowFont.font(.subheadline, weight: .bold))
                Text("start a game")
                    .font(AppFonts.hero)
                HStack {
                    Text("make a night of it")
                    Image(systemName: "plus")
                }
                .font(MallowFont.font(.subheadline, weight: .bold))
            }
            .foregroundStyle(wide ? ClubhouseTheme.ink : ClubhouseTheme.onPrimary)
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: wide ? 208 : 145, alignment: .leading)
            .background(wide ? ClubhouseTheme.sky : ClubhouseTheme.red, in: UnevenRoundedRectangle(topLeadingRadius: wide ? 28 : 0, bottomLeadingRadius: wide ? 28 : 0, bottomTrailingRadius: wide ? 28 : 56, topTrailingRadius: wide ? 28 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityIdentifier("new_game_button")
    }
}

private struct HomeEmptyGames: View {
    let wide: Bool
    let rebuilt: Bool
    let hasActiveGame: Bool
    var body: some View {
        VStack(spacing: 8) {
            if !rebuilt { Image("WelcomeDie")
                .resizable()
                .scaledToFit()
                .frame(width: wide ? 70 : 130, height: wide ? 70 : 130)
                .accessibilityHidden(true) }
            Text("no games yet")
                .font(AppFonts.title)
            Text("finished games will live here")
                .font(MallowFont.font(.subheadline))
        }
        .foregroundStyle(ClubhouseTheme.ink)
        .frame(maxWidth: .infinity, minHeight: wide ? 170 : (hasActiveGame ? 320 : 380), alignment: rebuilt ? .topLeading : (wide ? .center : .bottom))
        .padding(16)
        .background(rebuilt ? ClubhouseTheme.paperCard : ClubhouseTheme.paper, in: RoundedRectangle(cornerRadius: rebuilt ? 28 : 0))
    }
}

private struct NewGameButton: View {
    let wide: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text("start a game").font(AppFonts.headline)
                Spacer()
                Image(systemName: "plus").font(.system(size: 22))
            }
            .foregroundStyle(wide ? ClubhouseTheme.onPrimary : ClubhouseTheme.ink)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(wide ? ClubhouseTheme.blue : ClubhouseTheme.paperCard, in: RoundedRectangle(cornerRadius: wide ? 18 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("new_game_button")
    }
}

// MARK: - Active games

private struct HomeActiveGamesSection: View {
    let sessions: [GameSession]
    let wide: Bool
    let onGameTap: (GameSession) -> Void
    let onDelete: (GameSession) -> Void

    var body: some View {
        VStack(spacing: 5) {
            ScrollView(.horizontal) {
                HStack(spacing: 5) {
                    ForEach(sessions) { session in
                        ActiveGameRow(session: session, wide: wide, onResume: { onGameTap(session) }, onDelete: { onDelete(session) })
                            .containerRelativeFrame(.horizontal, count: 8, span: sessions.count > 1 ? 7 : 8, spacing: 5)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .accessibilityIdentifier("active_games_carousel")
        }
        .accessibilityIdentifier("active_games_list")
    }

}

private struct ActiveGameRow: View {
    let session: GameSession
    let wide: Bool
    let onResume: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let engine = GameEngineFactory.engine(for: session.gameType)
        let leaders = engine.rankedPlayers(session: session).filter { engine.rank(of: $0, in: session) == 1 }
        Button(action: onResume) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(session.gameType.displayName.lowercased()) · round \(session.currentRoundNumber)")
                    .font(MallowFont.font(.subheadline, weight: .bold))
                    .accessibilityIdentifier("active_title_\(session.id.uuidString)")
                Text("resume game").font(AppFonts.hero)
                if let leader = leaders.first, !session.rounds.isEmpty {
                    Text(leaders.count == 1 ? "↑ \(leader.name.lowercased()) leads with \(leader.totalScore(in: session))" : "scores are tied")
                        .font(MallowFont.font(.subheadline, weight: .bold))
                        .accessibilityIdentifier("active_status_\(session.id.uuidString)")
                }
                Text("back to the table →").font(MallowFont.font(.subheadline, weight: .bold))
            }
            .foregroundStyle(wide ? ClubhouseTheme.ink : ClubhouseTheme.onPrimary)
            .padding(24)
            .frame(maxWidth: .infinity, minHeight: wide ? 208 : 145, alignment: .leading)
            .background(wide ? ClubhouseTheme.sky : ClubhouseTheme.blue, in: UnevenRoundedRectangle(topLeadingRadius: wide ? 28 : 0, bottomLeadingRadius: wide ? 28 : 0, bottomTrailingRadius: wide ? 28 : 56, topTrailingRadius: wide ? 28 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("active_game_\(session.id.uuidString)")
        .contextMenu {
            Button("delete game", systemImage: "trash", role: .destructive, action: onDelete)
                .accessibilityIdentifier("delete_active_game_\(session.id.uuidString)")
        }
    }
}

// MARK: - Dashboard, history, stats

struct HomeRecentGamesSection: View {
    let sessions: [GameSession]
    let onGameTap: (PersistentIdentifier) -> Void
    let onSeeAll: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            HStack {
                Text("recent games")
                    .columnHeaderStyle()
                Spacer()
                if !sessions.isEmpty {
                    Button("see all", action: onSeeAll)
                        .font(MallowFont.font(.body, weight: .semibold))
                        .foregroundStyle(ClubhouseTheme.felt)
                        .accessibilityIdentifier("see_all_button")
                }
            }

            ForEach(sessions.prefix(5)) { session in
                Button {
                    onGameTap(session.persistentModelID)
                } label: {
                    RecentGameRow(session: session)
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
    }
}

private struct RecentGameRow: View {
    let session: GameSession
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var resultText: String? {
        let engine = GameEngineFactory.engine(for: session.gameType)
        let winnerIDs = engine.winners(session: session)
        guard !winnerIDs.isEmpty else { return "no winner" }

        let names = session.players
            .filter { winnerIDs.contains($0.id) }
            .map(\.name)

        return names.count == 1 ? "\(names[0]) won" : "\(names.joined(separator: " & ")) won"
    }

    private var winner: Player? {
        let winnerIDs = GameEngineFactory.engine(for: session.gameType).winners(session: session)
        return session.players.first { winnerIDs.contains($0.id) }
    }

    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(session.gameType.displayName.lowercased())
                        .font(AppFonts.headline)
                        .foregroundStyle(ClubhouseTheme.ink)
                        .accessibilityIdentifier("recent_game_title_\(session.gameType.rawValue)")
                    Spacer()
                }

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 3) {
                        resultLabel
                        completedDateLabel
                    }
                } else {
                    HStack {
                        resultLabel
                        Spacer(minLength: AppTheme.spacingSmall)
                        completedDateLabel
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 56)
        .overlay(alignment: .bottom) {
            Rectangle().fill(ClubhouseTheme.rule).frame(height: 1)
        }
    }

    private var resultLabel: some View {
        HStack(spacing: 6) {
            if let winner {
                BauhausPlayerShape(colorIndex: winner.colorIndex, size: 10)
                    .accessibilityHidden(true)
            }
            Text(resultText ?? session.players.count.quantityText("player"))
                .font(AppFonts.label)
                .foregroundStyle(ClubhouseTheme.ink)
        }
    }

    @ViewBuilder
    private var completedDateLabel: some View {
        if let date = session.completedAt {
            Text(date.formatted(.dateTime.weekday(.abbreviated)).lowercased())
                .font(MallowFont.font(.caption))
        }
    }
}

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

private struct QuietLinkRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack {
            Label(title, systemImage: systemImage)
                .font(MallowFont.font(.body, weight: .semibold))
                .foregroundStyle(ClubhouseTheme.ink)
            Spacer()
            Image(systemName: "chevron.right")
                .font(MallowFont.font(.body))
                .foregroundStyle(ClubhouseTheme.inkMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .padding(.vertical, AppTheme.spacingSmall)
        .overlay(alignment: .bottom) {
            Rectangle().fill(ClubhouseTheme.rule).frame(height: 1)
        }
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
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: columns), spacing: 5) {
            ForEach([HomeTool.timer, .dice]) { tool in
                HomeToolButton(tool: tool, timer: timer, wide: wide) { selectedTool = tool }
            }
        }
    }

}

private struct HomeToolButton: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let tool: HomeTool
    let timer: GameNightTimer
    let wide: Bool
    let action: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
        let running = tool == .timer && timer.endDate != nil && timer.remaining(at: context.date) > 0
        Button(action: action) {
            Group {
                if wide {
                    HStack {
                        Text(tool.title).font(AppFonts.headline)
                        Spacer(minLength: 4)
                        if tool == .timer {
                            ZStack {
                                Circle().stroke(ClubhouseTheme.red, lineWidth: 4)
                                if running {
                                    Text(timer.formatted(at: context.date))
                                        .font(MallowFont.font(.caption, weight: .bold))
                                } else {
                                    Image(systemName: "timer").font(.system(size: 13))
                                }
                            }
                            .frame(width: 48, height: 48)
                        } else {
                            PipCountDie(value: 3, rollCount: 0)
                                .scaleEffect(0.46)
                                .frame(width: 55, height: 55)
                                .accessibilityHidden(true)
                        }
                    }
                    .foregroundStyle(ClubhouseTheme.ink)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .background(ClubhouseTheme.paperCard, in: RoundedRectangle(cornerRadius: 18))
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: tool.systemImage)
                            .font(.system(size: 19, weight: .regular))
                            .accessibilityHidden(true)
                        Spacer(minLength: 0)
                        VStack(alignment: .trailing, spacing: 0) {
                            Text(tool.title).font(MallowFont.font(.subheadline, weight: .bold))
                            if running {
                                Text(timer.formatted(at: context.date))
                                    .font(MallowFont.font(.caption, weight: .bold))
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(running ? ClubhouseTheme.onYellow : ClubhouseTheme.ink)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(running ? ClubhouseTheme.yellow : ClubhouseTheme.paperCard)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(running ? "timer, \(timer.formatted(at: context.date)) remaining" : tool.accessibilityLabel)
        }
    }

}

private enum HomeTool: String, CaseIterable, Identifiable {
    case timer
    case dice
    case starter
    case undo

    var id: String { rawValue }

    var title: String {
        switch self {
        case .timer: return "timer"
        case .dice: return "dice"
        case .starter: return "starter"
        case .undo: return "undo"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .timer: return "open game timer"
        case .dice: return "roll dice"
        case .starter: return "pick a random starter"
        case .undo: return "learn about undo"
        }
    }

    var systemImage: String {
        switch self {
        case .timer: return "timer"
        case .dice: return "die.face.5"
        case .starter: return "shuffle"
        case .undo: return "arrow.uturn.backward.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .timer: return ClubhouseTheme.red
        case .dice: return ClubhouseTheme.yellow
        case .starter: return ClubhouseTheme.green
        case .undo: return ClubhouseTheme.blue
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
                        .stroke(ClubhouseTheme.ink.opacity(0.16), lineWidth: 1)
                        .frame(width: 118, height: 118)

                    Rectangle()
                        .fill(tool.tint)
                        .frame(width: 72, height: 72)
                        .rotationEffect(.degrees(tool == .starter ? 45 : 0))

                    Image(systemName: tool.systemImage)
                        .font(MallowFont.font(size: 34, weight: .bold))
                        .foregroundStyle(ClubhouseTheme.onButton(tool.tint))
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
            AppActionButton(role: .primary(ClubhouseTheme.blue)) {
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

                AppActionButton(role: .primary(tool.tint), action: pickStarter) {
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
                VStack(alignment: .leading, spacing: 16) {
                    tableOverview(wide: geometry.size.width >= 600 && !dynamicTypeSize.isAccessibilitySize)
                        .pipCountRailHeader()
                        .staggeredEntrance(visible: contentVisible, index: 0)
                    Spacer(minLength: 24)
                    Text("history and stats stay open after the trial")
                        .font(MallowFont.font(.caption))
                        .foregroundStyle(ClubhouseTheme.inkMuted)
                }
                .frame(minHeight: max(0, geometry.size.height - 48), alignment: .topLeading)

                AppActionButton(role: .primary(ClubhouseTheme.blue)) {
                    showAddPlayer = true
                } label: {
                    Text("add player")
                }
                .accessibilityIdentifier("add_new_player_button")
                .staggeredEntrance(visible: contentVisible, index: 2)

                Text("saved players")
                    .columnHeaderStyle()
                    .foregroundStyle(ClubhouseTheme.blue)

                if savedPlayers.isEmpty {
                    VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                        Text("no players saved yet")
                            .font(AppFonts.title)
                            .foregroundStyle(ClubhouseTheme.ink)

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
        return VStack(alignment: .leading, spacing: 16) {
            Text("the table so far")
                .font(AppFonts.display)
                .foregroundStyle(ClubhouseTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: wide ? 4 : 2), spacing: 8) {
                ForEach(items, id: \.0) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.1).font(AppFonts.scoreDisplay)
                        Text(item.0).font(MallowFont.font(.footnote))
                    }
                    .foregroundStyle(ClubhouseTheme.ink)
                    .padding(16)
                    .frame(maxWidth: .infinity, minHeight: 95, alignment: .leading)
                    .background(ClubhouseTheme.paperSunken)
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

private struct SavedPlayerCard: View {
    @Environment(NavigationRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.pipCountRailInset) private var railInset
    let player: SavedPlayer
    let index: Int

    var body: some View {
        Button {
            router.push(.playerStats(player.name))
        } label: {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                        playerName
                            .frame(maxWidth: .infinity, alignment: .leading)

                        HStack(spacing: AppTheme.spacingMedium) {
                            BauhausPlayerShape(colorIndex: player.colorIndex, size: 44)
                            gamesPlayed
                            Spacer(minLength: 0)
                            disclosureIndicator
                        }
                    }
                } else {
                    HStack(spacing: AppTheme.spacingMedium) {
                        BauhausPlayerShape(colorIndex: player.colorIndex, size: railInset > 0 ? 34 : 44)

                        VStack(alignment: .leading, spacing: 3) {
                            playerName
                            gamesPlayed
                        }

                        Spacer()
                        disclosureIndicator
                    }
                }
            }
            .padding(railInset > 0 ? 12 : AppTheme.spacingMedium)
            .frame(minHeight: railInset > 0 ? 68 : 78)
            .contentShape(Rectangle())
            .scorecardSurface(cornerRadius: AppTheme.cornerRadiusMedium, isInteractive: true)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityIdentifier("saved_player_\(player.name)")
    }

    private var playerName: some View {
        Text(player.displayName)
            .font(AppFonts.headline)
            .foregroundStyle(ClubhouseTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("saved_player_name_\(player.name)")
    }

    private var gamesPlayed: some View {
        Text(player.gamesPlayed.quantityText("game"))
            .font(AppFonts.label)
            .foregroundStyle(ClubhouseTheme.inkMuted)
    }

    private var disclosureIndicator: some View {
        Image(systemName: "chevron.right")
            .font(MallowFont.font(.body, weight: .bold))
            .foregroundStyle(ClubhouseTheme.inkMuted)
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
                TextField("player name", text: $playerName)
                    .font(AppFonts.headline)
                    .foregroundStyle(ClubhouseTheme.ink)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                    .focused($isNameFocused)
                    .padding(.horizontal, AppTheme.spacingSmall)
                    .padding(.vertical, 12)
                    .background(ClubhouseTheme.paperCard)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(ClubhouseTheme.rule).frame(height: 1)
                    }
                    .accessibilityIdentifier("add_saved_player_name_field")

                if isDuplicate {
                    Text("that name is already saved")
                        .font(MallowFont.font(.body, weight: .semibold))
                        .foregroundStyle(ClubhouseTheme.red)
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
