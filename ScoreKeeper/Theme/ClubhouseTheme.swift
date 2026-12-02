import SwiftUI

/// Tier 1: colour primitives. Raw values named by hue or material, each with a
/// light and a dark value. Feature code uses the roles in `PipColor` instead.
struct ClubhouseTheme {
    // MARK: Paper and ink

    static let paper = Color(light: 0xEFEBE0, dark: 0x161616)
    static let paperCard = Color(light: 0xF8F5EC, dark: 0x242424)
    static let paperSunken = Color(light: 0xE4DFD2, dark: 0x303030)
    static let paperElevated = Color(light: 0xFDFBEE, dark: 0x2E2E2E)
    static let ink = Color(light: 0x141414, dark: 0xF8F5EC)
    static let inkMuted = Color(light: 0x5E5B53, dark: 0xB7B4AA)

    // MARK: PipCount Bauhaus palette (print-ink references)

    static let blue = Color(light: 0x334B89, dark: 0x5F7FE0)
    static let blueDeep = Color(light: 0x1C4B62, dark: 0x8CB8D6)
    static let red = Color(light: 0xCD3318, dark: 0xE55035)
    static let yellow = Color(light: 0xE8A519, dark: 0xF2B830)
    static let green = Color(light: 0x015551, dark: 0x4BB8A9)
    static let sky = Color(light: 0xDDE5EA, dark: 0x22303D)
    static let coral = Color(light: 0xFE4F2D, dark: 0xFF7256)
    static let lilac = Color(light: 0x6D529E, dark: 0xA992DC)

    static let palette: [Color] = [blue, red, yellow, green, ink]

    // MARK: Other primitives

    static let brass = Color(light: 0x7A5300, dark: 0xF2B830)
    static let blueBright = Color(light: 0x1C4B62, dark: 0x8CB8D6)
    static let redDeep = Color(light: 0xB02914, dark: 0xFF7861)
    static let nearBlack = Color(light: 0x141414, dark: 0x141414)
    static let white = Color(light: 0xF8F5EC, dark: 0xF8F5EC)
    static let stone = Color(light: 0xC8C2B4, dark: 0x4E4C46)
    static let woodgrain = Color(light: 0xC9B99F, dark: 0x40372F)
    static let shadowBrown = Color(light: 0x141414, dark: 0x000000)
    static let shadowUmber = Color(light: 0x141414, dark: 0x000000)
    // MARK: Seat primitives (canvas --palette-* and --seat-*)

    static let blueSeat = Color(light: 0x1F44B5, dark: 0x5478FF)
    static let redSeat = Color(light: 0xE1251B, dark: 0xE6463E)
    static let orange = Color(light: 0xB94C00, dark: 0xFF9940)
    static let brown = Color(light: 0x89501E, dark: 0xB97D48)
    static let teal = Color(light: 0x00838F, dark: 0x56C8D2)
    static let pink = Color(light: 0xD43A73, dark: 0xFF9DB2)
    static let violet = Color(light: 0x8B48BE, dark: 0xB89AEE)
    static let lime = Color(light: 0x8CB51D, dark: 0x81A800)
    static let navy = Color(light: 0x14234E, dark: 0x5C91D2)
    static let wine = Color(light: 0x722239, dark: 0xC45B68)
    static let slate = Color(light: 0x63717B, dark: 0xA7B5C2)
    static let sand = Color(light: 0xBD9A61, dark: 0xD9C08A)
    static let magenta = Color(light: 0xA10093, dark: 0xD85ACF)
    /// Darker edges for light seats on paper (canvas --seat-3/10/14-edge).
    static let yellowEdge = Color(light: 0x897000, dark: 0xEDBB00)
    static let limeEdge = Color(light: 0x527000, dark: 0x81A800)
    static let sandEdge = Color(light: 0x856422, dark: 0xD9C08A)

    // MARK: Other neutrals

    /// Control outlines (canvas --border-control).
    static let controlGray = Color(light: 0x767676, dark: 0x969696)
    /// Paper behind Pip (canvas --art-pip-backdrop).
    static let pipPaper = Color(light: 0xFFFFFF, dark: 0xCFCDC4)
    /// Near-black that stays dark in both modes.
    static let charcoal = Color(light: 0x141414, dark: 0x101010)
    /// Blue focus ring in light mode, paper ring in dark mode.
    static let focusInk = Color(light: 0x1F44B5, dark: 0xF6F5F0)
}

