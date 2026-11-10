import SwiftUI
import UIKit
import SwiftData
import StoreKit
import Observation

@MainActor @Observable
class NavigationRouter {
    var selectedTab: PipCountTab = .home
    private var paths: [PipCountTab: NavigationPath] = [:]

    var path: NavigationPath {
        get { paths[selectedTab] ?? NavigationPath() }
        set { paths[selectedTab] = newValue }
    }

    func pathBinding(for tab: PipCountTab) -> Binding<NavigationPath> {
        Binding(
            get: { self.paths[tab] ?? NavigationPath() },
            set: { self.paths[tab] = $0 }
        )
    }
    var isPageExiting = false

    @ObservationIgnored private var reduceMotion = false
    @ObservationIgnored private var pendingMutations: [() -> Void] = []
    @ObservationIgnored private var transitionTask: Task<Void, Never>?

    func configure(reduceMotion: Bool) {
        self.reduceMotion = reduceMotion
    }

    func goHome() {
        transition {
            self.path = NavigationPath()
            self.selectedTab = .home
            self.path = NavigationPath()
        }
    }

    func push(_ destination: AppDestination) {
        transition {
            switch destination {
            case .gamePicker:
                self.selectedTab = .games
                self.path = NavigationPath()
            default:
                self.path.append(destination)
            }
        }
    }

    func pop() {
        guard !path.isEmpty else { return }
        transition {
            if !self.path.isEmpty {
                self.path.removeLast()
            }
        }
    }

    /// Allows multiple navigation operations issued by a single tap (for
    /// example go home, then open Players) to share one graceful art exit.
    private func transition(_ mutation: @escaping () -> Void) {
        if reduceMotion {
            mutation()
            return
        }

        pendingMutations.append(mutation)
        guard transitionTask == nil else { return }

        isPageExiting = true
        transitionTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(175))
            guard !Task.isCancelled, let self else { return }

            let mutations = self.pendingMutations
            self.pendingMutations.removeAll()

            withAnimation(AppMotion.page) {
                mutations.forEach { $0() }
            }

            self.isPageExiting = false
            self.transitionTask = nil
        }
    }
}

enum AppDestination: Hashable {
    case gamePicker
    case players
    case playerSetup(GameType)
    case gameConfig(GameType, [String])
    case scoring(PersistentIdentifier)
    case gameOver(PersistentIdentifier)
    case gameDetail(PersistentIdentifier)
    case gameHistory
    case headToHead
    case playerStats(String)
    case legalSupport
}

struct ContentView: View {
    @Bindable var router: NavigationRouter

