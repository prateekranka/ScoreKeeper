import SwiftData
import SwiftUI

struct HomeEmptyHero: View {
    let wide: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: AppTheme.spacing12) {
                Text("your table is ready")
                    .font(PipFont.font(.subheadline, weight: .bold))
                Text("start a game")
                    .font(AppFonts.hero)
                HStack {
                    Text("make a night of it")
                    Image(systemName: "plus")
                }
                .font(PipFont.font(.subheadline, weight: .bold))
            }
            .foregroundStyle(wide ? PipColor.textPrimary : PipColor.textOnAccent)
            .padding(AppTheme.spacingMedium)
            .frame(maxWidth: .infinity, minHeight: wide ? 208 : 145, alignment: .leading)
            .background(wide ? PipColor.surfaceTint : PipColor.tintRed, in: UnevenRoundedRectangle(topLeadingRadius: wide ? AppTheme.cornerRadiusLarge : 0, bottomLeadingRadius: wide ? AppTheme.cornerRadiusLarge : 0, bottomTrailingRadius: wide ? AppTheme.cornerRadiusLarge : AppTheme.cornerRadius56, topTrailingRadius: wide ? AppTheme.cornerRadiusLarge : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityIdentifier("new_game_button")
    }
}

struct HomeEmptyGames: View {
    let wide: Bool
    let rebuilt: Bool
    let hasActiveGame: Bool
    var body: some View {
        VStack(spacing: AppTheme.spacing8) {
            if !rebuilt { Image("WelcomeDie")
                .resizable()
                .scaledToFit()
                .frame(width: wide ? 70 : 130, height: wide ? 70 : 130)
                .accessibilityHidden(true) }
            Text("no games yet")
                .font(AppFonts.title)
            Text("finished games will live here")
                .font(PipFont.font(.subheadline))
        }
        .foregroundStyle(PipColor.textPrimary)
        .frame(maxWidth: .infinity, minHeight: wide ? 170 : (hasActiveGame ? 320 : 380), alignment: rebuilt ? .topLeading : (wide ? .center : .bottom))
        .padding(AppTheme.spacingMedium)
        .background(rebuilt ? PipColor.surfaceCard : PipColor.surfacePage, in: RoundedRectangle(cornerRadius: rebuilt ? AppTheme.cornerRadiusLarge : 0))
    }
}

struct NewGameButton: View {
    let wide: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text("start a game").font(AppFonts.headline)
                Spacer()
                Image(systemName: "plus").font(AppFonts.systemFont(size: AppFonts.size22))
            }
            .foregroundStyle(wide ? PipColor.textOnAccent : PipColor.textPrimary)
            .padding(.horizontal, AppTheme.spacing20)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(wide ? PipColor.accentPrimary : PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: wide ? AppTheme.cornerRadiusMedium : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("new_game_button")
    }
}

struct ActiveGameRow: View {
    let session: GameSession
    let wide: Bool
    let onResume: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let engine = GameEngineFactory.engine(for: session.gameType)
        let leaders = engine.rankedPlayers(session: session).filter { engine.rank(of: $0, in: session) == 1 }
        Button(action: onResume) {
            VStack(alignment: .leading, spacing: AppTheme.spacing4) {
                Text("\(session.gameType.displayName.lowercased()) · round \(session.currentRoundNumber)")
                    .font(PipFont.font(.subheadline, weight: .bold))
                    .accessibilityIdentifier("active_title_\(session.id.uuidString)")
                Text("resume game").font(AppFonts.hero)
                if let leader = leaders.first, !session.rounds.isEmpty {
                    Text(leaders.count == 1 ? "↑ \(leader.name.lowercased()) leads with \(leader.totalScore(in: session))" : "scores are tied")
                        .font(PipFont.font(.subheadline, weight: .bold))
                        .accessibilityIdentifier("active_status_\(session.id.uuidString)")
                }
                Text("back to the table →").font(PipFont.font(.subheadline, weight: .bold))
            }
            .foregroundStyle(wide ? PipColor.textPrimary : PipColor.textOnAccent)
            .padding(AppTheme.spacingLarge)
            .frame(maxWidth: .infinity, minHeight: wide ? 208 : 145, alignment: .leading)
            .background(wide ? PipColor.surfaceTint : PipColor.tintBlue, in: UnevenRoundedRectangle(topLeadingRadius: wide ? AppTheme.cornerRadiusLarge : 0, bottomLeadingRadius: wide ? AppTheme.cornerRadiusLarge : 0, bottomTrailingRadius: wide ? AppTheme.cornerRadiusLarge : AppTheme.cornerRadius56, topTrailingRadius: wide ? AppTheme.cornerRadiusLarge : 0))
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
                        .font(PipFont.font(.body, weight: .semibold))
                        .foregroundStyle(PipColor.accentPrimary)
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

struct RecentGameRow: View {
    let session: GameSession
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var resultText: String? {
        let engine = GameEngineFactory.engine(for: session.gameType)
        let winnerIDs = engine.winners(session: session)
        guard !winnerIDs.isEmpty else { return "no winner" }

        let names = session.playersInSeatOrder
            .filter { winnerIDs.contains($0.id) }
            .map(\.name)

        return names.count == 1 ? "\(names[0]) won" : "\(names.joined(separator: " & ")) won"
    }

    private var winner: Player? {
        let winnerIDs = GameEngineFactory.engine(for: session.gameType).winners(session: session)
        return session.playersInSeatOrder.first { winnerIDs.contains($0.id) }
    }

    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            VStack(alignment: .leading, spacing: AppTheme.spacing3) {
                HStack {
                    Text(session.gameType.displayName.lowercased())
                        .font(AppFonts.headline)
                        .foregroundStyle(PipColor.textPrimary)
                        .accessibilityIdentifier("recent_game_title_\(session.gameType.rawValue)")
                    Spacer()
                }

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: AppTheme.spacing3) {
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
            Rectangle().fill(PipColor.borderHairline).frame(height: 1)
        }
    }

    private var resultLabel: some View {
        HStack(spacing: AppTheme.spacingXSmall) {
            if let winner {
                BauhausPlayerShape(colorIndex: winner.colorIndex, size: 10)
                    .accessibilityHidden(true)
            }
            Text(resultText ?? session.players.count.quantityText("player"))
                .font(AppFonts.label)
                .foregroundStyle(PipColor.textPrimary)
        }
    }

    @ViewBuilder
    private var completedDateLabel: some View {
        if let date = session.completedAt {
            Text(date.formatted(.dateTime.weekday(.abbreviated)).lowercased())
                .font(PipFont.font(.caption))
        }
    }
}

struct QuietLinkRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack {
            Label(title, systemImage: systemImage)
                .font(PipFont.font(.body, weight: .semibold))
                .foregroundStyle(PipColor.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(PipFont.font(.body))
                .foregroundStyle(PipColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .padding(.vertical, AppTheme.spacingSmall)
        .overlay(alignment: .bottom) {
            Rectangle().fill(PipColor.borderHairline).frame(height: 1)
        }
    }
}

struct SavedPlayerCard: View {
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

