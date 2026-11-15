import SwiftUI

struct ClubhouseTheme {
    // MARK: Paper and ink

    static let paper = Color(light: 0xF6F5F0, dark: 0x161616)
    static let paperCard = Color(light: 0xFFFFFF, dark: 0x242424)
    static let paperSunken = Color(light: 0xE9E7E0, dark: 0x303030)
    static let paperElevated = Color(light: 0xFFFDF8, dark: 0x2E2E2E)
    static let ink = Color(light: 0x141414, dark: 0xF6F5F0)
    static let inkMuted = Color(light: 0x5E5D58, dark: 0xB7B6AE)

    // MARK: PipCount Bauhaus palette

    static let blue = Color(light: 0x1F44B5, dark: 0x2E54CC)
    static let blueDeep = Color(light: 0x1F44B5, dark: 0x2E54CC)
    static let red = Color(light: 0xE1251B, dark: 0xD2281F)
    static let yellow = Color(light: 0xF7C400, dark: 0xEDBB00)
    static let green = Color(light: 0x005D2D, dark: 0x76D69D)
    static let sky = Color(light: 0xD7E7F7, dark: 0x243246)
    static let coral = Color(light: 0xFF775E, dark: 0xFF9A85)
    static let lilac = Color(light: 0xA79AD1, dark: 0xC8BDF0)

    static func onButton(_ color: Color) -> Color {
        if color == ink { return paperCard }
        if color == yellow { return onYellow }
        return onPrimary
    }

    static let palette: [Color] = [blue, red, yellow, green, ink]

    // MARK: Stable semantic names used throughout feature code

    static let felt = blue
    static let feltDeep = blueDeep
    static let lacquer = red
    static let brass = Color(light: 0x704A00, dark: 0xFFD45D)
    static let onYellow = Color(light: 0x0B0B0B, dark: 0x0B0B0B)
    static let stampText = Color(light: 0xB81D15, dark: 0xFF6B60)
    static let blueText = Color(light: 0x1F44B5, dark: 0x7C9BFF)
    static let focusRing = Color(light: 0x1F44B5, dark: 0xF6F5F0)
    static let selected = ink
    static let bandMix = 0.35
    static var leaderWash: Color { brass.opacity(0.12) }
    static var seatEdge: Color { ink.opacity(0.25) }
    static let onFelt = Color(light: 0xFFFFFF, dark: 0xFFFFFF)
    static let primaryFill = blue
    static let onPrimary = Color(light: 0xFFFFFF, dark: 0xFFFFFF)
    static let panelBorder = Color(light: 0xCDCBC3, dark: 0x50504B)
    static let woodgrain = Color(light: 0xC9B99F, dark: 0x40372F)
    static let danger = red

    static var rule: Color {
        ink.opacity(0.115)
    }

    static var ruleStrong: Color {
        ink.opacity(0.40)
    }

    static var paperShadow: Color {
        Color(light: 0x41352A, dark: 0x000000).opacity(0.17)
    }

    static var artShadow: Color {
        Color(light: 0x2B241D, dark: 0x000000).opacity(0.20)
    }

    static var warmHighlight: Color {
        Color(light: 0xFFFFFF, dark: 0xFFFFFF).opacity(0.68)
    }
}

extension Color {
    init(light: UInt, dark: UInt) {
        self.init(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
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