/// Tier 2: colour roles.
///
/// Screens and components use these names, not the primitives in
/// `ClubhouseTheme`. A role names a job ("main action fill"), so the right
/// colour follows from the job, and a theme change only repoints roles here.
/// Names follow the semantic tokens on the Doop canvas: `surfacePage` is
/// `--surface-page`, `accentPrimary` is `--accent-primary`, and so on.
/// Artwork (Pip, game tile art, Bauhaus compositions) may use the
/// `ClubhouseTheme` primitives directly, because there the colour is the art.
enum PipColor {
    // MARK: Surfaces

    /// Screen ground. Canvas: --surface-page.
    static let surfacePage = ClubhouseTheme.paper
    /// Cards, rows and sheets. Canvas: --surface-card.
    static let surfaceCard = ClubhouseTheme.paperCard
    /// Wells, inputs, pressed rows and stamps. Canvas: --surface-sunken.
    static let surfaceSunken = ClubhouseTheme.paperSunken
    /// Surfaces above cards, such as popovers. Canvas: --surface-raised.
    static let surfaceRaised = ClubhouseTheme.paperElevated
    /// Quiet blue wells behind artwork and tiles. Canvas: --surface-tint.
    static let surfaceTint = ClubhouseTheme.sky
    static let artBackdrop = ClubhouseTheme.sky
    static let surfaceScorecard = Color(light: 0xFFFFFF, dark: 0x2E2E2E)
    /// Solid ink fills: ink buttons, the deck and filled badges.
    /// The canvas paints these with --text-primary (AppActionButton ink tone).
    static let surfaceInverse = ClubhouseTheme.ink
    /// Bars and headers that stay dark in light and dark mode.
    /// Canvas: --surface-dark.
    static let surfaceDark = ClubhouseTheme.charcoal

    // MARK: Text and icons

    /// Canvas: --text-primary.
    static let textPrimary = ClubhouseTheme.ink
    /// Canvas: --text-secondary.
    static let textSecondary = ClubhouseTheme.inkMuted
    /// Blue text and links. Brighter blue in dark mode for contrast.
    /// Canvas: --text-link.
    static let textLink = ClubhouseTheme.blueBright
    /// Red text, such as stamps and errors. Canvas: --text-danger.
    static let textDanger = ClubhouseTheme.redDeep
    /// Text on `accentPrimary` and `accentDanger`. Canvas: --text-on-accent.
    static let textOnAccent = ClubhouseTheme.white
    /// Text on `accentHighlight`. Canvas: --text-on-highlight.
    static let textOnHighlight = ClubhouseTheme.nearBlack
    /// Text on `surfaceInverse`. Canvas: --text-on-inverse.
    static let textOnInverse = ClubhouseTheme.paperCard
    /// Text on `surfaceSelected`. Canvas: --text-on-selected.
    static let textOnSelected = ClubhouseTheme.paper
    /// Text on `accentSuccess`. Canvas: --text-on-success.
    static let textOnSuccess = Color(light: 0xFFFFFF, dark: 0x141414)

    // MARK: Borders and lines

    /// Hairlines between rows and quiet outlines. Canvas: --border-hairline.
    static var borderHairline: Color { ClubhouseTheme.ink.opacity(0.115) }
    /// Panel and field outlines. Canvas: --border-panel.
    static let borderPanel = ClubhouseTheme.stone
    /// Strong outlines, such as an unselected plan. Canvas: --border-strong.
    static var borderStrong: Color { ClubhouseTheme.ink.opacity(0.40) }
    /// Full ink outlines in UI. Canvas: --border-bold.
    static let borderBold = ClubhouseTheme.ink
    /// Canvas: --border-focus.
    static let borderFocus = ClubhouseTheme.focusInk
    static let borderWood = ClubhouseTheme.woodgrain
    /// Outlines of secondary buttons and fields. Canvas: --border-control.
    static let borderControl = ClubhouseTheme.controlGray

    // MARK: Accents

