import SwiftUI

struct GamePickerView: View {
    @Environment(StoreManager.self) private var storeManager
    @Environment(NavigationRouter.self) private var router
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var colorScheme
    @State private var contentVisible = false

    private let gameTypes: [GameType] = [.generic, .phase10, .whatsForDinner]

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                let wide = geometry.size.width >= 600 && !dynamicTypeSize.isAccessibilitySize
                let rebuilt = wide && colorScheme == .light
                let layout = wide && !rebuilt ? AnyLayout(HStackLayout(alignment: .center, spacing: 4)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                layout {
                    GamePickerHero()
                        .frame(maxWidth: .infinity, minHeight: wide ? (rebuilt ? 44 : 260) : 100, alignment: .leading)
                        .padding(16)
                        .background(ClubhouseTheme.paperCard)
                        .pipCountRailHeader()
                    let tilesLayout = rebuilt ? AnyLayout(HStackLayout(alignment: .top, spacing: 12)) : AnyLayout(VStackLayout(spacing: 4))
                    tilesLayout {
                        ForEach(Array(gameTypes.enumerated()), id: \.element.id) { index, gameType in
                            GameTypeTile(
                                gameType: gameType,
                                action: {
                                    if storeManager.canStartNewGame {
                                        router.push(.playerSetup(gameType))
                                    } else {
                                        storeManager.presentPaywall(afterPurchase: { router.push(.playerSetup(gameType)) })
                                    }
                                },
                                accessibilityID: "game_tile_\(gameType.rawValue)",
                                rebuilt: rebuilt,
                                minHeight: wide ? (rebuilt ? 210 : 80) : max(130, (geometry.size.height - 180) / 3)
                            )
                            .staggeredEntrance(visible: contentVisible, index: index + 1)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, rebuilt ? 16 : 0)
                .padding(.bottom, rebuilt ? 16 : 0)
                .pipCountPageContent()
                .pipCountScrollContent()
            }
        }
        .accessibilityIdentifier("games_content_scroll")
        .appBackground()
        .navigationTitle("")
        .toolbar(horizontalSizeClass == .regular ? .visible : .hidden, for: .navigationBar)
        .onAppear { contentVisible = true }
    }


}

private struct GamePickerHero: View {
    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            Text("pick your next game")
                .font(AppFonts.hero)
                .foregroundStyle(ClubhouseTheme.ink)
                .fixedSize(horizontal: false, vertical: true)

        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 2)
    }
}
