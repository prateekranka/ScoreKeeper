import SwiftUI

struct MallowFont {
    static func name(_ weight: Font.Weight) -> String {
        switch weight {
        case .ultraLight: return "Mallow-Thin"
        case .thin: return "Mallow-ExtraLight"
        case .light: return "Mallow-Light"
        case .medium: return "Mallow-Medium"
        case .semibold: return "Mallow-SemiBold"
        case .bold: return "Mallow-Bold"
        case .heavy: return "Mallow-ExtraBold"
        case .black: return "Mallow-Black"
        default: return "Mallow-Regular"
        }
    }

    static func font(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        let sizes: [Font.TextStyle: CGFloat] = [.largeTitle: 34, .title: 28, .title2: 22, .title3: 20, .headline: 17, .body: 17, .callout: 16, .subheadline: 15, .footnote: 13, .caption: 12, .caption2: 11]
        return .custom(name(weight), size: sizes[style] ?? 17, relativeTo: style)
    }

    static func font(size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(name(weight), size: size, relativeTo: style)
    }
}

struct AppFonts {
    static let display = MallowFont.font(.largeTitle, weight: .black)
    static let largeTitle = MallowFont.font(.largeTitle, weight: .black)
    static let hero = MallowFont.font(.largeTitle, weight: .black)
    static let title = MallowFont.font(.title2, weight: .black)
    static let headline = MallowFont.font(.headline, weight: .bold)
    static let tileTitle = MallowFont.font(.title2, weight: .black)
    static let body = MallowFont.font(.body)
    static let label = MallowFont.font(.body, weight: .medium)
    static let caption = label
    static let columnHeader = MallowFont.font(.body, weight: .black)
    static let scoreDisplay = MallowFont.font(.largeTitle, weight: .black)
    static func scoreHero(_ size: CGFloat) -> Font {
        MallowFont.font(size: size, weight: .black, relativeTo: .largeTitle)
    }
    static let scoreMedium = MallowFont.font(.title, weight: .black)
    static let scoreSmall = MallowFont.font(.title2, weight: .black)
}

struct ColumnHeaderModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(AppFonts.columnHeader)
            .foregroundStyle(ClubhouseTheme.inkMuted)
    }
}

extension View {
    func columnHeaderStyle() -> some View {
        modifier(ColumnHeaderModifier())
    }
}