    /// Main action fill: primary buttons and the current page.
    /// Canvas: --accent-primary.
    static let accentPrimary = ClubhouseTheme.blue
    static let accentPrimaryStrong = ClubhouseTheme.blueDeep
    static let accentLacquer = ClubhouseTheme.red
    /// Destructive fill: end game and delete. Canvas: --accent-danger.
    static let accentDanger = ClubhouseTheme.red
    /// Time running out, such as the last 10 seconds of the timer.
    /// Canvas: --accent-urgent.
    static let accentUrgent = ClubhouseTheme.red
    /// Yellow highlight fill: Pro offer, running timer, dice selection.
    /// Canvas: --accent-highlight.
    static let accentHighlight = ClubhouseTheme.yellow
    /// A win or a positive change. Canvas: --accent-success.
    static let accentSuccess = ClubhouseTheme.green
    /// Leader name, crown and winning score. Canvas: --accent-leader.
    static let accentLeader = ClubhouseTheme.brass

    // MARK: States

    /// Selected chips and controls. Never a seat colour. Canvas: --surface-selected.
    static let surfaceSelected = ClubhouseTheme.ink
    /// Disabled control fill and its text. Canvas: --surface-disabled, --text-on-disabled.
    static let surfaceDisabled = ClubhouseTheme.paperSunken
    static let textOnDisabled = ClubhouseTheme.inkMuted
    /// Row wash behind the leader. Canvas: --surface-leader-wash.
    static var surfaceLeaderWash: Color { ClubhouseTheme.brass.opacity(0.12) }

    // MARK: Tints

    /// Fixed Bauhaus colours that name a thing, not a state: game types,
    /// scoring tools, statistic accents and decorative rules.
    /// Canvas: --tint-blue, --tint-red, --tint-yellow, --tint-green.
    static let tintBlue = ClubhouseTheme.blue
    static let tintRed = ClubhouseTheme.red
    static let tintYellow = ClubhouseTheme.yellow
    static let tintGreen = ClubhouseTheme.green
    static let tintCoral = ClubhouseTheme.coral
    static let tintViolet = ClubhouseTheme.lilac

    // MARK: Players

    static let seat1 = ClubhouseTheme.blueSeat
    static let seat2 = ClubhouseTheme.redSeat
    static let seat3 = ClubhouseTheme.yellow
    static let seat4 = ClubhouseTheme.green
    static let seat5 = ClubhouseTheme.orange
    static let seat6 = ClubhouseTheme.brown
    static let seat7 = ClubhouseTheme.teal
    static let seat8 = ClubhouseTheme.pink
    static let seat9 = ClubhouseTheme.violet
    static let seat10 = ClubhouseTheme.lime
    static let seat11 = ClubhouseTheme.navy
    static let seat12 = ClubhouseTheme.wine
    static let seat13 = ClubhouseTheme.slate
    static let seat14 = ClubhouseTheme.sand
    static let seat15 = ClubhouseTheme.magenta

    static let seat1Edge = seat1
    static let seat2Edge = seat2
    static let seat3Edge = ClubhouseTheme.yellowEdge
    static let seat4Edge = seat4
    static let seat5Edge = seat5
    static let seat6Edge = seat6
    static let seat7Edge = seat7
    static let seat8Edge = seat8
    static let seat9Edge = seat9
    static let seat10Edge = ClubhouseTheme.limeEdge
    static let seat11Edge = seat11
    static let seat12Edge = seat12
    static let seat13Edge = seat13
    static let seat14Edge = ClubhouseTheme.sandEdge
    static let seat15Edge = seat15

    /// Seat colour for a zero-based player index. Canvas: --seat-1 to --seat-15.
    static func seat(_ index: Int) -> Color { PlayerColors.color(for: index) }
    /// Outline of a player mark for a zero-based player index.
    /// Canvas: --seat-1-edge to --seat-15-edge.
    static func seatEdge(_ index: Int) -> Color { PlayerColors.edge(for: index) }
    /// Quiet ink edge for seat swatches. Canvas: --border-seat-swatch.
    static var borderSeatSwatch: Color { ClubhouseTheme.ink.opacity(0.25) }
    /// Share of seat colour mixed into paper on score bands. Canvas: --seat-band-mix.
    static let seatBandMix = 0.35

