import CoreGraphics
import Foundation

/// Geometry of the 3D model home. Pure math, shared by every model view.
/// Android (`MaketGeometry.kt`) and the web landing page (`maket.ts`) use the same numbers.
public enum MaketGeometry {
    public static let planSize = CGSize(width: 264, height: 228)
    public static let wallHeight: Double = 24

    public enum Material: Sendable {
        case blue, cream, wood, white, terracotta, purple, purpleDark, coral, coralDark, ink
    }

    public enum RoomKind: Sendable {
        case salon, mutfak, banyo, yatak, yatak2, balkon, antre, wc, sayac, diger

        /// Share of the floor plan the room takes when no hand-drawn plan matches.
        var weight: Double {
            switch self {
            case .salon: 5
            case .yatak, .yatak2: 4
            case .mutfak: 3
            case .banyo: 2.2
            case .antre, .balkon, .diger: 1.8
            case .wc: 1.2
            case .sayac: 1
            }
        }

        /// Furniture as fractions of the room: x, y, width, depth, then height in plan units.
        var furniture: [(x: Double, y: Double, w: Double, d: Double, h: Double, material: Material)] {
            switch self {
            case .salon:
                [(0.083, 0.164, 0.217, 0.636, 16, .blue), (0.5, 0.327, 0.283, 0.309, 9, .cream), (0.83, 0.109, 0.117, 0.545, 20, .wood)]
            case .mutfak:
                [(0.071, 0.079, 0.857, 0.237, 18, .white), (0.357, 0.526, 0.357, 0.316, 13, .terracotta)]
            case .banyo:
                [(0.1, 0.079, 0.4, 0.763, 12, .white), (0.633, 0.605, 0.267, 0.263, 14, .white)]
            case .yatak:
                [(0.106, 0.095, 0.424, 0.155, 18, .purpleDark), (0.106, 0.262, 0.424, 0.619, 12, .white), (0.788, 0.119, 0.152, 0.738, 28, .purple)]
            case .yatak2:
                [(0.077, 0.066, 0.558, 0.131, 28, .coral), (0.385, 0.361, 0.519, 0.42, 12, .white), (0.385, 0.795, 0.519, 0.115, 18, .coralDark)]
            case .balkon:
                [(0.067, 0.235, 0.133, 0.47, 16, .terracotta), (0.767, 0.235, 0.15, 0.47, 12, .terracotta)]
            case .antre:
                [(0.75, 0.2, 0.208, 0.4, 20, .wood)]
            case .wc:
                [(0.25, 0.158, 0.45, 0.474, 12, .white)]
            case .sayac:
                [(0.214, 0.095, 0.5, 0.238, 24, .ink), (0.214, 0.405, 0.5, 0.238, 24, .blue), (0.214, 0.714, 0.5, 0.19, 24, .terracotta)]
            case .diger:
                [(0.3, 0.3, 0.4, 0.4, 12, .wood)]
            }
        }
    }

    public struct Box: Sendable {
        public var minX, minY, maxX, maxY, height: Double
        public var material: Material
    }

    public struct Room: Identifiable, Sendable {
        public let id: String
        public let name: String
        public let kind: RoomKind
        public let rect: CGRect

        public var boxes: [Box] {
            kind.furniture.map { item in
                let x = rect.minX + item.x * rect.width
                let y = rect.minY + item.y * rect.height
                return Box(minX: x, minY: y, maxX: x + item.w * rect.width, maxY: y + item.d * rect.height, height: item.h, material: item.material)
            }
        }
    }

    // MARK: Room kinds and plan layout

    public static func kind(forRoomNamed name: String, bedroomIndex: Int = 0) -> RoomKind {
        let n = name.lowercased(with: Locale(identifier: "tr_TR"))
        func has(_ words: String...) -> Bool { words.contains { n.contains($0) } }
        if has("wc", "tuvalet") { return .wc }
        if has("banyo", "duş") { return .banyo }
        if has("mutfak") { return .mutfak }
        if has("yatak", "çocuk", "misafir") { return bedroomIndex.isMultiple(of: 2) ? .yatak : .yatak2 }
        if has("salon", "yaşam", "oturma") { return .salon }
        if has("balkon", "teras", "bahçe") { return .balkon }
        if has("antre", "hol", "koridor", "giriş") { return .antre }
        if has("sayaç") { return .sayac }
        return .diger
    }

    /// The 2+1 plan drawn by hand for the design; other homes are packed with `squarify`.
    private static let twoPlusOne: [String: CGRect] = [
        "Salon": CGRect(x: 0, y: 34, width: 120, height: 110),
        "Mutfak": CGRect(x: 120, y: 0, width: 84, height: 76),
        "Banyo": CGRect(x: 204, y: 0, width: 60, height: 76),
        "Yatak 1": CGRect(x: 0, y: 144, width: 132, height: 84),
        "Yatak 2": CGRect(x: 160, y: 106, width: 104, height: 122),
        "Balkon": CGRect(x: 0, y: 0, width: 120, height: 34),
        "Antre": CGRect(x: 120, y: 76, width: 144, height: 30),
        "WC": CGRect(x: 120, y: 106, width: 40, height: 38),
        "Sayaçlar": CGRect(x: 132, y: 144, width: 28, height: 84)
    ]

