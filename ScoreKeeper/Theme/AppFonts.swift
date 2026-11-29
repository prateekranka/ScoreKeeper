import SwiftUI

/// PipCount type: Allo, the canvas --font-ui ("Allo Variable").
///
/// The app bundles static instances of the variable font. Text sizes use the
/// text optical size (opsz 14); sizes from 24 points use the display optical
/// size (opsz 32), as a browser does with font-optical-sizing: auto.
struct PipFont {
    static let fontUI = "Allo"
    static let displayThreshold: CGFloat = 24

    static func name(_ weight: Font.Weight, size: CGFloat = 17) -> String {
        let family = size >= displayThreshold ? "\(fontUI)Display" : fontUI
        let style: String
        switch weight {
        case .thin: style = "Thin"
        case .ultraLight: style = "ExtraLight"
        case .light: style = "Light"
        case .medium: style = "Medium"
        case .semibold: style = "SemiBold"
        case .bold: style = "Bold"
        case .heavy: style = "ExtraBold"
        case .black: style = "Black"
        default: style = "Regular"
        }
        return "\(family)-\(style)"
    }

    static func font(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        let sizes: [Font.TextStyle: CGFloat] = [.largeTitle: 34, .title: 28, .title2: 22, .title3: 20, .headline: 17, .body: 17, .callout: 16, .subheadline: 15, .footnote: 13, .caption: 12, .caption2: 11]
        let size = sizes[style] ?? 17
        return .custom(name(weight, size: size), size: size, relativeTo: style)
    }

    static func font(size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(name(weight, size: size), size: size, relativeTo: style)
    }
}

struct AppFonts {
    static let size1: CGFloat = 1
    static let size12: CGFloat = 12
    static let size13: CGFloat = 13
    static let size14: CGFloat = 14
    static let size15: CGFloat = 15
    static let size17: CGFloat = 17
    static let size18: CGFloat = 18
    static let size19: CGFloat = 19
    static let size20: CGFloat = 20
    static let size21: CGFloat = 21
    static let size22: CGFloat = 22
    static let size28: CGFloat = 28
    static let size32: CGFloat = 32
    static let size34: CGFloat = 34
    static let size38: CGFloat = 38
    static let size48: CGFloat = 48
    static let size60: CGFloat = 60

    static let regularWeight: Font.Weight = .regular
    static let semiboldWeight: Font.Weight = .semibold
    static let boldWeight: Font.Weight = .bold
    static let heavyWeight: Font.Weight = .black

    static let displayLineHeight: CGFloat = 1.1
    static let headingLineHeight: CGFloat = 1.2
    static let bodyLineHeight: CGFloat = 1.4
    static let captionLineHeight: CGFloat = 1.3
    static let normalTracking: CGFloat = 0
    static let tightTracking: CGFloat = -0.02

    static let canvasDisplay = PipFont.font(size: 48, weight: heavyWeight, relativeTo: .largeTitle)
    static let canvasTitle = PipFont.font(.title, weight: heavyWeight)
    static let canvasTitle2 = PipFont.font(.title2, weight: boldWeight)
    static let canvasTitle3 = PipFont.font(.title3, weight: boldWeight)
    static let canvasHeadline = PipFont.font(.headline, weight: semiboldWeight)
    static let canvasCaption = PipFont.font(.caption, weight: regularWeight)
    static let canvasScore = PipFont.font(size: 34, weight: heavyWeight, relativeTo: .title)

    static func systemFont(size: CGFloat, weight: Font.Weight? = nil, design: Font.Design? = nil) -> Font {
        .system(size: size, weight: weight, design: design)
    }

    static func size(_ size: CGFloat, weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        PipFont.font(size: size, weight: weight, relativeTo: style)
    }


    static let display = PipFont.font(.largeTitle, weight: .black)
    static let largeTitle = PipFont.font(.largeTitle, weight: .black)
    static let hero = PipFont.font(.largeTitle, weight: .black)
    static let title = PipFont.font(.title2, weight: .black)
    static let headline = PipFont.font(.headline, weight: .bold)
    static let tileTitle = PipFont.font(.title2, weight: .black)
    static let body = PipFont.font(.body)
    static let label = PipFont.font(.body, weight: .medium)
    static let caption = label
    static let columnHeader = PipFont.font(.body, weight: .black)
    static let scoreDisplay = PipFont.font(.largeTitle, weight: .black)
    static func scoreHero(_ size: CGFloat) -> Font {
        PipFont.font(size: size, weight: .black, relativeTo: .largeTitle)
    }
    static let scoreMedium = PipFont.font(.title, weight: .black)
    static let scoreSmall = PipFont.font(.title2, weight: .black)
}

struct ColumnHeaderModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(AppFonts.columnHeader)
            .foregroundStyle(PipColor.textSecondary)
    }
}

extension View {
    func columnHeaderStyle() -> some View {
        modifier(ColumnHeaderModifier())
    }
}