    // MARK: Effects

    /// Canvas: --shadow-card.
    static let shadowCard = Color(light: 0x41352A, lightAlpha: 0.17, dark: 0x000000, darkAlpha: 0.55)
    /// Canvas: --shadow-art.
    static var shadowArt: Color { ClubhouseTheme.shadowUmber.opacity(0.20) }
    /// Canvas: --effect-sheen.
    static let effectSheen = Color(light: 0xFFFFFF, lightAlpha: 0.68, dark: 0xF6F5F0, darkAlpha: 0.16)
    /// Canvas: --effect-grain.
    static let effectGrain = Color(light: 0x141414, lightAlpha: 0.10, dark: 0xF6F5F0, darkAlpha: 0.08)
    /// Paper behind Pip. Canvas: --art-pip-backdrop.
    static let artPipBackdrop = ClubhouseTheme.pipPaper

    @available(*, deprecated, renamed: "surfaceScorecard")
    static var pcSurface: Color { surfaceScorecard }
    @available(*, deprecated, renamed: "textOnSelected")
    static var pcOnSelected: Color { textOnSelected }
    @available(*, deprecated, renamed: "textOnDisabled")
    static var pcOnDisabled: Color { textOnDisabled }
    @available(*, deprecated, renamed: "borderControl")
    static var pcControlBorder: Color { borderControl }
    @available(*, deprecated, renamed: "surfaceSelected")
    static var pcSelected: Color { surfaceSelected }
    @available(*, deprecated, renamed: "surfaceDisabled")
    static var pcDisabled: Color { surfaceDisabled }
    @available(*, deprecated, renamed: "surfaceLeaderWash")
    static var pcLeaderWash: Color { surfaceLeaderWash }
    @available(*, deprecated, renamed: "borderSeatSwatch")
    static var pcSeatEdge: Color { borderSeatSwatch }
    @available(*, deprecated, renamed: "seatBandMix")
    static var pcBandMix: Double { seatBandMix }
    @available(*, deprecated, renamed: "artPipBackdrop")
    static var pcPipBackdrop: Color { artPipBackdrop }

    @available(*, deprecated, renamed: "surfaceDisabled")
    static var disabled: Color { surfaceDisabled }
    @available(*, deprecated, renamed: "surfaceSelected")
    static var selected: Color { surfaceSelected }
    @available(*, deprecated, renamed: "surfaceLeaderWash")
    static var leaderWash: Color { surfaceLeaderWash }
    @available(*, deprecated, renamed: "borderSeatSwatch")
    static var seatEdge: Color { borderSeatSwatch }
    @available(*, deprecated, renamed: "seatBandMix")
    static var bandMix: Double { seatBandMix }
    @available(*, deprecated, renamed: "artPipBackdrop")
    static var pipBackdrop: Color { artPipBackdrop }

