import SwiftUI

struct AppTheme {
    static let tileTrailingRadius: CGFloat = 72
    static let cornerRadiusXSmall: CGFloat = 8
    static let cornerRadiusSmall: CGFloat = 12
    static let cornerRadiusMedium: CGFloat = 18
    static let cornerRadiusLarge: CGFloat = 28
    static let cornerRadiusXLarge: CGFloat = 36

    static let spacingNone: CGFloat = 0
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

    static let spacing1: CGFloat = 1
    static let spacing2: CGFloat = 2
    static let spacing3: CGFloat = 3
    static let spacing5: CGFloat = 5
    static let spacing7: CGFloat = 7
    static let spacing9: CGFloat = 9
    static let spacing11: CGFloat = 11
    static let spacing14: CGFloat = 14
    static let spacing18: CGFloat = 18
    static let spacing22: CGFloat = 22
    static let spacing28: CGFloat = 28
    static let spacing52: CGFloat = 52
    static let spacing72: CGFloat = 72
    static let spacing112: CGFloat = 112
    static let spacing132: CGFloat = 132

    static let cornerRadius5: CGFloat = 5
    static let cornerRadius9: CGFloat = 9
    static let cornerRadius14: CGFloat = 14
    static let cornerRadius20: CGFloat = 20
    static let cornerRadius22: CGFloat = 22
    static let cornerRadius26: CGFloat = 26
    static let cornerRadius30: CGFloat = 30
    static let cornerRadius48: CGFloat = 48
    static let cornerRadius56: CGFloat = 56
    static let cornerRadius58: CGFloat = 58
    static let cornerRadius100: CGFloat = 100
    static let cornerRadius115: CGFloat = 115

    static let screenMarginCompact = spacingMedium
    static let screenMarginRegular = spacingLarge
    static let touchMinimum = spacingXXLarge
    static let icon16: CGFloat = 16
    static let icon20: CGFloat = 20
    static let icon24: CGFloat = 24
    static let icon28: CGFloat = 28
    static let stroke1: CGFloat = 1
    static let stroke1_5: CGFloat = 1.5
    static let stroke2: CGFloat = 2
    static let stroke3: CGFloat = 3
    static let readableWidth: CGFloat = 640
    static let sidebarWidth: CGFloat = 280
    static let regularBreakpoint: CGFloat = 600
    static let wideBreakpoint: CGFloat = 1000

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
    static let loadingSpin = Animation.linear(duration: 1).repeatForever(autoreverses: false)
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
        PipColor.surfacePage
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
