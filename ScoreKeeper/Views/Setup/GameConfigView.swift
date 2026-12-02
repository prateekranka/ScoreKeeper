import SwiftUI
import SwiftData

struct GameConfigView: View {
    let gameType: GameType
    let playerNames: [String]

    @Environment(\.pipCountUsesIsland) private var usesIsland
    @Environment(NavigationRouter.self) private var router
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var storeManager
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var winCondition: WinCondition = .highestScore
    @State private var phase10SkipOnFail = false
    @State private var targetScoreText = ""
    @State private var saveError: String?
    @State private var contentVisible = false
    @State private var isStartingGame = false

    private var supportsTargetScore: Bool {
        gameType == .generic || gameType == .whatsForDinner
    }

    private var targetScoreError: String? {
        guard supportsTargetScore else { return nil }
        return TargetScoreConfiguration.validationMessage(for: targetScoreText)
    }

    private var targetScore: Int? {
        TargetScoreConfiguration.value(from: targetScoreText)
    }

    private var targetScoreHint: String {
        guard let targetScore else { return "Leave blank to end the game manually" }
        return winCondition == .highestScore
            ? "The first player to reach \(targetScore) after a submitted round ends the game; highest total wins"
            : "When any player reaches \(targetScore) after a submitted round, the game ends; lowest total wins"
    }

    private var canStart: Bool {
        targetScoreError == nil
    }