    @Environment(StoreManager.self) private var storeManager
    @Environment(\.scenePhase) private var scenePhase
    @Query private var savedGames: [GameSession]
    @State private var entryPoint = AppEntryPoint.shared
    @State private var showProManagement = false
    @State private var pendingProManagement = false
    @State private var statusCapsule = PipCountStatusCapsuleController()
    @Environment(ReviewAskManager.self) private var reviewAskManager
    @Environment(\.requestReview) private var requestReview
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var didApplyOnboardingReset = false
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        PipCountRootSurface(statusCapsule: statusCapsule) {
            if shouldShowOnboarding {
                OnboardingView { hasCompletedOnboarding = true }
            } else {
                TabView(selection: $router.selectedTab) {
                    ForEach(PipCountTab.allCases, id: \.self) { tab in
                        PipCountNavigationRoot(tab: tab, router: router)
                            .tabItem {
                                Label(tab.title, systemImage: tab.systemImage)
                                    .accessibilityIdentifier(tab.accessibilityIdentifier)
                            }
                            .tag(tab)
                    }
                }
                .tabViewStyle(.tabBarOnly)
                .allowsHitTesting(storeManager.paywallRoute == nil)
                .accessibilityHidden(storeManager.paywallRoute != nil)
            }
        }
        .appBackground()
        .tint(ClubhouseTheme.blue)
        .environment(router)
        .environment(\.pipCountPageIsExiting, router.isPageExiting)
        .fullScreenCover(isPresented: presentationBinding, onDismiss: presentationDidDismiss) {
            PipCountRootSurface(statusCapsule: statusCapsule, priority: 1) {
                if let route = storeManager.paywallRoute {
                    PaywallView(route: route)
                }
            }
            .environment(\.pipCountPageIsExiting, false)
        }
        .manageSubscriptionsSheet(isPresented: $showProManagement)
        .task {
            await storeManager.prepareForLaunch(hasSavedGames: !savedGames.isEmpty)
            handleEntryPoint()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await storeManager.foreground()
                    handleEntryPoint()
                }
            }
        }
        .onChange(of: entryPoint.destination) { _, _ in handleEntryPoint() }
        .onChange(of: hasCompletedOnboarding) { _, completed in
            if completed { handleEntryPoint() }
        }
        .onChange(of: reviewAskManager.reviewRequestPending) { _, isPending in
            guard isPending else { return }
            reviewAskManager.consumeReviewRequest()
            requestReview()
        }
        .onChange(of: reduceMotion) { _, newValue in
            router.configure(reduceMotion: newValue)
        }
        .onAppear {
            router.configure(reduceMotion: reduceMotion)
            resetOnboardingIfRequested()
        }
    }

    private var presentationBinding: Binding<Bool> {
        Binding(
            get: { !shouldShowOnboarding && storeManager.paywallRoute != nil },
            set: { _ in }
        )
    }

    private func presentationDidDismiss() {
        storeManager.paywallDidDismiss()
        if pendingProManagement {
            pendingProManagement = false
            showProManagement = true
        }
    }

    private func handleEntryPoint() {
        guard storeManager.hasPreparedLaunch, !shouldShowOnboarding,
              let destination = entryPoint.destination else { return }
        entryPoint.destination = nil
        switch destination {
        case .gift:
            storeManager.presentPaywall(.gift)
        case .home:
            storeManager.dismissPaywallForNavigation()
            router.goHome()
        case .proManagement:
            router.push(.legalSupport)
            if storeManager.paywallRoute != nil {
                pendingProManagement = true
                storeManager.dismissPaywallForNavigation()
            } else {
                showProManagement = true
            }
        }
    }

    private var shouldShowOnboarding: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        let isOnboardingTest = arguments.contains("-reset-onboarding") || arguments.contains("-fresh-install")
        return !hasCompletedOnboarding && (!arguments.contains("-in-memory-store") || isOnboardingTest)
    }

    private func resetOnboardingIfRequested() {
        guard !didApplyOnboardingReset,
              ProcessInfo.processInfo.arguments.contains("-in-memory-store"),
              (ProcessInfo.processInfo.arguments.contains("-reset-onboarding") || ProcessInfo.processInfo.arguments.contains("-fresh-install")) else {
            return
        }

        didApplyOnboardingReset = true
        hasCompletedOnboarding = false
    }
}

private enum PipCountRailMetrics {
    // Measured on the iPhone Duo 27.1 simulator, through the Wi-Fi glyph.
    static let statusCapsuleHeight: CGFloat = 156
}

private struct PipCountRootSurface<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let statusCapsule: PipCountStatusCapsuleController
    var priority = 0
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { proxy in
            let railInset = proxy.safeAreaInsets.trailing >= 60 && proxy.safeAreaInsets.leading <= 1
                ? proxy.safeAreaInsets.trailing : 0
            content
                .environment(\.pipCountUsesIsland, (horizontalSizeClass == .regular || railInset > 0 || (proxy.size.width >= 600 && proxy.size.width > proxy.size.height)) && colorScheme == .light)
                .environment(\.pipCountRailInset, railInset)
                .background {
                    PipCountStatusCapsuleHost(controller: statusCapsule, priority: priority, railInset: railInset, colorScheme: colorScheme, reduceTransparency: reduceTransparency)
                }
                .ignoresSafeArea(.container, edges: railInset > 0 ? .trailing : [])
        }
    }
}

