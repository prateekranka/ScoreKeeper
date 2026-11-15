import SwiftUI

struct PlayerColors {
    static let palette: [Color] = [
        ClubhouseTheme.blue,
        ClubhouseTheme.red,
        ClubhouseTheme.yellow,
        ClubhouseTheme.green,
        Color(light: 0xE75C16, dark: 0xFF8B4A),
        Color(light: 0x8A4B24, dark: 0xD99762),
        Color(light: 0x00838F, dark: 0x56C8D2),
        Color(light: 0xD43A73, dark: 0xF27AA4),
        Color(light: 0x2192EA, dark: 0x2192EA),
        Color(light: 0x6A2042, dark: 0xC94B84),
        Color(light: 0x0B6EAF, dark: 0x68BEF6),
        Color(light: 0x240395, dark: 0x3704E6),
        Color(light: 0x862EFB, dark: 0x9140FB),
        Color(light: 0xCA9D50, dark: 0xAD8135),
        Color(light: 0x9E197F, dark: 0xE55AC4),
    ]

    private static let glyphs = ["●", "■", "▲", "◆", "✦", "✚", "◗", "⬢", "⬟", "⬡", "⬣", "▼", "◀", "▶", "✕"]

    static func color(for index: Int) -> Color {
        palette[max(0, min(index, palette.count - 1))]
    }

    static func lightColor(for index: Int) -> Color {
        color(for: index).opacity(0.12)
    }

    static func glyph(for index: Int) -> String {
        glyphs[max(0, min(index, glyphs.count - 1))]
    }
}