                        VStack(alignment: .leading, spacing: AppTheme.spacing3) {
                            playerName
                            gamesPlayed
                        }

                        Spacer()
                        disclosureIndicator
                    }
                }
            }
            .padding(railInset > 0 ? AppTheme.spacing12 : AppTheme.spacingMedium)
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
            .foregroundStyle(PipColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("saved_player_name_\(player.name)")
    }

    private var gamesPlayed: some View {
        Text(player.gamesPlayed.quantityText("game"))
            .font(AppFonts.label)
            .foregroundStyle(PipColor.textSecondary)
    }

    private var disclosureIndicator: some View {
        Image(systemName: "chevron.right")
            .font(PipFont.font(.body, weight: .bold))
            .foregroundStyle(PipColor.textSecondary)
    }
}

struct HomeToolButton: View {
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
                                Circle().stroke(PipColor.tintRed, lineWidth: 4)
                                if running {
                                    Text(timer.formatted(at: context.date))
                                        .font(PipFont.font(.caption, weight: .bold))
                                } else {
                                    Image(systemName: "timer").font(AppFonts.systemFont(size: AppFonts.size13))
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
                    .foregroundStyle(PipColor.textPrimary)
                    .padding(.horizontal, AppTheme.spacing14)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium))
                } else {
                    HStack(spacing: AppTheme.spacingSmall) {
                        Image(systemName: tool.systemImage)
                            .font(AppFonts.systemFont(size: AppFonts.size19, weight: .regular))
                            .accessibilityHidden(true)
                        Spacer(minLength: 0)
                        VStack(alignment: .trailing, spacing: AppTheme.spacingNone) {
                            Text(tool.title).font(PipFont.font(.subheadline, weight: .bold))
                            if running {
                                Text(timer.formatted(at: context.date))
                                    .font(PipFont.font(.caption, weight: .bold))
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(running ? PipColor.textOnHighlight : PipColor.textPrimary)
                    .padding(.horizontal, AppTheme.spacingMedium)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(running ? PipColor.accentHighlight : PipColor.surfaceCard)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(running ? "timer, \(timer.formatted(at: context.date)) remaining" : tool.accessibilityLabel)
        }
    }

}

enum HomeTool: String, CaseIterable, Identifiable {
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
        case .timer: return PipColor.tintRed
        case .dice: return PipColor.tintYellow
        case .starter: return PipColor.tintGreen
        case .undo: return PipColor.tintBlue
        }
    }
}

#if DEBUG
#Preview("Home empty hero") {
    HomeEmptyHero(wide: false, action: {})
}

#Preview("Home empty games") {
    HomeEmptyGames(wide: false, rebuilt: true, hasActiveGame: false)
}

#Preview("New game button") {
    NewGameButton(wide: false, action: {})
}

#Preview("Active game") {
    ActiveGameRow(session: GalleryFixture.session(), wide: false, onResume: {}, onDelete: {})
}

#Preview("Recent games section") {
    HomeRecentGamesSection(sessions: [GalleryFixture.session()], onGameTap: { _ in }, onSeeAll: {})
}

#Preview("Recent game row") {
    RecentGameRow(session: GalleryFixture.session())
}

#Preview("Quiet link") {
    QuietLinkRow(title: "head to head", systemImage: "arrow.left.arrow.right")
}

#Preview("Saved player card") {
    SavedPlayerCard(player: SavedPlayer(name: GalleryFixture.multilingualName, colorIndex: 3), index: 0)
        .environment(NavigationRouter())
}

#Preview("Home tool button") {
    HomeToolButton(tool: .timer, timer: .shared, wide: false) {}
}
#endif