private struct PipCountStatusCapsule: View {
    let railInset: CGFloat
    let colorScheme: ColorScheme
    let reduceTransparency: Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.clear
            Group {
                if reduceTransparency {
                    Capsule()
                        .fill(ClubhouseTheme.paperCard)
                        .overlay { Capsule().strokeBorder(ClubhouseTheme.ruleStrong, lineWidth: 1) }
                } else {
                    Color.clear.appGlass(cornerRadius: 30)
                }
            }
                .frame(width: 60, height: PipCountRailMetrics.statusCapsuleHeight)
                .padding(.trailing, max(0, (railInset - 60) / 2))
        }
        .ignoresSafeArea()
        .environment(\.colorScheme, colorScheme)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct PipCountStatusCapsuleHost: UIViewRepresentable {
    let controller: PipCountStatusCapsuleController
    let priority: Int
    let railInset: CGFloat
    let colorScheme: ColorScheme
    let reduceTransparency: Bool

    func makeUIView(context: Context) -> HostView {
        let view = HostView()
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        return view
    }

    func updateUIView(_ view: HostView, context: Context) {
        view.controller = controller
        view.priority = priority
        view.capsule = PipCountStatusCapsule(railInset: railInset, colorScheme: colorScheme, reduceTransparency: reduceTransparency)
        view.updateOverlay()
    }

    static func dismantleUIView(_ view: HostView, coordinator: ()) { view.removeOverlay() }

    final class HostView: UIView {
        var controller: PipCountStatusCapsuleController?
        var priority = 0
        var capsule: PipCountStatusCapsule?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            updateOverlay()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            updateOverlay()
        }

        func updateOverlay() {
            guard let capsule else { return }
            controller?.update(owner: ObjectIdentifier(self), source: window, capsule: capsule, priority: priority)
        }

        func removeOverlay() {
            controller?.remove(owner: ObjectIdentifier(self))
        }
    }
}

@MainActor
private final class PipCountStatusCapsuleController {
    private struct Surface {
        let scene: UIWindowScene
        let frame: CGRect
        let capsule: PipCountStatusCapsule
        let priority: Int
    }

    private final class OverlayWindow: UIWindow {
        override var canBecomeKey: Bool { false }
        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { nil }
    }

    private var surfaces: [ObjectIdentifier: Surface] = [:]
    private var overlay: OverlayWindow?
    private var displayedCapsule: PipCountStatusCapsule?

    func update(owner: ObjectIdentifier, source: UIWindow?, capsule: PipCountStatusCapsule, priority: Int) {
        guard let scene = source?.windowScene ?? surfaces[owner]?.scene,
              let frame = source?.frame ?? surfaces[owner]?.frame else { return }
        if let previous = surfaces[owner], previous.scene === scene,
           previous.frame == frame, previous.priority == priority,
           sameStyle(previous.capsule, capsule) { return }
        surfaces[owner] = Surface(scene: scene, frame: frame, capsule: capsule, priority: priority)
        refresh()
    }

    func remove(owner: ObjectIdentifier) {
        surfaces.removeValue(forKey: owner)
        refresh()
    }

    private func refresh() {
        guard let surface = surfaces.values.max(by: { $0.priority < $1.priority }), surface.capsule.railInset > 0 else {
            overlay?.isHidden = true
            overlay = nil
            displayedCapsule = nil
            return
        }
        if overlay?.windowScene !== surface.scene {
            overlay?.isHidden = true
            let controller = UIHostingController(rootView: surface.capsule)
            controller.view.backgroundColor = .clear
            controller.view.accessibilityElementsHidden = true
            let overlay = OverlayWindow(windowScene: surface.scene)
            overlay.backgroundColor = .clear
            overlay.isUserInteractionEnabled = false
            overlay.windowLevel = .normal + 1
            overlay.rootViewController = controller
            self.overlay = overlay
            displayedCapsule = surface.capsule
        }
        if overlay?.frame != surface.frame { overlay?.frame = surface.frame }
        if !sameStyle(displayedCapsule, surface.capsule) {
            (overlay?.rootViewController as? UIHostingController<PipCountStatusCapsule>)?.rootView = surface.capsule
            displayedCapsule = surface.capsule
        }
        if overlay?.isHidden == true { overlay?.isHidden = false }
    }

    private func sameStyle(_ first: PipCountStatusCapsule?, _ second: PipCountStatusCapsule) -> Bool {
        first?.railInset == second.railInset && first?.colorScheme == second.colorScheme &&
            first?.reduceTransparency == second.reduceTransparency
    }
}

