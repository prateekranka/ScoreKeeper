import SwiftData
import SwiftUI

struct HeadToHeadView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(NavigationRouter.self) private var router

    @Query(sort: \GameSession.createdAt, order: .reverse)
    private var allSessions: [GameSession]

    @State private var playerA = ""
    @State private var playerB = ""
    @State private var expandedKeys: Set<String> = []
    @State private var contentVisible = false

    private var completedSessions: [GameSession] {
        allSessions.filter(\.isComplete)
    }

    private var playerNames: [String] {
        StatsCalculator.allPlayerNames(from: completedSessions)
    }

    private var records: [H2HRecord] {
        guard !playerA.isEmpty, !playerB.isEmpty, !playerA.matchesPlayerName(playerB) else { return [] }
        return StatsCalculator.headToHeadByGameType(playerA, vs: playerB, sessions: completedSessions)
    }

    private var hasValidSelection: Bool {
        !playerA.isEmpty && !playerB.isEmpty && !playerA.matchesPlayerName(playerB)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppTheme.spacingLarge) {
                comparisonHero
                    .pipCountRailHeader()
                    .staggeredEntrance(visible: contentVisible, index: 0)

                selectionPanel
                    .staggeredEntrance(visible: contentVisible, index: 1)

                comparisonContent
                    .staggeredEntrance(visible: contentVisible, index: 2)
            }
            .padding(.horizontal, AppTheme.spacingMedium)
            .padding(.top, AppTheme.spacingSmall)
            .padding(.bottom, AppTheme.spacingLarge)
            .pipCountPageContent(maxWidth: 1_080)
            .pipCountScrollContent()
        }
        .appBackground()
        .navigationTitle("head to head")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            contentVisible = true
        }
        .onChange(of: playerA) { _, _ in
            expandedKeys = []
            if playerA.matchesPlayerName(playerB) {
                playerB = ""
            }
        }
        .onChange(of: playerB) { _, _ in
            expandedKeys = []
        }
    }

    private var comparisonHero: some View {
        Group {
            if horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize {
                HStack(alignment: .center, spacing: AppTheme.spacingXXLarge) {
                    heroCopy
                        .frame(maxWidth: 400, alignment: .leading)

                    PipCountGeometricArtwork(scene: .roster)
                        .frame(maxWidth: 500)
                        .frame(height: 300)
                }
            } else {
                HStack(alignment: .center, spacing: AppTheme.spacingMedium) {
                    heroCopy
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if !dynamicTypeSize.isAccessibilitySize {
                        PipCountGeometricArtwork(scene: .roster)
                            .frame(width: 170, height: 174)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var heroCopy: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            Text("head\nto head")
                .font(AppFonts.hero)
                .foregroundStyle(PipColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Rectangle()
                .fill(PipColor.tintRed)
                .frame(width: 82, height: 4)
                .padding(.top, AppTheme.spacing4)
        }
    }

    private var selectionPanel: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
            VStack(alignment: .leading, spacing: AppTheme.spacing3) {
                Text("choose the matchup")
                    .font(AppFonts.title)
                    .foregroundStyle(PipColor.textPrimary)

            }

            let layout = horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(HStackLayout(spacing: AppTheme.spacingMedium))
                : AnyLayout(VStackLayout(spacing: AppTheme.spacingSmall))

            layout {
                playerPicker(
                    title: "player one",
                    selection: $playerA,
                    names: playerNames,
                    colorIndex: 0
                )

                matchDivider

                playerPicker(
                    title: "player two",
                    selection: $playerB,
                    names: playerNames.filter { !$0.matchesPlayerName(playerA) },
                    colorIndex: 1
                )
            }
        }
        .padding(AppTheme.spacingLarge)
        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge, isInteractive: true)
    }

    private func playerPicker(
        title: String,
        selection: Binding<String>,
        names: [String],
        colorIndex: Int
    ) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing7) {
            HStack(spacing: AppTheme.spacing7) {
                PlayerColorPip(colorIndex: colorIndex, size: 16)
                Text(title)
                    .columnHeaderStyle()
            }

            AppPicker(title: title, selection: selection) {
                Text("select a player").tag("")
                ForEach(names, id: \.self) { name in
                    Text(name).tag(name)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var matchDivider: some View {
        ZStack {
            Circle()
                .fill(PipColor.tintYellow)
                .frame(width: 42, height: 42)

            Text("vs")
                .font(PipFont.font(.body, weight: .black))
                .foregroundStyle(PipColor.textOnHighlight)
        }
        .frame(minWidth: 48, minHeight: 48)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var comparisonContent: some View {
        if records.isEmpty {
            emptyComparison
        } else {
            LazyVGrid(columns: recordColumns, spacing: AppTheme.spacingMedium) {
                ForEach(records, id: \.id) { record in
                    recordCard(record)
                }
            }
        }
    }

    private var recordColumns: [GridItem] {
        if horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize {
            return [
                GridItem(.flexible(), spacing: AppTheme.spacingMedium, alignment: .top),
                GridItem(.flexible(), spacing: AppTheme.spacingMedium, alignment: .top)
            ]
        }

        return [GridItem(.flexible(), alignment: .top)]
    }

    private var emptyComparison: some View {
        VStack(spacing: AppTheme.spacingMedium) {
            PipCountGeometricArtwork(
                scene: hasValidSelection ? .homeEmpty : .roster,
                ambientMotion: false
            )
            .frame(width: 210, height: 180)

            Text(hasValidSelection ? "no games together" : "choose two players")
                .font(AppFonts.title)
                .foregroundStyle(PipColor.textPrimary)

        }
        .frame(maxWidth: .infinity)
        .padding(AppTheme.spacingLarge)
        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge)
    }

    private func recordCard(_ record: H2HRecord) -> some View {
        VStack(spacing: AppTheme.spacingMedium) {
            HStack(alignment: .center, spacing: AppTheme.spacingSmall) {
                GameTypeArtwork(gameType: record.gameType ?? .generic)
                    .frame(width: 54, height: 54)
                    .background(PipColor.surfaceSunken, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))

                VStack(alignment: .leading, spacing: AppTheme.spacing2) {
                    Text(record.gameType?.displayName ?? "all games")
                        .font(AppFonts.headline)
                        .foregroundStyle(PipColor.textPrimary)
                        .lineLimit(1)

                    Text(record.gamesTogether.quantityText("game") + " together")
                        .font(AppFonts.label)
                        .foregroundStyle(PipColor.textSecondary)
                }

                Spacer()
            }

            winSummary(record)
            winBar(record)

            VStack(spacing: AppTheme.spacingSmall) {
                playerDisclosure(record.playerA, record: record, colorIndex: 0)
                expandableGames(for: record.playerA, record: record)
                playerDisclosure(record.playerB, record: record, colorIndex: 1)
                expandableGames(for: record.playerB, record: record)
            }
        }
        .padding(AppTheme.spacingMedium)
        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge)
    }

    private func winSummary(_ record: H2HRecord) -> some View {
        HStack(spacing: AppTheme.spacingNone) {
            playerWinColumn(
                name: record.playerA,
                wins: record.aWins,
                rate: record.aWinRate,
                colorIndex: 0
            )

            matchDivider
                .padding(.horizontal, AppTheme.spacing4)

            playerWinColumn(
                name: record.playerB,
                wins: record.bWins,
                rate: record.bWinRate,
                colorIndex: 1
            )
        }
    }

    private func playerWinColumn(name: String, wins: Int, rate: Double, colorIndex: Int) -> some View {
        Button {
            router.push(.playerStats(name))
        } label: {
            VStack(spacing: AppTheme.spacing4) {
                HStack(spacing: AppTheme.spacingXSmall) {
                    PlayerColorPip(colorIndex: colorIndex, size: 15)

                    Text(name)
                        .font(PipFont.font(.body, weight: .bold))
                        .foregroundStyle(PipColor.textPrimary)
                        .lineLimit(1)
                }

                Text("\(wins)")
                    .font(AppFonts.scoreMedium)
                    .monospacedDigit()
                    .foregroundStyle(PipColor.textPrimary)

                Text("\(wins.quantityText("win")) • \(String(format: "%.0f%%", rate * 100))")
                    .font(AppFonts.label)
                    .foregroundStyle(PipColor.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("\(name), \(wins.quantityText("win")), \(String(format: "%.0f percent", rate * 100))")
        .accessibilityHint("Opens player stats")
        .accessibilityIdentifier("player_stats_\(name)")
    }

    private func winBar(_ record: H2HRecord) -> some View {
        GeometryReader { proxy in
            let totalWins = record.aWins + record.bWins
            let aFraction = totalWins > 0 ? CGFloat(record.aWins) / CGFloat(totalWins) : 0.5
            let gap: CGFloat = 5
            let availableWidth = max(proxy.size.width - gap, 0)

            HStack(spacing: gap) {
                Rectangle()
                    .fill(PipColor.tintBlue)
                    .frame(width: max(availableWidth * aFraction, totalWins == 0 ? availableWidth / 2 : 5))

                Rectangle()
                    .fill(PipColor.tintRed)
                    .frame(width: max(availableWidth * (1 - aFraction), totalWins == 0 ? availableWidth / 2 : 5))
            }
            .clipShape(Capsule())
            .animation(reduceMotion ? AppMotion.fade : AppMotion.state, value: aFraction)
        }
        .frame(height: 18)
        .accessibilityHidden(true)
    }

    private func playerDisclosure(
        _ name: String,
        record: H2HRecord,
        colorIndex: Int
    ) -> some View {
        Button {
            toggleExpanded(player: name, record: record)
        } label: {
            HStack(spacing: AppTheme.spacingSmall) {
                PlayerColorPip(colorIndex: colorIndex, size: 14)

                Text(name)
                    .font(PipFont.font(.body, weight: .semibold))
                    .foregroundStyle(PipColor.textPrimary)
                    .lineLimit(1)

                Spacer()

                Text("recent games")
                    .font(AppFonts.label)
                    .foregroundStyle(PipColor.textSecondary)

                Image(systemName: isExpanded(player: name, record: record) ? "chevron.down" : "chevron.right")
                    .font(PipFont.font(.body, weight: .bold))
                    .foregroundStyle(PipColor.textSecondary)
            }
            .padding(.horizontal, AppTheme.spacingSmall)
            .frame(minHeight: 48)
            .background(PipColor.surfaceSunken, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("\(name) recent \(record.gameType?.displayName ?? "games")")
    }

    @ViewBuilder
    private func expandableGames(for player: String, record: H2HRecord) -> some View {
        if isExpanded(player: player, record: record), let gameType = record.gameType {
            let games = StatsCalculator.gamesBetween(
                record.playerA,
                and: record.playerB,
                gameType: gameType,
                sessions: completedSessions
            )

            VStack(alignment: .leading, spacing: AppTheme.spacingXSmall) {
                ForEach(games.prefix(5)) { session in
                    Button {
                        router.push(.gameDetail(session.persistentModelID))
                    } label: {
                        recentGameRow(session, highlightedPlayer: player)
                    }
                    .buttonStyle(PressableButtonStyle())
                }
            }
            .padding(.vertical, AppTheme.spacing4)
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }

    private func recentGameRow(_ session: GameSession, highlightedPlayer: String) -> some View {
        let engine = GameEngineFactory.engine(for: session.gameType)
        let winnerIDs = Set(engine.winners(session: session))
        let player = session.playersInSeatOrder.first {
            $0.name.caseInsensitiveCompare(highlightedPlayer) == .orderedSame
        }
        let isWinner = player.map { winnerIDs.contains($0.id) } ?? false
        let outcome = isWinner ? "win" : winnerIDs.isEmpty ? "no winner" : "finished"

        return HStack(spacing: AppTheme.spacingSmall) {
            Rectangle()
                .fill(isWinner ? PipColor.accentSuccess : PipColor.textSecondary)
                .frame(width: 8, height: 8)
                .rotationEffect(.degrees(45))

            Text(ShortDate.string(from: session.completedAt ?? session.createdAt))
                .font(AppFonts.label)
                .foregroundStyle(PipColor.textSecondary)

            Spacer()

            Text(outcome)
                .font(PipFont.font(.body, weight: .bold))
                .foregroundStyle(isWinner ? PipColor.accentSuccess : PipColor.textSecondary)

            if let player {
                Text("\(player.totalScore(in: session))")
                    .font(AppFonts.scoreSmall)
                    .monospacedDigit()
                    .foregroundStyle(PipColor.textPrimary)
            }

            Image(systemName: "chevron.right")
                .font(PipFont.font(.body, weight: .bold))
                .foregroundStyle(PipColor.textSecondary)
        }
        .padding(.vertical, AppTheme.spacing8)
        .padding(.horizontal, AppTheme.spacingSmall)
        .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .strokeBorder(PipColor.borderHairline, lineWidth: 1)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func key(player: String, record: H2HRecord) -> String {
        "\(record.gameType?.rawValue ?? "all"):\(player)"
    }

    private func isExpanded(player: String, record: H2HRecord) -> Bool {
        expandedKeys.contains(key(player: player, record: record))
    }

    private func toggleExpanded(player: String, record: H2HRecord) {
        let expansionKey = key(player: player, record: record)

        withAnimation(reduceMotion ? AppMotion.fade : AppMotion.state) {
            if expandedKeys.contains(expansionKey) {
                expandedKeys.remove(expansionKey)
            } else {
                expandedKeys.insert(expansionKey)
            }
        }
    }
}
