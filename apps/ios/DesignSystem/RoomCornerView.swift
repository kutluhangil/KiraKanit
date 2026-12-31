import SwiftUI

/// A corner of one room that travels from move-in (0) to move-out (1).
/// Known damage is always visible; new damage draws itself on the wall near the end.
struct RoomCornerView: View, @MainActor Animatable {
    let roomName: String
    var time: Double
    var newDamageCount: Int
    var knownDamageCount: Int
    var keepsFurniture: Bool
    var turn: Double = 42

    var animatableData: Double {
        get { time }
        set { time = newValue }
    }

    private static let size = CGSize(width: 220, height: 190)
    private static let wall = 150.0

    private static let cracks: [[(Double, Double)]] = [
        [(142, 0), (150, 20), (138, 36), (152, 56), (145, 74), (158, 92), (149, 108)],
        [(196, 150), (188, 128), (199, 112), (190, 92), (201, 76)],
        [(24, 0), (32, 16), (22, 30), (33, 44)]
    ]
    private static let scratches: [[(Double, Double)]] = [
        [(120, 150), (154, 160), (178, 154)],
        [(170, 100), (190, 122), (196, 142)],
        [(52, 160), (76, 172), (98, 168)]
    ]

    var body: some View {
        let kind = MaketGeometry.kind(forRoomNamed: roomName)
        Canvas { context, size in
            let camera = MaketGeometry.Camera(
                tilt: 58,
                turn: turn,
                scale: min(size.width / 380, size.height / 352),
                pivot: CGPoint(x: Self.size.width / 2, y: Self.size.height / 2),
                screen: CGPoint(x: size.width / 2, y: size.height * 0.68)
            )
            let r = MaketRenderer(camera: camera)
            let floor = CGRect(origin: .zero, size: Self.size)
            r.block(context, floor.insetBy(dx: -12, dy: -12), z0: -18, z1: -10, color: KK.modelBase)
            r.block(context, floor, z0: -9, z1: 0, color: kind.floorColor)
            drawFloor(context, camera)
            drawWalls(context, r, camera)

            for path in Self.scratches.prefix(knownDamageCount) {
                stroke(context, path.map { camera.project($0.0, $0.1, 0.2) }, KiraKanitTokens.Model.scratch, 4, 1)
            }
            let drawn = min(max((time - 0.35) / 0.65, 0), 1)
            for path in Self.cracks.prefix(newDamageCount) where drawn > 0 {
                stroke(context, path.map { camera.project($0.0, 0, Self.wall - $0.1) }, KiraKanitTokens.Model.crack, 5, drawn)
            }

            let presence = keepsFurniture ? 1 : max(0, 1 - time / 0.6)
            if presence > 0.02 {
                let room = MaketGeometry.Room(id: roomName, name: roomName, kind: kind, rect: floor)
                let boxes = room.boxes.map { box in
                    var tall = box
                    tall.height *= 1.9
                    return tall
                }
                r.furniture(context, boxes, z: 0, rise: presence)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawFloor(_ context: GraphicsContext, _ camera: MaketGeometry.Camera) {
        var lines = Path()
        for x in stride(from: 22.0, to: Self.size.width, by: 22) {
            lines.move(to: camera.project(x, 0, 0))
            lines.addLine(to: camera.project(x, Self.size.height, 0))
        }
        context.stroke(lines, with: .color(KiraKanitTokens.Model.ink.opacity(0.12)), lineWidth: 1)
    }

    private func drawWalls(_ context: GraphicsContext, _ r: MaketRenderer, _ camera: MaketGeometry.Camera) {
        func back(_ x: Double, _ v: Double, _ w: Double, _ h: Double) -> [MaketRenderer.Point3] {
            [(x, 0, Self.wall - v), (x + w, 0, Self.wall - v), (x + w, 0, Self.wall - v - h), (x, 0, Self.wall - v - h)]
        }
        func left(_ u: Double, _ v: Double, _ w: Double, _ h: Double) -> [MaketRenderer.Point3] {
            let y = Self.size.height - u
            return [(0, y, Self.wall - v), (0, y - w, Self.wall - v), (0, y - w, Self.wall - v - h), (0, y, Self.wall - v - h)]
        }
        typealias M = KiraKanitTokens.Model
        r.face(context, back(0, 0, Self.size.width, Self.wall), KK.modelWall)
        r.face(context, back(0, 143, Self.size.width, 7), KK.modelWallSide)
        r.face(context, left(0, 0, Self.size.height, Self.wall), KK.modelWallSide)
        r.face(context, left(0, 143, Self.size.height, 7), KK.modelWallSide, shade: 0.16)
        r.face(context, left(52, 24, 88, 74), M.white)
        r.face(context, left(58, 30, 35, 62), M.banyo)
        r.face(context, left(99, 30, 35, 62), M.banyo)

        let picture = keepsFurniture ? 1 : max(0, 1 - time / 0.45)
        guard picture > 0 else { return }
        r.face(context, back(40, 34, 62, 46), M.wood, opacity: picture)
        r.face(context, back(46, 40, 50, 34), M.mutfak, opacity: picture)
    }

    private func stroke(_ context: GraphicsContext, _ points: [CGPoint], _ color: Color, _ width: Double, _ amount: Double) {
        var path = Path()
        path.addLines(points)
        context.stroke(
            path.trimmedPath(from: 0, to: amount),
            with: .color(color),
            style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
        )
    }
}