struct PipCountNavigationRoot: View {
    let tab: PipCountTab
    @Bindable var router: NavigationRouter
    @Environment(\.pipCountUsesIsland) private var usesIsland
    @Environment(\.pipCountRailInset) private var railInset

    var body: some View {
        NavigationStack(path: router.pathBinding(for: tab)) {
            root
                .pipCountIsland(reservesSpace: tab != .home) {
                    ForEach(PipCountTab.allCases, id: \.self) { destination in
                        PipCountIslandButton(
                            title: destination.title,
                            systemImage: router.selectedTab == destination ? selectedSymbol(for: destination) : destination.systemImage,
                            identifier: destination.accessibilityIdentifier,
                            isSelected: router.selectedTab == destination,
                            showTitle: true
                        ) {
                            router.selectedTab = destination
                        }
                    }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !usesIsland { flatTabBar }
                }
                .toolbarVisibility(.hidden, for: .tabBar)
                .toolbarVisibility(.hidden, for: .navigationBar)
                .navigationDestination(for: AppDestination.self) { destination in
                    destinationView(destination)
                        .pipCountIsland(isPresented: !destination.hasIslandActions) {
                            PipCountBackButton()
                        }
                        .toolbarVisibility(.hidden, for: .tabBar)
                        .toolbarVisibility(usesIsland || destination.hidesNavigationBar ? .hidden : .automatic, for: .navigationBar)
                }
        }
        .ignoresSafeArea(.container, edges: railInset > 0 ? .trailing : [])
        .appBackground()
    }

    private var flatTabBar: some View {
        HStack(spacing: 0) {
            ForEach(PipCountTab.allCases, id: \.self) { destination in
                Button {
                    router.selectedTab = destination
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: destination.systemImage)
                            .font(.system(size: 19, weight: .regular))
                        Text(destination.title)
                            .font(MallowFont.font(.caption))
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(destination.accessibilityIdentifier)
                .accessibilityAddTraits(router.selectedTab == destination ? .isSelected : [])
            }
        }
        .foregroundStyle(ClubhouseTheme.ink)
        .background(ClubhouseTheme.paper)
        .overlay(alignment: .top) { Rectangle().fill(Color(light: 0x141414, dark: 0x101010)).frame(height: 3) }
    }

    private func selectedSymbol(for tab: PipCountTab) -> String {
        switch tab {
        case .home: "house.fill"
        case .games: "square.grid.2x2.fill"
        case .history: "clock.arrow.circlepath"
        case .stats: "chart.bar"
        }
    }

    @ViewBuilder
    private var root: some View {
        switch tab {
        case .home: HomeView()
        case .games: GamePickerView()
        case .history: GameHistoryListView()
        case .stats: SavedPlayersView()
        }
    }

    @ViewBuilder
    private func destinationView(_ destination: AppDestination) -> some View {
        switch destination {
        case .gamePicker: GamePickerView()
        case .players: SavedPlayersView()
        case .playerSetup(let gameType): PlayerSetupView(gameType: gameType)
        case .gameConfig(let gameType, let playerNames):
            GameConfigView(gameType: gameType, playerNames: playerNames)
        case .scoring(let sessionID): ScoringView(sessionID: sessionID)
        case .gameOver(let sessionID): GameOverView(sessionID: sessionID)
        case .gameDetail(let sessionID): GameDetailView(sessionID: sessionID)
        case .gameHistory: GameHistoryListView()
        case .headToHead: HeadToHeadView()
        case .playerStats(let playerName): PlayerStatsView(playerName: playerName)
        case .legalSupport: LegalSupportView()
        }
    }
}

private extension AppDestination {
    var hidesNavigationBar: Bool {
        if case .gameOver = self { return true }
        return false
    }

    var hasIslandActions: Bool {
        switch self {
        case .scoring, .gameOver, .gameDetail, .playerSetup, .gameConfig: true
        default: false
        }
    }
}

// MARK: - Onboarding

