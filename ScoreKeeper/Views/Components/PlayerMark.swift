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
        silhouette
            .fill(mode == .mono ? ClubhouseTheme.ink : PlayerColors.color(for: max(1, min(seat, 15)) - 1))
            .overlay {
                silhouette.stroke(ClubhouseTheme.seatEdge, lineWidth: 1)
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
        case 9: return ellipse(8, 2, 32, 44)
        case 10: return ellipse(2, 8, 44, 32)
        case 11:
            var path = Path()
            path.move(to: point(3,24))
            path.addCurve(to: point(45,24), control1: point(3,-4), control2: point(45,-4))
            path.addLine(to: point(45,43))
            path.addLine(to: point(3,43))
            path.closeSubpath()
            return path
        case 12: return polygon([(24,3), (44,18), (37,43), (11,43), (4,18)])
        case 13: return polygon([(9,3), (24,17), (39,3), (45,9), (31,24), (45,39), (39,45), (24,31), (9,45), (3,39), (17,24), (3,9)])
        case 14: return polygon([(3,6), (24,18), (45,6), (45,22), (24,34), (3,22)])
        default:
            var path = Path()
            path.move(to: point(5,4))
            path.addLine(to: point(43,4))
            path.addLine(to: point(43,23))
            path.addCurve(to: point(24,46), control1: point(43,35), control2: point(34,42))
            path.addCurve(to: point(5,23), control1: point(14,42), control2: point(5,35))
            path.closeSubpath()
            return path
        }
    }
}