    var body: some View {
        ScrollView {
            VStack(spacing: AppTheme.spacingLarge) {
                GameConfigHero(gameType: gameType)
                    .pipCountRailHeader()
                    .staggeredEntrance(visible: contentVisible, index: 0)

                responsiveConfiguration
            }
            .padding(.horizontal, AppTheme.spacingMedium)
            .padding(.top, AppTheme.spacingSmall)
            .padding(.bottom, AppTheme.spacing112)
            .pipCountPageContent(maxWidth: 980)
            .pipCountScrollContent()
        }
        .appBackground()
        .navigationTitle("game settings")
        .navigationBarTitleDisplayMode(.inline)
        .pipCountIsland {
            PipCountBackButton()
            PipCountIslandButton(title: "start game", systemImage: "arrow.right", identifier: "start_game_button", isSelected: true, action: startConfiguredGame)
                .disabled(!canStart || isStartingGame)
        }
        .safeAreaInset(edge: .bottom) {
            if !usesIsland {
                startButton
                    .padding(.vertical, AppTheme.spacingSmall)
                    .padding(.horizontal, AppTheme.spacingSmall)
                    .appGlass(cornerRadius: AppTheme.cornerRadiusLarge, isInteractive: true)
                    .padding(.horizontal, AppTheme.spacingMedium)
                    .padding(.bottom, AppTheme.spacingSmall)
                    .pipCountPageContent(maxWidth: AppTheme.formMaxWidth)
            }
        }
        .onAppear {
            winCondition = gameType.defaultWinCondition
            if gameType == .whatsForDinner && targetScoreText.isEmpty {
                targetScoreText = "\(WhatsForDinnerEngine.defaultTargetScore)"
            }
            contentVisible = true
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
    }

    @ViewBuilder
    private var responsiveConfiguration: some View {
        if dynamicTypeSize.isAccessibilitySize {
            stackedConfiguration
        } else {
            // Use remaining detail width, not size class. Sidebar-open iPad
            // portrait is still regular, but too narrow for two columns.
            ViewThatFits(in: .horizontal) {
                sideBySideConfiguration
                stackedConfiguration
            }
        }
    }

    private var sideBySideConfiguration: some View {
        HStack(alignment: .top, spacing: AppTheme.spacingLarge) {
            configSection
                .frame(minWidth: 300, idealWidth: 300, maxWidth: .infinity)
                .staggeredEntrance(visible: contentVisible, index: 1)

            lineupSection
                .frame(width: 320)
                .layoutPriority(1)
                .staggeredEntrance(visible: contentVisible, index: 2)
        }
    }

    private var stackedConfiguration: some View {
        VStack(spacing: AppTheme.spacingMedium) {
            configSection
                .staggeredEntrance(visible: contentVisible, index: 1)
            lineupSection
                .staggeredEntrance(visible: contentVisible, index: 2)
        }
    }

    private var configSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingLarge) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: AppTheme.spacing4) {
                    Text("rules for tonight")
                        .font(AppFonts.title)
                        .foregroundStyle(PipColor.textPrimary)

                }

                Spacer()

                Rectangle()
                    .fill(gameType.color)
                    .frame(width: 18, height: 18)
                    .rotationEffect(.degrees(45))
            }

            if gameType == .generic {
                VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                    Text("how to win?")
                        .columnHeaderStyle()

                    // Native segmented labels do not grow with accessibility
                    // text. Use full-size choices at those sizes; retain the
                    // fitting native picker for standard text.
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: AppTheme.spacingSmall) {
                            winConditionChoice(.highestScore)
                            winConditionChoice(.lowestScore)
                        }
                    } else {
                        ViewThatFits(in: .horizontal) {
                            AppSegmentedControl(title: "win condition", selection: $winCondition) {
                                Text("highest score wins").tag(WinCondition.highestScore)
                                Text("lowest score wins").tag(WinCondition.lowestScore)
                            }
                            .accessibilityIdentifier("win_condition_picker")

                            VStack(spacing: AppTheme.spacingSmall) {
                                winConditionChoice(.highestScore)
                                winConditionChoice(.lowestScore)
                            }
                        }
                    }
                }

                Rectangle()
                    .fill(PipColor.borderHairline)
                    .frame(height: 1)
            }

            if supportsTargetScore {
                targetScoreSection
            }

            if gameType == .phase10 {
                VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                    AppToggle("no repeat rounds", isOn: $phase10SkipOnFail)
                        .font(PipFont.font(.body, weight: .semibold))
                        .accessibilityHint("Everyone advances each round so the game finishes in 10 rounds; leftover card points still add up and lowest score wins")

                    Text(
                        phase10SkipOnFail
                            ? "10-round speed game · everyone moves forward together, leftover points add up, lowest score wins"
                            : "official rules · repeat failed stages, first to finish stage 10 wins (lowest score breaks ties)"
                    )
                    .font(PipFont.font(.caption))
                    .foregroundStyle(PipColor.textSecondary)
                }
            }
        }
        .padding(AppTheme.spacingLarge)
        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge, isInteractive: true)
    }

    private func winConditionChoice(_ condition: WinCondition) -> some View {
        let isSelected = winCondition == condition
        let title = condition == .highestScore ? "highest score wins" : "lowest score wins"

        return Button {
            winCondition = condition
        } label: {
            HStack(spacing: AppTheme.spacingSmall) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(PipFont.font(.body, weight: .semibold))
                    .foregroundStyle(isSelected ? PipColor.accentPrimary : PipColor.textSecondary)

                Text(title)
                    .font(PipFont.font(.body, weight: .semibold))
                    .foregroundStyle(PipColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, AppTheme.spacingMedium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 46)
            .background(PipColor.surfaceCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .strokeBorder(isSelected ? PipColor.accentPrimary : PipColor.borderHairline, lineWidth: isSelected ? 2 : 1)
            }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(condition == .highestScore ? "win_condition_choice_highest" : "win_condition_choice_lowest")
    }

    private var lineupSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingMedium) {
            VStack(alignment: .leading, spacing: AppTheme.spacing4) {
                Text("tonight's lineup")
                    .font(AppFonts.title)
                    .foregroundStyle(PipColor.textPrimary)

                Text(playerNames.count.quantityText("player"))
                    .font(AppFonts.label)
                    .foregroundStyle(PipColor.textSecondary)
            }

            VStack(spacing: AppTheme.spacingNone) {
                ForEach(Array(playerNames.enumerated()), id: \.offset) { index, name in
                    HStack(spacing: AppTheme.spacingSmall) {
                        PlayerColorPip(colorIndex: index, size: 18)
                        Text(name)
                            .font(PipFont.font(.body, weight: .semibold))
                            .foregroundStyle(PipColor.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        Text("\(index + 1)")
                            .columnHeaderStyle()
                            .monospacedDigit()
                    }
                    .padding(.vertical, AppTheme.spacing12)
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(PipColor.borderHairline)
                            .frame(height: 1)
                    }
                }
            }

            HStack(spacing: AppTheme.spacing7) {
                Rectangle()
                    .fill(PipColor.tintGreen)
                    .frame(width: 8, height: 8)
                    .rotationEffect(.degrees(45))

            }
        }
        .padding(AppTheme.spacingLarge)
        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge)
    }

    private var targetScoreSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            Text(gameType == .whatsForDinner ? "stop point" : "target score (optional)")
                .font(PipFont.font(.body, weight: .semibold))
                .foregroundStyle(PipColor.textPrimary)

            if gameType == .whatsForDinner {
                HStack(spacing: AppTheme.spacing8) {
                    ForEach(["50", "100", "150", ""], id: \.self) { preset in
                        let isSelected = targetScoreText == preset
                        Button(preset.isEmpty ? "manual" : preset) {
                            targetScoreText = preset
                        }
                        .font(PipFont.font(.subheadline, weight: .bold))
                        .foregroundStyle(isSelected ? PipColor.textOnSelected : PipColor.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: AppTheme.touchMinimum)
                        .background(
                            isSelected ? PipColor.surfaceSelected : PipColor.surfaceSunken,
                            in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                        )
                        .buttonStyle(PressableButtonStyle())
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier(preset.isEmpty ? "target_preset_manual" : "target_preset_\(preset)")
                    }
                }
            }

            AppTextField("manual end only", text: $targetScoreText, style: .targetScore(hasError: targetScoreError != nil)) {
                $0.keyboardType(.numberPad)
            }
                .accessibilityLabel("Target score, optional")
                .accessibilityHint(Text(targetScoreHint))
                .accessibilityIdentifier("target_score_field")

            if gameType == .whatsForDinner {
                Text("lowest score wins · the game ends when any player reaches this stop point")
                    .font(PipFont.font(.caption))
                    .foregroundStyle(PipColor.textSecondary)
            }

            if let targetScoreError {
                ValidationMessage(message: targetScoreError)
                    .accessibilityIdentifier("target_score_error")
            }
        }
    }

    private var startButton: some View {
        AppActionButton(role: .primary, action: startConfiguredGame) {
            Label("start game", systemImage: "arrow.right.circle.fill")
        }
        .accessibilityIdentifier("start_game_button")
        .disabled(!canStart || isStartingGame)
    }

    private func startConfiguredGame() {
        // A second activation landing before the navigation transition
        // completes must not create a second game or consume another free
        // game; the lock releases only when creation fails (PC17-004).
        guard !isStartingGame else { return }

        guard storeManager.canStartNewGame else {
            storeManager.presentPaywall(afterPurchase: startConfiguredGame)
            return
        }

        isStartingGame = true

        guard let session = createSession() else {
            isStartingGame = false
            return
        }
        storeManager.recordGameStarted()
        router.push(.scoring(session.persistentModelID))
    }

    private func createSession() -> GameSession? {
        let session = GameSession(gameType: gameType)
        session.winCondition = winCondition
        session.targetScore = supportsTargetScore ? targetScore : nil
        session.phase10SkipOnFail = phase10SkipOnFail
        modelContext.insert(session)

        for (index, name) in playerNames.enumerated() {
            let player = Player(name: name, colorIndex: index)
            player.session = session
            session.players.append(player)
        }

        do {
            try savePlayersToRoster(names: playerNames)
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

private struct GameConfigHero: View {
    let gameType: GameType

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize {
                HStack(alignment: .center, spacing: AppTheme.spacingXXLarge) {
                    copy
                        .frame(maxWidth: 390, alignment: .leading)

                    PipCountGeometricArtwork(scene: .gameSettings)
                        .frame(maxWidth: 500)
                        .frame(height: 290)
                }
            } else {
                if dynamicTypeSize.isAccessibilitySize {
                    copy
                } else {
                    ViewThatFits(in: .horizontal) {
                        compactHero(artworkWidth: 168)
                        compactHero(artworkWidth: 88)
                        copy
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func compactHero(artworkWidth: CGFloat) -> some View {
        HStack(alignment: .center, spacing: AppTheme.spacingMedium) {
            copy.fixedSize(horizontal: true, vertical: false)
            PipCountGeometricArtwork(scene: .gameSettings)
                .frame(width: artworkWidth, height: artworkWidth * 170 / 168)
        }
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            Text(gameType.displayName)
                .font(AppFonts.hero)
                .foregroundStyle(PipColor.textPrimary)
                .lineLimit(2)

            Rectangle()
                .fill(gameType.color)
                .frame(width: 82, height: 4)
                .padding(.top, AppTheme.spacing4)
        }
    }
}