private struct OnboardingView: View {
    let finish: () -> Void
    @State private var selectedPage = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.pipCountRailInset) private var railInset

    private let pages = OnboardingPage.allCases

    var body: some View {
        VStack(spacing: 0) {
            if selectedPage != 0 {
            HStack(spacing: 8) {
                Text("pipcount")
                    .font(AppFonts.title)
                    .foregroundStyle(ClubhouseTheme.ink)

                BauhausStarburst(color: ClubhouseTheme.blue, size: 19)

                Spacer()
            }
            .padding(.horizontal, AppTheme.spacingMedium)
            .padding(.top, AppTheme.spacingSmall)
            .padding(.trailing, railInset)
            .pipCountPageContent()
            }

            GeometryReader { proxy in
                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                            OnboardingPageView(page: page, highlightsVisible: selectedPage == index, advance: primaryAction, skip: finish)
                                .frame(width: proxy.size.width, height: proxy.size.height)
                                .accessibilityHidden(selectedPage != index)
                                .id(index)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: Binding<Int?>(
                    get: { selectedPage },
                    set: { if let page = $0 { selectedPage = page } }
                ))
                .scrollIndicators(.hidden)
                .ignoresSafeArea(.container, edges: railInset > 0 ? .trailing : [])
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
            }

            if selectedPage != 0 {
            VStack(spacing: AppTheme.spacingMedium) {
                OnboardingPageDots(count: pages.count, selectedPage: selectedPage)

                AppActionButton(role: .primary(ClubhouseTheme.felt), action: primaryAction) {
                    Label(
                        selectedPage == pages.count - 1 ? "start keeping score" : "continue",
                        systemImage: "arrow.right.circle.fill"
                    )
                }
                .accessibilityIdentifier("onboarding_primary_button")

                Button("skip", action: finish)
                    .font(MallowFont.font(.body, weight: .semibold))
                    .foregroundStyle(ClubhouseTheme.ink)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityIdentifier("onboarding_skip_button")
            }
            .padding(AppTheme.spacingMedium)
            .appGlass(cornerRadius: AppTheme.cornerRadiusLarge, isInteractive: true)
            .padding(.horizontal, AppTheme.spacingMedium)
            .padding(.bottom, AppTheme.spacingSmall)
            .pipCountPageContent(maxWidth: AppTheme.formMaxWidth)
            }
        }
        .appBackground()
    }

    private func primaryAction() {
        guard selectedPage < pages.count - 1 else {
            finish()
            return
        }

        withAnimation(reduceMotion ? AppMotion.fade : AppMotion.page) {
            selectedPage += 1
        }
    }
}