    public static func layout(_ rooms: [(id: String, name: String)]) -> [Room] {
        var bedrooms = 0
        let kinds = rooms.map { room -> RoomKind in
            let kind = kind(forRoomNamed: room.name, bedroomIndex: bedrooms)
            if kind == .yatak || kind == .yatak2 { bedrooms += 1 }
            return kind
        }
        let rects: [CGRect]
        if rooms.count == twoPlusOne.count, Set(rooms.map(\.name)) == Set(twoPlusOne.keys) {
            rects = rooms.map { twoPlusOne[$0.name] ?? .zero }
        } else {
            rects = squarify(weights: kinds.map(\.weight), in: CGRect(origin: .zero, size: planSize))
        }
        return rooms.indices.map { Room(id: rooms[$0].id, name: rooms[$0].name, kind: kinds[$0], rect: rects[$0]) }
    }

    /// Squarified treemap: fills `bounds` completely and keeps every room close to a square.
    static func squarify(weights: [Double], in bounds: CGRect) -> [CGRect] {
        guard !weights.isEmpty else { return [] }
        let unit = bounds.width * bounds.height / weights.reduce(0, +)
        var queue = weights.indices.sorted { weights[$0] == weights[$1] ? $0 < $1 : weights[$0] > weights[$1] }
        var result = [CGRect](repeating: .zero, count: weights.count)
        var free = bounds
        func worst(_ row: [Int], side: Double) -> Double {
            let areas = row.map { weights[$0] * unit }
            let sum = areas.reduce(0, +)
            guard let low = areas.min(), let high = areas.max(), sum > 0 else { return .infinity }
            return max(side * side * high / (sum * sum), sum * sum / (side * side * low))
        }
        while !queue.isEmpty {
            let side = min(free.width, free.height)
            var row = [queue.removeFirst()]
            while let next = queue.first, worst(row + [next], side: side) <= worst(row, side: side) {
                row.append(queue.removeFirst())
            }
            let thickness = row.reduce(0) { $0 + weights[$1] * unit } / side
            var offset = 0.0
            for index in row {
                let length = weights[index] * unit / thickness
                result[index] = free.width >= free.height
                    ? CGRect(x: free.minX, y: free.minY + offset, width: thickness, height: length)
                    : CGRect(x: free.minX + offset, y: free.minY, width: length, height: thickness)
                offset += length
            }
            free = free.width >= free.height
                ? CGRect(x: free.minX + thickness, y: free.minY, width: free.width - thickness, height: free.height)
                : CGRect(x: free.minX, y: free.minY + thickness, width: free.width, height: free.height - thickness)
        }
        return result
    }

    // MARK: Camera

    public struct Camera: Sendable {
        public var tilt: Double
        public var turn: Double
        public var scale: Double
        public var pivot: CGPoint
        public var screen: CGPoint
        private static let focal = 1500.0

        public init(tilt: Double, turn: Double, scale: Double, pivot: CGPoint, screen: CGPoint) {
            self.tilt = tilt
            self.turn = turn
            self.scale = scale
            self.pivot = pivot
            self.screen = screen
        }

        public func project(_ x: Double, _ y: Double, _ z: Double) -> CGPoint {
            let a = turn * .pi / 180
            let t = tilt * .pi / 180
            let px = (x - pivot.x) * scale
            let py = (y - pivot.y) * scale
            let pz = z * scale
            let rx = px * cos(a) - py * sin(a)
            let ry = px * sin(a) + py * cos(a)
            let k = Self.focal / (Self.focal - (ry * sin(t) + pz * cos(t)))
            return CGPoint(x: screen.x + rx * k, y: screen.y + (ry * cos(t) - pz * sin(t)) * k)
        }

        /// +1 when a larger x is closer to the viewer, otherwise -1.
        public var nearX: Double { sin(turn * .pi / 180) >= 0 ? 1 : -1 }
        /// +1 when a larger y is closer to the viewer, otherwise -1.
        public var nearY: Double { cos(turn * .pi / 180) >= 0 ? 1 : -1 }
    }

    /// Back-to-front order for rectangles that do not overlap on the plan.
    public static func paintOrder(_ rects: [CGRect], camera: Camera) -> [Int] {
        func side(_ aMin: Double, _ aMax: Double, _ bMin: Double, _ bMax: Double, near: Double) -> Int {
            if aMax <= bMin + 0.01 { return near > 0 ? -1 : 1 }
            if aMin >= bMax - 0.01 { return near > 0 ? 1 : -1 }
            return 0
        }
        func isBehind(_ a: CGRect, _ b: CGRect) -> Bool {
            let x = side(a.minX, a.maxX, b.minX, b.maxX, near: camera.nearX)
            let y = side(a.minY, a.maxY, b.minY, b.maxY, near: camera.nearY)
            return (x < 0 && y <= 0) || (y < 0 && x <= 0)
        }
        func depth(_ r: CGRect) -> Double { r.midX * camera.nearX + r.midY * camera.nearY }
        var rest = Array(rects.indices)
        var order: [Int] = []
        while !rest.isEmpty {
            let free = rest.filter { i in !rest.contains { $0 != i && isBehind(rects[$0], rects[i]) } }
            let next = (free.isEmpty ? rest : free).min { depth(rects[$0]) < depth(rects[$1]) } ?? rest[0]
            order.append(next)
            rest.removeAll { $0 == next }
        }
        return order
    }

    /// Ease-out with a small overshoot, the "settling block" feel of the model.
    public static func settle(_ t: Double, overshoot: Double = 1.1) -> Double {
        let p = min(max(t, 0), 1) - 1
        return 1 + (overshoot + 1) * p * p * p + overshoot * p * p
    }
}
