#if DEBUG
import SwiftUI

struct ComponentGallery: View {
    private enum Section: String, CaseIterable, Identifiable {
        case colors, typography, players, controls, scoring, games, navigation, motion, onboarding, feedback, adaptive, home, purchase

        var id: String { rawValue }

        var title: String {
            switch self {
            case .colors: "Colors"
            case .typography: "Type and spacing"
            case .players: "Player identity"
            case .controls: "Surfaces, actions and controls"
            case .scoring: "Scoring"
            case .games: "Game type tiles"
            case .navigation: "Tools, headers and navigation"
            case .motion: "Motion"
            case .onboarding: "Pip and onboarding"
            case .feedback: "Feedback states"
            case .adaptive: "Adaptive layout"
            case .home: "Home, history and settings"
            case .purchase: "Purchase"
            }
        }
    }

    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dynamicTypeSize) private var systemText
    @State private var jumpOpen = false
    @State private var jumpTarget: String?
    @State private var schemeOverride: ColorScheme?
    @State private var textOverride: DynamicTypeSize?
    @State private var playerCount = ProcessInfo.processInfo.arguments.contains("-gallery-15") ? 15 : 8
    @State private var toast: UndoToastItem?
    @State private var undoCount = 0
    @State private var toggle = false
    @State private var option = 1
    @State private var slider = 0.5
    @State private var tab = 1
    @State private var name = ""
    @State private var names: [String] = []
    @State private var hasInk = false
    @FocusState private var focusedPlayer: Int?

    private var playerBands: [ScoreBandData] {
        (1...playerCount).map { seat in
            ScoreBandData(
                id: seat,
                seat: seat,
                name: GalleryFixture.name(for: seat),
                total: seat == 1 ? -1_250 : 150 - seat * 7,
                delta: seat == 1 ? -15 : seat,
                isLeader: seat == 1,
                isTied: seat == 2,
                isCollapsed: seat > 2
            )
        }
    }

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: AppTheme.spacingLarge) {
                    galleryControls
                    ForEach(Section.allCases) { section in
                        VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
                            Text(section.title)
                                .font(AppFonts.title)
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityIdentifier(section == .feedback ? "component_gallery_feedback" : "component_gallery_section_\(section.id)")
                            sectionContent(section)
                        }
                        .id(section.id)
                    }
                    Text("end of gallery")
                        .font(AppFonts.caption)
                        .accessibilityIdentifier("component_gallery_end")
                }
                .padding(AppTheme.spacingMedium)
                .frame(maxWidth: .infinity, alignment: .top)
            }
            .accessibilityIdentifier("component_gallery_scroll")
            .safeAreaInset(edge: .top, spacing: AppTheme.spacingNone) {
                Button {
                    jumpOpen = true
                } label: {
                    Label("Jump to section", systemImage: "list.bullet")
                        .font(.body)
                        .frame(maxWidth: .infinity, minHeight: AppTheme.touchMinimum, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("component_gallery_jump")
                .padding(.horizontal, AppTheme.spacingMedium)
                .background(PipColor.surfacePage)
            }
            .sheet(isPresented: $jumpOpen, onDismiss: {
                guard let target = jumpTarget else { return }
                jumpTarget = nil
                scroll.scrollTo(target, anchor: .top)
            }) {
                VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                    Button("Open gallery controls") {
                        jumpTarget = "gallery-settings"
                        jumpOpen = false
                    }
                    .padding(.horizontal, AppTheme.spacingMedium)
                    .frame(minHeight: AppTheme.touchMinimum)

                    ScrollView {
                        VStack(alignment: .leading, spacing: AppTheme.spacingNone) {
                            ForEach(Section.allCases) { section in
                                Button {
                                    jumpTarget = section.id
                                    jumpOpen = false
                                } label: {
                                    Text("Open \(section.title)")
                                        .frame(maxWidth: .infinity, minHeight: AppTheme.touchMinimum, alignment: .leading)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("component_gallery_open_\(section.id)")
                            }
                        }
                        .padding(.horizontal, AppTheme.spacingMedium)
                    }
                    .accessibilityIdentifier("component_gallery_jump_list")
                }
                .padding(.vertical, AppTheme.spacingMedium)
                .presentationDetents([.large])
            }
        }
        .background(PipColor.surfacePage.ignoresSafeArea())
        .undoToast(item: $toast) { _ in undoCount += 1 }
        .onChange(of: playerCount, initial: true) { _, count in
            names = (1...count).map(GalleryFixture.name(for:))
        }
        .environment(\.colorScheme, schemeOverride ?? systemScheme)
        .environment(\.dynamicTypeSize, textOverride ?? systemText)
    }

    private var galleryControls: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            Text("component gallery")
                .font(AppFonts.title)
                .accessibilityIdentifier("component_gallery_title")

            AppToggle("Dark appearance", isOn: Binding(
                get: { (schemeOverride ?? systemScheme) == .dark },
                set: { schemeOverride = $0 ? .dark : .light }
            ))
            .accessibilityIdentifier("component_gallery_appearance")

            AppSegmentedControl(title: "Text size", selection: Binding(
                get: { textOverride ?? systemText },
                set: { textOverride = $0 }
            )) {
                Text("Default text").tag(DynamicTypeSize.large)
                Text("Large text").tag(DynamicTypeSize.xxxLarge)
                Text("Largest text").tag(DynamicTypeSize.accessibility5)
            }
            .accessibilityIdentifier("component_gallery_text_size")

            AppSegmentedControl(title: "Players", selection: $playerCount) {
                Text("1 player").tag(1)
                Text("8 players").tag(8)
                Text("15 players").tag(15)
            }
            .accessibilityIdentifier("component_gallery_player_count")
        }
        .id("gallery-settings")
    }

    @ViewBuilder
    private func sectionContent(_ section: Section) -> some View {
        switch section {
        case .colors: colors
        case .typography: typography
        case .players: identity
        case .controls: controls
        case .scoring: scoring
        case .games: gameTiles
        case .navigation: navigation
        case .motion: motion
        case .onboarding: onboarding
        case .feedback: feedback
        case .adaptive: adaptive
        case .home: home
        case .purchase: purchase
        }
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacing8) {
            colorSample("Page", fill: PipColor.surfacePage, ink: PipColor.textPrimary)
            colorSample("Card", fill: PipColor.surfaceCard, ink: PipColor.textPrimary)
            colorSample("Inverse", fill: PipColor.surfaceInverse, ink: PipColor.textOnInverse)
            colorSample("Accent", fill: PipColor.accentPrimary, ink: PipColor.textOnAccent)
            colorSample("Highlight", fill: PipColor.accentHighlight, ink: PipColor.textOnHighlight)
            colorSample("Success", fill: PipColor.accentSuccess, ink: PipColor.textOnSuccess)
            colorSample("Disabled", fill: PipColor.surfaceDisabled, ink: PipColor.textOnDisabled)
        }
    }

    private func colorSample(_ title: String, fill: Color, ink: Color) -> some View {
        Text(title)
            .font(AppFonts.body)
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppTheme.spacing8)
            .background(fill, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusXSmall))
    }

    private var typography: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
            Text("Display").font(AppFonts.canvasDisplay)
            Text("Title").font(AppFonts.canvasTitle)
            Text("Headline").font(AppFonts.canvasHeadline)
            Text(GalleryFixture.multilingualName).font(AppFonts.body)
            Text("Caption").font(AppFonts.canvasCaption)
            Text("-1,250").font(AppFonts.canvasScore).monospacedDigit()
        }
    }

    private var identity: some View {
        Group {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppTheme.spacing4), count: 6), spacing: AppTheme.spacingSmall) {
                ForEach(1...15, id: \.self) { seat in
                    VStack(spacing: AppTheme.spacing4) {
                        PlayerMark(seat: seat, size: AppTheme.icon24)
                        PlayerMark(seat: seat, mode: .mono, size: AppTheme.spacing12)
                        Text("\(seat)").font(AppFonts.canvasCaption)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Seat \(seat)")
                    .accessibilityIdentifier("component_gallery_seat_\(seat)")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("component_gallery_marks")

            PlayerSetupRow(seat: 5, name: GalleryFixture.longName)
                .accessibilityIdentifier("component_gallery_setup_row")
            PlayerSetupRow(seat: 15, name: GalleryFixture.multilingualName).disabled(true)
            PlayerBadge(name: GalleryFixture.multilingualName, colorIndex: 6)
            HStack {
                PlayerGlyph(colorIndex: 4)
                PlayerColorPip(colorIndex: 5)
                BauhausPlayerShape(colorIndex: 7, size: AppTheme.touchMinimum)
            }

            SetupPlayerHeader(gameType: .generic)
                .padding(AppTheme.spacing12)
                .background(PipColor.tintBlue)
            SavedPlayersBar(names: names, cleanedNames: [names.first ?? ""], onTap: { _ in })
            PlayerNameFields(playerNames: $names, focusedIndex: $focusedPlayer, gameType: .generic)
                .padding(AppTheme.spacing12)
                .background(PipColor.tintBlue)
            PlayerNameRow(name: .constant(""), index: 0, canRemove: false, focusedIndex: $focusedPlayer) {}
            AddPlayerControls(gameType: .generic, playerCount: playerCount, onAdd: {}, onRoster: {})
        }
    }

    private var controls: some View {
        Group {
            ScorecardSurface { Text("Scorecard surface").padding(AppTheme.spacingMedium) }
            ForEach([AppButtonRole.primary, .secondary, .highlight, .ink, .red, .green, .destructive], id: \.self) { tone in
                AppActionButton(role: tone, action: {}) { Text(tone.galleryLabel) }
            }
            AppActionButton(role: .primary, action: {}) { Text("Disabled action") }.disabled(true)
            HStack {
                PaperChip { Text("Normal") }
                PaperChip(isSelected: true) { Text("Selected") }
                StampBadge(text: "final")
                BrassCrown()
                BauhausStarburst()
            }
            AppToggle("Switch off or on", isOn: $toggle)
            AppToggle("Disabled switch", isOn: .constant(true)).disabled(true)
            AppSegmentedControl(title: "Score rule", selection: $option) {
                Text("Highest").tag(1)
                Text("Lowest").tag(2)
            }
            AppSegmentedControl(title: "Disabled score rule", selection: .constant(2)) {
                Text("Highest").tag(1)
                Text("Lowest").tag(2)
            }
            .disabled(true)
            AppPicker(title: "Player", selection: $option) {
                Text("Maya").tag(1)
                Text(GalleryFixture.multilingualName).tag(2)
            }
            AppPicker(title: "Player", selection: .constant(0)) {
                Text("Select a player").tag(0)
            }
            .disabled(true)
            AppTextField("Enter a name", text: $name)
            AppTextField("Disabled name field", text: .constant(GalleryFixture.multilingualName)).disabled(true)
            AppTextField("Target score", text: .constant("abc"), style: .targetScore(hasError: true))
            AppSlider(title: "Volume", value: $slider)
            AppSlider(title: "Disabled volume", value: .constant(0.7)).disabled(true)
        }
    }

    private var scoring: some View {
        let sample = GalleryFixture.session(playerCount)
        let engine = GameEngineFactory.engine(for: sample.gameType)
        let player = sample.playersInSeatOrder[0]

        return Group {
            PlayerBandStack(players: playerBands)
                .frame(height: 480)
                .accessibilityIdentifier("component_gallery_bands")
            if let leader = playerBands.first {
                ScoreBand(player: leader)
            }
            ScoreBand(player: ScoreBandData(id: 1, seat: 1, name: GalleryFixture.longName, total: 50, entry: .writing))
            ScoreBand(player: ScoreBandData(id: 2, seat: 2, name: GalleryFixture.multilingualName, total: -12, entry: .entered(-5), movement: .movedUp))
            ScoreCard(player: player, totalScore: -1_250, isLeading: true)
            ScoreboardHeader(session: sample, engine: engine)
            LedgerRow(player: player, score: 50, rank: 1, isLeader: true, isHighlighted: true)
            StandingsList(title: "Standings", standings: sample.playersInSeatOrder.enumerated().map { index, player in
                PlayerStanding(id: player.id, rank: index + 1, player: player, score: 50 - index, isWinner: index == 0)
            })
            StandingsList(title: "No scores", standings: [])
            RoundBanner(icon: "number", gameType: .generic, title: "round 1", subtitle: "highest score wins")
            RoundHistoryStrip(session: sample)
            if let round = sample.rounds.first {
                RoundBreakdownCard(round: round, players: sample.playersInSeatOrder)
            }
            PegBoardStrip(currentPhase: 6)
            FinalScoreDigits(value: -1_250)
            StatMetricCard(metric: StatMetric(title: "Games played", value: "32", tint: .blue))
            ScoreWritingCanvas(clearTrigger: .constant(0), captureTrigger: .constant(0), capturedImage: .constant(nil), capturedPreviewImage: .constant(nil), captureEvent: .constant(0), hasInk: $hasInk)
                .frame(height: 160)
            Button("Deck action") {}.buttonStyle(DeckActionStyle())
        }
    }

    private var gameTiles: some View {
        Group {
            ForEach(GameType.allCases) { kind in
                GameTypeTile(gameType: kind, action: {})
            }
            GameTypeTile(gameType: .generic, action: {}, rebuilt: true).disabled(true)
            GameTypeArtwork(gameType: .generic).frame(height: 160)
            DinnerTileArt(size: GalleryFixture.artSize, time: 0, active: true, reduceMotion: true)
                .frame(height: GalleryFixture.artSize.height)
            Phase10TileArt(size: GalleryFixture.artSize, time: 0, active: true, reduceMotion: true)
                .frame(height: GalleryFixture.artSize.height)
        }
    }

    private var navigation: some View {
        Group {
            AppSectionHeader(title: "Game night", subtitle: GalleryFixture.multilingualName, systemImage: "dice")
            ReleaseSheetHeader(title: "Roll dice", subtitle: "One or two dice", systemImage: "dice")
            PipCountTimerTool()
            PipCountDiceTool()
            PipCountDie(value: 4, rollCount: 0).frame(width: AppTheme.spacing56, height: AppTheme.spacing56)
            HomeToolButton(tool: .timer, timer: .shared, wide: false) {}
            AppTabBar(selection: $tab) {
                Text("Home").tabItem { Label("Home", systemImage: "house.fill") }.tag(1)
                Text("Games").tabItem { Label("Games", systemImage: "dice.fill") }.tag(2)
                Text("You").tabItem { Label("You", systemImage: "person.crop.circle.fill") }.tag(3)
            }
            .frame(height: 224)
            PipCountIslandLabel(title: "Games", systemImage: "dice", showTitle: true)
            PipCountIsland {
                PipCountIslandButton(title: "Home", systemImage: "house", identifier: "gallery_island_home", isSelected: true) {}
                PipCountIslandButton(title: "Games", systemImage: "dice", identifier: "gallery_island_games") {}.disabled(true)
                PipCountBackButton().environment(NavigationRouter())
            }
        }
    }

    private var motion: some View {
        Group {
            Button {
            } label: {
                Text("Press and hold").padding(AppTheme.spacingMedium)
            }
            .buttonStyle(PressableButtonStyle())
            Text("Glass surface")
                .padding(AppTheme.spacingMedium)
                .appGlass(cornerRadius: AppTheme.cornerRadiusMedium)
            Text("Staggered entrance")
                .staggeredEntrance(visible: true, index: 1)
        }
    }

    private var onboarding: some View {
        Group {
            PipCountAssetArtwork(asset: .hero).frame(height: 160)
            PipCountGeometricArtwork(scene: .onboardingScore, ambientMotion: false).frame(height: 176)
            OnboardingGameCover(gameType: .generic, isSelected: true)
            OnboardingGameCover(gameType: .whatsForDinner, isSelected: false)
            OnboardingRosterLine(name: GalleryFixture.multilingualName, colorIndex: 3)
            OnboardingPegStrip(currentPhase: 6)
            OnboardingWritingMock()
            OnboardingStatsLine()
            OnboardingPageDots(count: 3, selectedPage: 1)
            DisclosureGroup("Artwork catalogue") {
                PipCountArtworkCatalogPreview().frame(height: 440)
            }
        }
    }

    private var feedback: some View {
        Group {
            UndoToast(message: "Round removed") { undoCount += 1 }
                .accessibilityIdentifier("component_gallery_undo_toast")

            Button("Show undo toast") { toast = UndoToastItem(message: "Round removed") }
                .font(AppFonts.label)
                .frame(minHeight: AppTheme.touchMinimum)
                .accessibilityIdentifier("component_gallery_show_toast")

            Text("undo taps: \(undoCount)")
                .font(AppFonts.caption)
                .accessibilityIdentifier("component_gallery_undo_count")

            LoadingState(label: "Loading games…")
                .accessibilityIdentifier("component_gallery_loading")

            EmptyState(title: "No games yet", message: "Start a game to see it here.", actionTitle: "Start a game") {}
                .accessibilityIdentifier("component_gallery_empty")

            EmptyState(title: "No scores yet", message: "Add a round to start the standings.", actionTitle: "Add round") {}
            EmptyState(title: "No players yet", message: GalleryFixture.multilingualName)
            ErrorState(title: "Could not load games", message: "Check the connection and try again.") {}
                .accessibilityIdentifier("component_gallery_error")
            ValidationMessage(title: "Check the score", message: "Enter a valid number to continue.")
        }
    }

    private var adaptive: some View {
        let sample = GalleryFixture.session(1)
        let engine = GameEngineFactory.engine(for: sample.gameType)
        return Group {
            ScoringScreenLayout(session: sample, engine: engine, actionTitle: "Save round", actionSystemImage: "checkmark", action: {}) {
                Text("Scoring content")
            } footer: {
                Text("Round history")
            }
            .frame(height: 560)
            ScrollView(.horizontal) {
                ScorecardShareCard(session: sample, engine: engine)
            }
        }
    }

    private var purchase: some View {
        Group {
            PaywallBenefit(title: "Stats & history", systemImage: "chart.bar")
            PlanOption(label: "yearly · $12/year", trialPeriod: "7 days", isSelected: true, identifier: "gallery_plan_yearly") {}
            PlanOption(label: "lifetime · $30", trialPeriod: nil, isSelected: false, identifier: "gallery_plan_lifetime") {}
            PlanOption(label: "unavailable", trialPeriod: nil, isSelected: false, identifier: "gallery_plan_disabled") {}.disabled(true)
        }
    }

    private var home: some View {
        let sample = GalleryFixture.session(2)

        return Group {
            HomeEmptyHero(wide: false, action: {})
            HomeEmptyGames(wide: false, rebuilt: true, hasActiveGame: false)
            NewGameButton(wide: false, action: {})
            ActiveGameRow(session: sample, wide: false, onResume: {}, onDelete: {})
            RecentGameRow(session: sample)
            HomeRecentGamesSection(sessions: [sample], onGameTap: { _ in }, onSeeAll: {})
            QuietLinkRow(title: "head to head", systemImage: "arrow.left.arrow.right")
            SavedPlayerCard(player: SavedPlayer(name: GalleryFixture.longName, colorIndex: 1), index: 0)
                .environment(NavigationRouter())
            AppSettingsSection(title: "Settings") {
                SettingsRow(title: "Appearance", detail: "System", systemImage: "circle.lefthalf.filled", identifier: "gallery_settings_normal") {}
                SettingsRow(title: GalleryFixture.longName, detail: nil, systemImage: "person", identifier: "gallery_settings_disabled", showsSeparator: false) {}
                    .disabled(true)
            }
            LegalSupportLink(title: "privacy policy", systemImage: "hand.raised")
        }
    }
}

private extension AppButtonRole {
    var galleryLabel: String {
        switch self {
        case .primary: "Primary"
        case .secondary: "Secondary"
        case .highlight: "Highlight"
        case .red: "Red"
        case .green: "Green"
        case .ink: "Ink"
        case .destructive: "Destructive"
        }
    }
}

enum GalleryFixture {
    static let longName = "Alexandria Longname"
    static let multilingualName = "李美玲 · مريم الطويلة · María-José Fernández"
    static let artSize = CGSize(width: 240, height: 140)

    static func name(for seat: Int) -> String {
        switch seat {
        case 1: longName
        case 2: multilingualName
        default: "Player \(seat)"
        }
    }

    static func session(_ count: Int = 2) -> GameSession {
        let session = GameSession(gameType: .generic)
        session.players = (1...count).map { Player(name: name(for: $0), colorIndex: $0 - 1) }
        let round = Round(roundNumber: 1)
        round.entries = session.playersInSeatOrder.enumerated().map { index, player in
            ScoreEntry(playerID: player.id, points: index == 0 ? -15 : index)
        }
        session.rounds = [round]
        return session
    }
}
#endif