private struct WelcomeScreen: View {
    let advance: () -> Void
    let skip: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.pipCountRailInset) private var railInset

    var body: some View {
        GeometryReader { geometry in
            let landscape = geometry.size.width > geometry.size.height && !dynamicTypeSize.isAccessibilitySize
            ScrollView {
                VStack(spacing: 4) {
                    brandHeader
                    if landscape {
                        HStack(alignment: .bottom, spacing: 4) {
                            welcomeField(landscape: true)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                            VStack(spacing: 4) {
                                Spacer(minLength: 0)
                                steps
                                actions
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .frame(minHeight: max(280, geometry.size.height - 52))
                    } else {
                        welcomeField(landscape: false)
                            .frame(minHeight: dynamicTypeSize.isAccessibilitySize ? 350 : max(360, geometry.size.height - 250))
                        steps
                        actions
                    }
                }
                .padding(.trailing, railInset)
                .frame(maxWidth: AppTheme.contentMaxWidth)
                .frame(maxWidth: .infinity)
            }
        }
        .background(ClubhouseTheme.paperSunken)
    }

    private var brandHeader: some View {
        HStack(spacing: 8) {
            VStack(spacing: 2) {
                HStack(spacing: 2) {
                    Rectangle().fill(ClubhouseTheme.red)
                    Circle().fill(ClubhouseTheme.blue)
                }
                HStack(spacing: 2) {
                    Image(systemName: "triangle.fill").resizable().foregroundStyle(ClubhouseTheme.yellow)
                    UnevenRoundedRectangle(topLeadingRadius: 8, topTrailingRadius: 8).fill(ClubhouseTheme.ink)
                }
            }
            .frame(width: 18, height: 18)
            .accessibilityHidden(true)
            Text("pipcount").font(MallowFont.font(size: 22, weight: .black))
            Spacer()
            Text("game night").font(MallowFont.font(.caption, weight: .bold))
        }
        .foregroundStyle(ClubhouseTheme.ink)
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .background(ClubhouseTheme.paperCard)
    }

    private func welcomeField(landscape: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("more play\nless maths")
                .font(MallowFont.font(size: 38, weight: .black, relativeTo: .largeTitle))
                .tracking(-1.2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("onboarding_page_title")
            Text("write the points, we’ll keep the score")
                .padding(.top, 18)
            Text("you keep the game going")
                .padding(.top, 5)
            Image("WelcomeDie")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: landscape ? 140 : 190, maxHeight: landscape ? 125 : 185)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, 8)
                .accessibilityHidden(true)
        }
        .font(MallowFont.font(.footnote, weight: .semibold))
        .foregroundStyle(Color.black)
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ClubhouseTheme.yellow, in: UnevenRoundedRectangle(bottomTrailingRadius: 115))
    }

    private var steps: some View {
        HStack(alignment: .top, spacing: 8) {
            step("01", "pick a game")
            step("02", "write the points")
            step("03", "keep the story")
        }
        .padding(12)
        .background(ClubhouseTheme.paperCard)
    }

    private func step(_ number: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(number).font(MallowFont.font(size: 22, weight: .heavy)).foregroundStyle(ClubhouseTheme.blue)
            Text(label).font(MallowFont.font(.caption, weight: .semibold)).foregroundStyle(ClubhouseTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var actions: some View {
        VStack(spacing: 0) {
            AppActionButton(role: .primary(ClubhouseTheme.blue), action: advance) {
                HStack { Text("let’s play"); Spacer(); Image(systemName: "arrow.right") }
            }
            .accessibilityIdentifier("onboarding_primary_button")
            Button("skip", action: skip)
                .font(MallowFont.font(.caption, weight: .semibold))
                .foregroundStyle(ClubhouseTheme.ink)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(ClubhouseTheme.paperCard)
                .accessibilityIdentifier("onboarding_skip_button")
        }
    }
}

private struct OnboardingPageView: View {
    let page: OnboardingPage
    let highlightsVisible: Bool
    let advance: () -> Void
    let skip: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        if page == .scoreFast {
            WelcomeScreen(advance: advance, skip: skip)
        } else {
        ScrollView {
            Group {
                if horizontalSizeClass == .regular && !dynamicTypeSize.isAccessibilitySize {
                    HStack(alignment: .center, spacing: AppTheme.spacingXXLarge) {
                        onboardingCopy
                            .pipCountRailHeader()
                            .frame(maxWidth: 360, alignment: .leading)

                        OnboardingArtwork(page: page, isVisible: highlightsVisible)
                            .frame(minHeight: 500)
                    }
                    .padding(.top, AppTheme.spacingLarge)
                } else {
                    VStack(alignment: .leading, spacing: AppTheme.spacingLarge) {
                        onboardingCopy
                            .pipCountRailHeader()

                        OnboardingArtwork(page: page, isVisible: highlightsVisible)
                            .frame(minHeight: dynamicTypeSize.isAccessibilitySize ? 390 : 430)
                    }
                }
            }
            .padding(.horizontal, AppTheme.spacingMedium)
            .padding(.top, AppTheme.spacingMedium)
            .padding(.bottom, 132)
            .pipCountPageContent()
        }
        .accessibilityElement(children: .contain)
        }
    }

    private var onboardingCopy: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
            Text(page.title)
                .font(AppFonts.hero)
                .foregroundStyle(ClubhouseTheme.ink)
                .multilineTextAlignment(.leading)
                .accessibilityIdentifier("onboarding_page_title")
                .accessibilityHint(Text(page.accessibilityHint))

            Rectangle()
                .fill(page.tint)
                .frame(width: 82, height: 4)
                .padding(.top, 4)
        }
    }
}

private struct OnboardingArtwork: View {
    let page: OnboardingPage
    let isVisible: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                artworkBackdrop
                    .frame(width: proxy.size.width, height: proxy.size.height)

