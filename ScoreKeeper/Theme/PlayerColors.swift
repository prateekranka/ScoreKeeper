import SwiftUI

struct PlayerColors {
    /// Seat colours 1–15, from the canvas --seat-1 to --pc-seat-15.
    static let palette: [Color] = [
        PipColor.seat1, PipColor.seat2, PipColor.seat3, PipColor.seat4, PipColor.seat5,
        PipColor.seat6, PipColor.seat7, PipColor.seat8, PipColor.seat9, PipColor.seat10,
        PipColor.seat11, PipColor.seat12, PipColor.seat13, PipColor.seat14, PipColor.seat15,
    ]

    static let edges: [Color] = [
        PipColor.seat1Edge, PipColor.seat2Edge, PipColor.seat3Edge, PipColor.seat4Edge, PipColor.seat5Edge,
        PipColor.seat6Edge, PipColor.seat7Edge, PipColor.seat8Edge, PipColor.seat9Edge, PipColor.seat10Edge,
        PipColor.seat11Edge, PipColor.seat12Edge, PipColor.seat13Edge, PipColor.seat14Edge, PipColor.seat15Edge,
    ]

    private static let glyphs = ["●", "■", "▲", "◆", "✚", "★", "⬢", "▼", "⏢", "▙", "∩", "⬟", "✕", "⊤", "➜"]

    static func color(for index: Int) -> Color {
        palette[max(0, min(index, palette.count - 1))]
    }

    static func edge(for index: Int) -> Color {
        edges[max(0, min(index, edges.count - 1))]
    }

    static func lightColor(for index: Int) -> Color {
        color(for: index).opacity(0.12)
    }

    static func glyph(for index: Int) -> String {
        glyphs[max(0, min(index, glyphs.count - 1))]
    }
}