    @available(*, deprecated, renamed: "accentPrimary")
    static var pcAction: Color { accentPrimary }
    @available(*, deprecated, renamed: "accentDanger")
    static var pcDestructive: Color { accentDanger }
    @available(*, deprecated, renamed: "accentSuccess")
    static var pcSuccess: Color { accentSuccess }
    @available(*, deprecated, renamed: "accentHighlight")
    static var pcWarning: Color { accentHighlight }
    @available(*, deprecated, renamed: "textLink")
    static var pcDarkBlueText: Color { textLink }
    @available(*, deprecated, renamed: "textDanger")
    static var pcStampText: Color { textDanger }
    @available(*, deprecated, renamed: "textDanger")
    static var pcDestructiveText: Color { textDanger }
    @available(*, deprecated, renamed: "textOnAccent")
    static var pcOnAction: Color { textOnAccent }
    @available(*, deprecated, renamed: "textOnAccent")
    static var pcOnDestructive: Color { textOnAccent }
    @available(*, deprecated, renamed: "textOnHighlight")
    static var pcOnWarning: Color { textOnHighlight }
    @available(*, deprecated, renamed: "textOnSuccess")
    static var pcOnGreen: Color { textOnSuccess }
    @available(*, deprecated, renamed: "textOnSuccess")
    static var pcOnSuccess: Color { textOnSuccess }
    @available(*, deprecated, renamed: "seat5")
    static var pcP4: Color { seat5 }
    @available(*, deprecated, renamed: "seat6")
    static var pcP5: Color { seat6 }
    @available(*, deprecated, renamed: "seat7")
    static var pcP6: Color { seat7 }
    @available(*, deprecated, renamed: "seat8")
    static var pcP7: Color { seat8 }
    @available(*, deprecated, renamed: "seat9")
    static var pcSeat9: Color { seat9 }
    @available(*, deprecated, renamed: "seat10")
    static var pcSeat10: Color { seat10 }
    @available(*, deprecated, renamed: "seat11")
    static var pcSeat11: Color { seat11 }
    @available(*, deprecated, renamed: "seat12")
    static var pcSeat12: Color { seat12 }
    @available(*, deprecated, renamed: "seat13")
    static var pcSeat13: Color { seat13 }
    @available(*, deprecated, renamed: "seat14")
    static var pcSeat14: Color { seat14 }
    @available(*, deprecated, renamed: "seat15")
    static var pcSeat15: Color { seat15 }
    @available(*, deprecated, renamed: "seat1Edge")
    static var pcSeat1Edge: Color { seat1Edge }
    @available(*, deprecated, renamed: "seat2Edge")
    static var pcSeat2Edge: Color { seat2Edge }
    @available(*, deprecated, renamed: "seat3Edge")
    static var pcSeat3Edge: Color { seat3Edge }
    @available(*, deprecated, renamed: "seat4Edge")
    static var pcSeat4Edge: Color { seat4Edge }
    @available(*, deprecated, renamed: "seat5Edge")
    static var pcSeat5Edge: Color { seat5Edge }
    @available(*, deprecated, renamed: "seat6Edge")
    static var pcSeat6Edge: Color { seat6Edge }
    @available(*, deprecated, renamed: "seat7Edge")
    static var pcSeat7Edge: Color { seat7Edge }
    @available(*, deprecated, renamed: "seat8Edge")
    static var pcSeat8Edge: Color { seat8Edge }
    @available(*, deprecated, renamed: "seat9Edge")
    static var pcSeat9Edge: Color { seat9Edge }
    @available(*, deprecated, renamed: "seat10Edge")
    static var pcSeat10Edge: Color { seat10Edge }
    @available(*, deprecated, renamed: "seat11Edge")
    static var pcSeat11Edge: Color { seat11Edge }
    @available(*, deprecated, renamed: "seat12Edge")
    static var pcSeat12Edge: Color { seat12Edge }
    @available(*, deprecated, renamed: "seat13Edge")
    static var pcSeat13Edge: Color { seat13Edge }
    @available(*, deprecated, renamed: "seat14Edge")
    static var pcSeat14Edge: Color { seat14Edge }
    @available(*, deprecated, renamed: "seat15Edge")
    static var pcSeat15Edge: Color { seat15Edge }

    /// Text colour for a solid button fill.
    static func textOn(_ fill: Color) -> Color {
        if fill == surfaceInverse { return textOnInverse }
        if fill == accentHighlight { return textOnHighlight }
        return textOnAccent
    }
}

enum PipTint {
    case blue, red, green, yellow, ink

    var color: Color {
        switch self {
        case .blue: PipColor.tintBlue
        case .red: PipColor.tintRed
        case .green: PipColor.tintGreen
        case .yellow: PipColor.tintYellow
        case .ink: PipColor.textPrimary
        }
    }
}

extension Color {
    init(light: UInt, dark: UInt) {
        self.init(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    /// A colour with its own opacity in each mode, as in a canvas rgba() token.
    init(light: UInt, lightAlpha: Double, dark: UInt, darkAlpha: Double) {
        self.init(UIColor { traits in
            let isDark = traits.userInterfaceStyle == .dark
            return UIColor(hex: isDark ? dark : light).withAlphaComponent(isDark ? darkAlpha : lightAlpha)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

enum PipDiceArtwork {
    static let face = UIColor(red: 0.97, green: 0.77, blue: 0, alpha: 1)
    static let rim = UIColor(red: 0.65, green: 0.47, blue: 0, alpha: 1)
    static let pip = UIColor(white: 0.08, alpha: 1)
}