                artworkContent
                    .padding(AppTheme.spacingMedium)
                    .frame(maxWidth: min(proxy.size.width * 0.86, 470))
                    .background {
                        RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge, style: .continuous)
                            .fill(ClubhouseTheme.paperCard.opacity(0.96))
                            .shadow(color: ClubhouseTheme.artShadow, radius: 18, y: 12)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge, style: .continuous)
                            .strokeBorder(ClubhouseTheme.ruleStrong, lineWidth: 1)
                    }
                    .rotationEffect(.degrees(page == .setupFast ? 1.4 : page == .toolsAndHistory ? -1.2 : 0))
                    .offset(y: proxy.size.height * 0.11)
            }
        }
        .frame(maxWidth: .infinity)
        .scaleEffect(isVisible || reduceMotion ? 1 : 0.965)
        .opacity(isVisible ? 1 : 0)
        .animation(reduceMotion ? AppMotion.fade : AppMotion.artEntrance, value: isVisible)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var artworkBackdrop: some View {
        switch page {
        case .scoreFast:
            PipCountGeometricArtwork(scene: .onboardingScore)
        case .setupFast:
            PipCountGeometricArtwork(scene: .onboardingSetup)
        case .toolsAndHistory:
            PipCountGeometricArtwork(scene: .onboardingHistory)
        }
    }

    @ViewBuilder
    private var artworkContent: some View {
        switch page {
        case .scoreFast:
            VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                HStack {
                    Text("round 4")
                        .columnHeaderStyle()
                    Spacer()
                    Text("live")
                        .columnHeaderStyle()
                        .foregroundStyle(ClubhouseTheme.red)
                }

                VStack(spacing: 0) {
                    LedgerRow(player: Player(name: "Mina", colorIndex: 0), score: 128, rank: 1, isLeader: true, isHighlighted: true)
                    LedgerRow(player: Player(name: "Omar", colorIndex: 1), score: 116, rank: 2)
                    LedgerRow(player: Player(name: "Jules", colorIndex: 3), score: 94, rank: 3)
                }

                HStack(spacing: AppTheme.spacingSmall) {
                    Text("Mina")
                        .columnHeaderStyle()
                    Spacer(minLength: AppTheme.spacingSmall)
                    OnboardingWritingMock()
                        .frame(width: 160, height: 48)
                }
            }
        case .setupFast:
            VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                HStack(spacing: AppTheme.spacingSmall) {
                    OnboardingGameCover(gameType: .generic, isSelected: true)
                    OnboardingGameCover(gameType: .phase10, isSelected: false)
                    OnboardingGameCover(gameType: .whatsForDinner, isSelected: false)
                }

                HStack {
                    Text("tonight's crew")
                        .columnHeaderStyle()
                    Spacer()
                    Text("saved")
                        .columnHeaderStyle()
                }

                VStack(spacing: 0) {
                    OnboardingRosterLine(name: "Mina", colorIndex: 0)
                    OnboardingRosterLine(name: "Omar", colorIndex: 1)
                    OnboardingRosterLine(name: "Jules", colorIndex: 3)
                }

                OnboardingPegStrip(currentPhase: 5)
            }
        case .toolsAndHistory:
            VStack(alignment: .leading, spacing: AppTheme.spacingSmall) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("final scores")
                            .columnHeaderStyle()

                    }

                    Spacer()

                    StampBadge(text: "final")
                }

                VStack(spacing: 0) {
                    LedgerRow(player: Player(name: "Mina", colorIndex: 0), score: 184, rank: 1, isLeader: true, isHighlighted: true)
                    LedgerRow(player: Player(name: "Omar", colorIndex: 1), score: 172, rank: 2)
                    LedgerRow(player: Player(name: "Jules", colorIndex: 3), score: 160, rank: 3)
                }

                OnboardingStatsLine()
            }
        }
    }
}

private struct OnboardingGameCover: View {
    let gameType: GameType
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 5) {
            GameTypeArtwork(gameType: gameType)
                .frame(height: 42)

            Text(gameType.displayName)
                .font(AppFonts.label)
                .foregroundStyle(isSelected ? ClubhouseTheme.felt : ClubhouseTheme.ink)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 82)
        .background(ClubhouseTheme.paperCard, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .strokeBorder(isSelected ? ClubhouseTheme.felt : ClubhouseTheme.rule, lineWidth: isSelected ? 2 : 1)
        }
    }
}

