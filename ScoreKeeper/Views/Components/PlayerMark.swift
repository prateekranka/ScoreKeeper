import SwiftUI

struct PlayerMark: View {
    enum Mode {
        case color, mono
    }

    let seat: Int
    var shape: Int?
    var mode: Mode = .color
    var size: CGFloat = 44

    private var shapeIndex: Int {
        max(1, min(shape ?? seat, 15))
    }

    var body: some View {
        let silhouette = PlayerMarkSilhouette(index: shapeIndex)
        let seatIndex = max(1, min(seat, 15)) - 1
        silhouette
            .fill(mode == .mono ? PipColor.textPrimary : PipColor.seat(seatIndex))
            .overlay {
                silhouette.stroke(PipColor.seatEdge(seatIndex), lineWidth: AppTheme.stroke1_5)
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

private struct PlayerMarkSilhouette: Shape {
    let index: Int

    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x / 48, y: rect.minY + rect.height * y / 48)
        }
        func polygon(_ values: [(CGFloat, CGFloat)]) -> Path {
            var path = Path()
            guard let first = values.first else { return path }
            path.move(to: point(first.0, first.1))
            for value in values.dropFirst() {
                path.addLine(to: point(value.0, value.1))
            }
            path.closeSubpath()
            return path
        }
        func ellipse(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: rect.minX + rect.width * x / 48, y: rect.minY + rect.height * y / 48, width: rect.width * width / 48, height: rect.height * height / 48))
        }

        switch index {
        case 1: return ellipse(3, 3, 42, 42)
        case 2: return polygon([(5,5), (43,5), (43,43), (5,43)])
        case 3: return polygon([(24,3), (45,43), (3,43)])
        case 4: return polygon([(24,2), (46,24), (24,46), (2,24)])
        case 5: return polygon([(18,3), (30,3), (30,18), (45,18), (45,30), (30,30), (30,45), (18,45), (18,30), (3,30), (3,18), (18,18)])
        case 6: return polygon([(24,2), (29,17), (45,17), (32,27), (37,43), (24,34), (11,43), (16,27), (3,17), (19,17)])
        case 7: return polygon([(13,5), (35,5), (46,24), (35,43), (13,43), (2,24)])
        case 8: return polygon([(3,5), (45,5), (24,45)])
        case 9: return polygon([(8,5), (40,5), (46,43), (2,43)])
        case 10: return polygon([(4,4), (20,4), (20,28), (44,28), (44,44), (4,44)])
        case 11:
            var path = Path()
            path.move(to: point(3,24))
            path.addCurve(to: point(45,24), control1: point(3,-4), control2: point(45,-4))
            path.addLine(to: point(45,43))
            path.addLine(to: point(3,43))
            path.closeSubpath()
            return path
        case 12: return polygon([(24,3), (44,18), (37,43), (11,43), (4,18)])
        case 13: return polygon([(10,3), (24,14), (38,3), (45,10), (34,24), (45,38), (38,45), (24,34), (10,45), (3,38), (14,24), (3,10)])
        case 14: return polygon([(3,4), (45,4), (45,18), (31,18), (31,44), (17,44), (17,18), (3,18)])
        default: return polygon([(3,12), (26,12), (26,3), (46,24), (26,45), (26,36), (3,36)])
        }
    }
}

#if DEBUG
#Preview("Player mark") {
    PlayerMark(seat: 14, size: AppTheme.touchMinimum)
}
#endif
