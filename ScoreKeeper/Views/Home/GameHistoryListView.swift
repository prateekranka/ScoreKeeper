import SwiftData
import SwiftUI

struct GameHistoryListView: View {
    @Environment(StoreManager.self) private var storeManager
    @Environment(NavigationRouter.self) private var router
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Query(sort: \GameSession.createdAt, order: .reverse)
    private var sessions: [GameSession]

    @State private var contentVisible = false
    @State private var sessionPendingDeletion: GameSession?
    @State private var saveError: String?

    private var completedSessions: [GameSession] {
        sessions.filter { $0.completedAt != nil }
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.spacingLarge) {
                    heroCopy
                        .pipCountRailHeader()
                        .historyEntrance(contentVisible, index: 0, reduceMotion: reduceMotion)

                    if completedSessions.isEmpty {
                        emptyState
                            .historyEntrance(contentVisible, index: 1, reduceMotion: reduceMotion)
                    } else {
                        gameList
                            .historyEntrance(contentVisible, index: 1, reduceMotion: reduceMotion)
                    }
                    Spacer(minLength: 24)
                    Text("your history stays open after the trial")
                        .font(MallowFont.font(.caption))
                        .foregroundStyle(ClubhouseTheme.inkMuted)
                }
                .frame(minHeight: max(0, proxy.size.height - 32), alignment: .topLeading)
                .padding(.horizontal, 20)
                .padding(.vertical, AppTheme.spacingMedium)
                .frame(maxWidth: 1180)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .pipCountScrollContent()
            }
            .scrollIndicators(.hidden)
        }
        .appBackground()
        .navigationTitle("history")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { contentVisible = true }
        .confirmationDialog(
            "delete this game?",
            isPresented: Binding(
                get: { sessionPendingDeletion != nil },
                set: { if !$0 { sessionPendingDeletion = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("delete game", role: .destructive) {
                deletePendingSession()
            }
            Button("cancel", role: .cancel) {
                sessionPendingDeletion = nil
            }
        } message: {
            Text("this removes its scores and stats from pipcount")
        }
        .alert(
            "couldn’t delete game",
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

    private var heroCopy: some View {
        Text("good nights, kept")
            .font(AppFonts.display)
            .foregroundStyle(ClubhouseTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var emptyState: some View {
        VStack(spacing: AppTheme.spacingLarge) {
            PipCountGeometricArtwork(scene: .onboardingHistory)
                .frame(maxWidth: 390)
                .frame(height: 300)

            VStack(spacing: AppTheme.spacingSmall) {
                Text("no finished games yet")
                    .font(AppFonts.hero)
                    .foregroundStyle(ClubhouseTheme.ink)

            }

            AppActionButton(role: .primary(ClubhouseTheme.blue)) {
                if storeManager.canStartNewGame {
                    router.push(.gamePicker)
                } else {
                    storeManager.presentPaywall(afterPurchase: { router.push(.gamePicker) })
                }
            } label: {
                Label("start a new game", systemImage: "plus")
            }
            .frame(maxWidth: 420)
        }
        .padding(AppTheme.spacingXLarge)
        .frame(maxWidth: .infinity)
        .scorecardSurface(cornerRadius: AppTheme.cornerRadiusLarge)
    }

    private var gameList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(completedSessions.enumerated()), id: \.element.id) { index, session in
                gameRow(session)
                    .accessibilityIdentifier("history_card_\(index)")
            }
        }
    }

    private func gameRow(_ session: GameSession) -> some View {
        Button {
            router.push(.gameDetail(session.persistentModelID))
        } label: {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.gameType.displayName.lowercased())
                        .font(AppFonts.headline)
                    HStack(spacing: 6) {
                        if let winner = winners(session).first {
                            BauhausPlayerShape(colorIndex: winner.colorIndex, size: 10)
                                .accessibilityHidden(true)
                        }
                        Text(resultTitle(session))
                            .font(MallowFont.font(.subheadline))
                    }
                }
                Spacer(minLength: 8)
                Text(completedDate(session).lowercased())
                    .font(MallowFont.font(.caption))
            }
            .foregroundStyle(ClubhouseTheme.ink)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                Rectangle().fill(ClubhouseTheme.rule).frame(height: 1)
            }
        }
        .buttonStyle(PressableButtonStyle())
        .contextMenu {
            Button(role: .destructive) {
                sessionPendingDeletion = session
            } label: {
                Label("delete game", systemImage: "trash")
            }
        }
        .accessibilityLabel("\(session.gameType.displayName), \(resultTitle(session)), \(completedDate(session))")
    }

    private func resultTitle(_ session: GameSession) -> String {
        let names = winners(session).map(\.name)
        if names.count == 1 { return "\(names[0]) won" }
        if names.count > 1 { return "tie: \(names.joined(separator: ", "))" }
        return "no winner"
    }

    private func winners(_ session: GameSession) -> [Player] {
        let ids = Set(GameEngineFactory.engine(for: session.gameType).winners(session: session))
        return session.players.filter { ids.contains($0.id) }
    }

    private func completedDate(_ session: GameSession) -> String {
        (session.completedAt ?? session.createdAt).formatted(.dateTime.weekday(.abbreviated))
    }

    private func deletePendingSession() {
        guard let sessionPendingDeletion else { return }
        modelContext.delete(sessionPendingDeletion)
        do {
            try modelContext.save()
            self.sessionPendingDeletion = nil
        } catch {
            let message = error.localizedDescription
            modelContext.rollback()
            self.sessionPendingDeletion = nil
            saveError = message
        }
    }
}

private struct GameHistoryEntranceModifier: ViewModifier {
    let visible: Bool
    let index: Int
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 16)
            .animation(
                reduceMotion ? AppMotion.fade : AppMotion.artEntrance.delay(Double(index) * 0.055),
                value: visible
            )
    }
}

private extension View {
    func historyEntrance(_ visible: Bool, index: Int, reduceMotion: Bool) -> some View {
        modifier(GameHistoryEntranceModifier(visible: visible, index: index, reduceMotion: reduceMotion))
    }
}