private struct OnboardingRosterLine: View {
    let name: String
    let colorIndex: Int

    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            PlayerColorPip(colorIndex: colorIndex)
            Text(name)
                .font(MallowFont.font(.body, weight: .semibold))
                .foregroundStyle(ClubhouseTheme.ink)
                .lineLimit(1)
            Spacer()
            Text("roster")
                .columnHeaderStyle()
        }
        .padding(.vertical, 7)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ClubhouseTheme.rule)
                .frame(height: 1)
        }
    }
}

private struct OnboardingPegStrip: View {
    let currentPhase: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...10, id: \.self) { phase in
                Circle()
                    .fill(
                        phase < currentPhase
                            ? ClubhouseTheme.felt
                            : phase == currentPhase
                                ? ClubhouseTheme.brass
                                : ClubhouseTheme.paperSunken
                    )
                    .frame(width: 13, height: 13)
                    .overlay {
                        Circle()
                            .stroke(ClubhouseTheme.rule, lineWidth: 1)
                    }
            }
        }
        .padding(.top, 3)
    }
}

private struct OnboardingWritingMock: View {
    var body: some View {
        HStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .fill(Color.white)

                // A little hand-drawn 7: the handwriting entry, in miniature.
                Path { path in
                    path.move(to: CGPoint(x: 14, y: 12))
                    path.addLine(to: CGPoint(x: 40, y: 12))
                    path.addLine(to: CGPoint(x: 24, y: 40))
                }
                .stroke(ClubhouseTheme.ink, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .padding(4)

                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .strokeBorder(ClubhouseTheme.ink.opacity(0.72), lineWidth: 1)
            }
            .frame(width: 60, height: 48)

            ZStack {
                Circle()
                    .fill(ClubhouseTheme.blue)
                    .frame(width: 34, height: 34)

                Image(systemName: "checkmark")
                    .font(MallowFont.font(size: 15, weight: .black))
                    .foregroundStyle(ClubhouseTheme.onPrimary)
            }
        }
    }
}

private struct OnboardingStatsLine: View {
    var body: some View {
        HStack(spacing: AppTheme.spacingSmall) {
            PlayerColorPip(colorIndex: 0, size: 12)
            Text("mina leads head-to-head")
                .font(AppFonts.label)
                .foregroundStyle(ClubhouseTheme.ink)
                .lineLimit(1)
            Spacer()
            Text("3-1")
                .font(AppFonts.scoreSmall)
                .monospacedDigit()
                .foregroundStyle(ClubhouseTheme.brass)
        }
        .padding(AppTheme.spacingSmall)
        .background(ClubhouseTheme.paperSunken, in: RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .strokeBorder(ClubhouseTheme.rule, lineWidth: 1)
        }
    }
}

private struct OnboardingPageDots: View {
    let count: Int
    let selectedPage: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == selectedPage ? ClubhouseTheme.felt : ClubhouseTheme.ink.opacity(0.28))
                    .frame(width: index == selectedPage ? 24 : 8, height: 8)
                    .opacity(index == selectedPage ? 1 : 0.55)
                    .animation(reduceMotion ? AppMotion.fade : AppMotion.state, value: selectedPage)
            }
        }
        .accessibilityLabel("Onboarding page \(selectedPage + 1) of \(count)")
    }
}

private enum OnboardingPage: CaseIterable, Identifiable {
    case scoreFast
    case setupFast
    case toolsAndHistory

    var id: Self { self }

    var title: String {
        switch self {
        case .scoreFast:
            return "put the score pad down"
        case .setupFast:
            return "set up in seconds"
        case .toolsAndHistory:
            return "every night becomes history"
        }
    }

    var accessibilityHint: String {
        switch self {
        case .scoreFast: "pipcount replaces the notes app, napkin, and 'who's winning?'"
        case .setupFast: "pick a game, add your crew once, reuse them every night"
        case .toolsAndHistory: "final scores, stats, and rematches — saved automatically"
        }
    }

    var tint: Color {
        switch self {
        case .scoreFast:
            return ClubhouseTheme.blue
        case .setupFast:
            return ClubhouseTheme.red
        case .toolsAndHistory:
            return ClubhouseTheme.green
        }
    }
}
