import SwiftData
import SwiftUI

/// The "You" tab: game history, players and stats, and settings in one place.
/// Follows the canvas AppTabBar destinations (Home, Games, You) and the
/// AppSettingsSection and SettingsRow components.
struct YouView: View {
    @Environment(NavigationRouter.self) private var router

    @Query(filter: #Predicate<GameSession> { $0.completedAt != nil })
    private var completedSessions: [GameSession]
    @Query private var savedPlayers: [SavedPlayer]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.spacingLarge) {
                Text("you")
                    .font(AppFonts.largeTitle)
                    .foregroundStyle(PipColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                    .pipCountRailHeader()

                AppSettingsSection(title: "history") {
                    SettingsRow(
                        title: "all games",
                        detail: completedSessions.count.quantityText("game"),
                        systemImage: "clock.arrow.circlepath",
                        identifier: "you_history_row",
                        showsSeparator: false
                    ) { router.push(.gameHistory) }
                }

                AppSettingsSection(title: "players and stats") {
                    SettingsRow(
                        title: "players",
                        detail: savedPlayers.count.quantityText("player"),
                        systemImage: "person.2",
                        identifier: "you_players_row"
                    ) { router.push(.players) }
                    SettingsRow(
                        title: "head to head",
                        detail: nil,
                        systemImage: "chart.bar",
                        identifier: "you_head_to_head_row",
                        showsSeparator: false
                    ) { router.push(.headToHead) }
                }

                AppSettingsSection(title: "settings") {
                    SettingsRow(
                        title: "pro, support and legal",
                        detail: nil,
                        systemImage: "gearshape",
                        identifier: "legal_support_button",
                        showsSeparator: false
                    ) { router.push(.legalSupport) }
                }
            }
            .padding(.horizontal, AppTheme.spacing20)
            .padding(.vertical, AppTheme.spacingMedium)
            .pipCountPageContent(maxWidth: AppTheme.formMaxWidth)
            .pipCountScrollContent()
        }
        .scrollIndicators(.hidden)
        .appBackground()
        .navigationTitle("you")
        .navigationBarTitleDisplayMode(.inline)
    }
}

