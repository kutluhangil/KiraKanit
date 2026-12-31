import SwiftUI

extension MaketGeometry.Material {
    var color: Color {
        typealias M = KiraKanitTokens.Model
        return switch self {
        case .blue: M.blue
        case .cream: M.cream
        case .wood: M.wood
        case .white: M.white
        case .terracotta: M.terracotta
        case .purple: M.purple
        case .purpleDark: M.purpleDark
        case .coral: M.coral
        case .coralDark: M.coralDark
        case .ink: M.ink
        }
    }
}

extension MaketGeometry.RoomKind {
    var floorColor: Color {
        typealias M = KiraKanitTokens.Model
        return switch self {
        case .salon: M.salon
        case .mutfak: M.mutfak
        case .banyo: M.banyo
        case .yatak: M.yatak
        case .yatak2: M.yatak2
        case .balkon: M.balkon
        case .antre: M.antre
        case .wc: M.wc
        case .sayac: M.sayac
        case .diger: M.diger
        }
    }
}

/// Draws the paper model with the painter's algorithm: every face is a filled quad, far to near.
struct MaketRenderer {
    let camera: MaketGeometry.Camera
    private static let shadeColor = KiraKanitTokens.Model.ink
    private static let sideShade = 0.16
    private static let deepShade = 0.30

    typealias Point3 = (Double, Double, Double)

    func path(_ points: [Point3]) -> Path {
        var path = Path()
        path.addLines(points.map { camera.project($0.0, $0.1, $0.2) })
        path.closeSubpath()
        return path
    }

    func face(_ context: GraphicsContext, _ points: [Point3], _ color: Color, shade: Double = 0, opacity: Double = 1) {
        let shape = path(points)
        var layer = context
        layer.opacity *= opacity
        layer.fill(shape, with: .color(color))
        if shade > 0 { layer.fill(shape, with: .color(Self.shadeColor.opacity(shade))) }
    }

    func floor(_ r: CGRect, _ z: Double) -> [Point3] {
        [(r.minX, r.minY, z), (r.maxX, r.minY, z), (r.maxX, r.maxY, z), (r.minX, r.maxY, z)]
    }

    private func wallX(_ x: Double, _ y0: Double, _ y1: Double, _ z0: Double, _ z1: Double) -> [Point3] {
        [(x, y0, z0), (x, y1, z0), (x, y1, z1), (x, y0, z1)]
    }

