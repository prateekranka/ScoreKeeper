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
        Color(light: 0x7145B8, dark: 0xB89AEE),
        Color(light: 0x8CB51D, dark: 0x81A800),
        Color(light: 0x14234E, dark: 0x355487),
        Color(light: 0x722239, dark: 0xC45B68),
        Color(light: 0x63717B, dark: 0xA7B5C2),
        Color(light: 0xBD9A61, dark: 0xBB9B6C),
        Color(light: 0xA10093, dark: 0xE35FCF),
    ]

    private static let glyphs = ["●", "■", "▲", "◆", "✚", "★", "⬢", "▼", "⏢", "▙", "∩", "⬟", "✕", "⊤", "➜"]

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
