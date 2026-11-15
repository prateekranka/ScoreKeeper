import SwiftUI

struct AppTheme {
    static let cornerRadiusXSmall: CGFloat = 8
    static let cornerRadiusSmall: CGFloat = 12
    static let cornerRadiusMedium: CGFloat = 18
    static let cornerRadiusLarge: CGFloat = 28
    static let cornerRadiusXLarge: CGFloat = 36

    static let spacing4: CGFloat = 4
    static let spacingXSmall: CGFloat = 6
    static let spacing8: CGFloat = 8
    static let spacingSmall: CGFloat = 10
    static let spacing12: CGFloat = 12
    static let spacingMedium: CGFloat = 16
    static let spacing20: CGFloat = 20
    static let spacingLarge: CGFloat = 24
    static let spacingXLarge: CGFloat = 32
    static let spacingXXLarge: CGFloat = 44
    static let spacing56: CGFloat = 56

    /// Keeps phone layouts generous while allowing iPad screens to use the
    /// extra room instead of stretching every card edge to edge.
    static let contentMaxWidth: CGFloat = 1_080
    static let formMaxWidth: CGFloat = 760
    static let compactArtHeight: CGFloat = 176
    static let heroArtHeight: CGFloat = 248
    static let regularHeroArtHeight: CGFloat = 330
}

enum AppMotion {
    static let pressIn = Animation.spring(response: 0.16, dampingFraction: 0.90)
    static let pressOut = Animation.spring(response: 0.28, dampingFraction: 0.78)
    static let fade = Animation.easeOut(duration: 0.18)
    static let state = Animation.spring(duration: 0.3, bounce: 0.1)
    static let page = Animation.spring(duration: 0.4, bounce: 0)
    static let theme = Animation.spring(response: 0.44, dampingFraction: 0.82)
    static let celebration = Animation.spring(response: 0.58, dampingFraction: 0.74)
    static let artEntrance = Animation.spring(response: 0.68, dampingFraction: 0.78)
    static let artExit = Animation.easeOut(duration: 0.18)
    static let stagger = Animation.easeOut(duration: 0.2)
}

private struct PipCountPageIsExitingKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Set by the root router just before a programmatic navigation change so
    /// large page artwork can resolve its composition before the screen moves.
    var pipCountPageIsExiting: Bool {
        get { self[PipCountPageIsExitingKey.self] }
        set { self[PipCountPageIsExitingKey.self] = newValue }
    }
}

struct PipCountPaperBackground: View {
    var body: some View {
        ClubhouseTheme.paper
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private struct AppBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(PipCountPaperBackground().ignoresSafeArea())
    }
}

private struct PipCountPageContentModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let requestedMaxWidth: CGFloat?

    func body(content: Content) -> some View {
        let width = requestedMaxWidth ?? (horizontalSizeClass == .regular ? AppTheme.contentMaxWidth : .infinity)

        content
            .frame(maxWidth: width, alignment: .top)
            .frame(maxWidth: .infinity, alignment: .top)
    }
}

extension View {
    func appBackground() -> some View {
        modifier(AppBackgroundModifier())
    }

    /// Centers page content on iPad while remaining edge-to-edge on iPhone.
    func pipCountPageContent(maxWidth: CGFloat? = nil) -> some View {
        modifier(PipCountPageContentModifier(requestedMaxWidth: maxWidth))
    }

    /// Compatibility alias retained for production screens built during the
    /// responsive redesign. It uses the same single source of truth as the
    /// newer `pipCountPageContent` API.
    func responsiveContentWidth(maxWidth: CGFloat? = nil) -> some View {
        pipCountPageContent(maxWidth: maxWidth)
    }
}