    private func wallY(_ y: Double, _ x0: Double, _ x1: Double, _ z0: Double, _ z1: Double) -> [Point3] {
        [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)]
    }

    private var isNearXMax: Bool { camera.nearX > 0 }
    private var isNearYMax: Bool { camera.nearY > 0 }

    func block(_ context: GraphicsContext, _ r: CGRect, z0: Double, z1: Double, color: Color, opacity: Double = 1) {
        face(context, wallX(isNearXMax ? r.maxX : r.minX, r.minY, r.maxY, z0, z1), color, shade: Self.deepShade, opacity: opacity)
        face(context, wallY(isNearYMax ? r.maxY : r.minY, r.minX, r.maxX, z0, z1), color, shade: Self.sideShade, opacity: opacity)
        face(context, floor(r, z1), color, opacity: opacity)
    }

    func base(_ context: GraphicsContext, size: CGSize, margin: Double = 14) {
        let plan = CGRect(origin: .zero, size: size)
        block(context, plan.insetBy(dx: -margin, dy: -margin), z0: -16, z1: -10, color: KK.modelBase)
        block(context, plan.insetBy(dx: -margin + 4, dy: -margin + 4), z0: -9, z1: -1, color: KK.modelSlab)
    }

    /// `rise` is 0 for an outline on the floor and 1 for a fully built room.
    func room(_ context: GraphicsContext, _ room: MaketGeometry.Room, rise: Double, lift: Double) {
        let r = room.rect
        if lift > 0.5 {
            face(context, floor(r, 0), Self.shadeColor, opacity: 0.22)
            let plate = rise > 0.02 ? room.kind.floorColor : KK.modelEmpty
            block(context, r, z0: lift - 4, z1: lift, color: plate)
        }
        guard rise > 0.02 else {
            emptyRoom(context, r, z: lift)
            return
        }
        let height = MaketGeometry.wallHeight * rise
        let top = lift + height
        face(context, floor(r, lift), room.kind.floorColor)
        face(context, wallY(isNearYMax ? r.minY : r.maxY, r.minX, r.maxX, lift, top), KK.modelWall)
        face(context, wallX(isNearXMax ? r.minX : r.maxX, r.minY, r.maxY, lift, top), KK.modelWallSide)
        furniture(context, room.boxes, z: lift, rise: rise)
        face(context, wallX(isNearXMax ? r.maxX : r.minX, r.minY, r.maxY, lift, top), KK.modelWallSide, opacity: 0.66)
        face(context, wallY(isNearYMax ? r.maxY : r.minY, r.minX, r.maxX, lift, top), KK.modelWall, opacity: 0.66)
    }

    func furniture(_ context: GraphicsContext, _ boxes: [MaketGeometry.Box], z: Double, rise: Double, opacity: Double = 1) {
        let rects = boxes.map { CGRect(x: $0.minX, y: $0.minY, width: $0.maxX - $0.minX, height: $0.maxY - $0.minY) }
        for index in MaketGeometry.paintOrder(rects, camera: camera) {
            block(context, rects[index], z0: z, z1: z + boxes[index].height * rise, color: boxes[index].material.color, opacity: opacity)
        }
    }

    private func emptyRoom(_ context: GraphicsContext, _ r: CGRect, z: Double) {
        let outline = path(floor(r.insetBy(dx: 1, dy: 1), z))
        context.fill(outline, with: .color(KK.modelEmpty))
        var clipped = context
        clipped.clip(to: outline)
        var stripes = Path()
        let step = 12.0
        for offset in stride(from: -r.height, through: r.width, by: step) {
            stripes.move(to: camera.project(r.minX + offset, r.maxY, z))
            stripes.addLine(to: camera.project(r.minX + offset + r.height, r.minY, z))
        }
        clipped.stroke(stripes, with: .color(KK.modelEmptyStripe), lineWidth: 4 * camera.scale)
        context.stroke(outline, with: .color(KK.action), style: StrokeStyle(lineWidth: 2, lineJoin: .round, dash: [6, 4]))
    }

    /// Names a missing room. Drawn after every room, so no wall can cover it.
    func label(_ context: GraphicsContext, _ text: String, for room: MaketGeometry.Room, lift: Double) {
        let resolved = context.resolve(Text(text).font(KiraFont.text(12, .heavy)).foregroundStyle(KK.pendingText))
        let size = resolved.measure(in: CGSize(width: 200, height: 40))
        let center = camera.project(room.rect.midX, room.rect.midY, lift)
        let tag = CGRect(x: center.x - size.width / 2 - 8, y: center.y - size.height / 2 - 4, width: size.width + 16, height: size.height + 8)
        context.fill(Path(roundedRect: tag, cornerRadius: tag.height / 2), with: .color(KK.surface))
        context.draw(resolved, at: center)
    }

    func roof(_ context: GraphicsContext, closed: Double, size: CGSize = MaketGeometry.planSize) {
        guard closed > 0.01 else { return }
        let z = 128 - 103 * closed
        let eave = 8.0
        let ridgeY = size.height / 2
        let slope = tan(27.8 * .pi / 180)
        let ridgeZ = z + (ridgeY + eave) * slope
        let x0 = -eave, x1 = size.width + eave
        var layer = context
        layer.opacity = min(1, closed * 1.8)

        let gableX = isNearXMax ? size.width : 0
        face(layer, [(gableX, 0, z), (gableX, size.height, z), (gableX, ridgeY, z + ridgeY * slope)], KK.modelWallSide)

        func side(edgeY: Double, shade: Double) {
            face(layer, [(x0, edgeY, z), (x1, edgeY, z), (x1, ridgeY, ridgeZ), (x0, ridgeY, ridgeZ)], KK.roof, shade: shade)
            var tiles = Path()
            let rows = 10
            for row in 1..<rows {
                let t = Double(row) / Double(rows)
                let y = edgeY + (ridgeY - edgeY) * t
                let height = z + (ridgeZ - z) * t
                tiles.move(to: camera.project(x0, y, height))
                tiles.addLine(to: camera.project(x1, y, height))
            }
            layer.stroke(tiles, with: .color(KK.roofShade), lineWidth: 1.6)
        }
        side(edgeY: isNearYMax ? -eave : size.height + eave, shade: 0.12)
        side(edgeY: isNearYMax ? size.height + eave : -eave, shade: 0)
        var ridge = Path()
        ridge.move(to: camera.project(x0, ridgeY, ridgeZ))
        ridge.addLine(to: camera.project(x1, ridgeY, ridgeZ))
        layer.stroke(ridge, with: .color(KK.roofShade), style: StrokeStyle(lineWidth: 4, lineCap: .round))
    }
}
