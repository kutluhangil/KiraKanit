import SwiftUI
import UIKit

/// Time-based values for the model. The view only redraws while something is moving.
@MainActor
final class ModelMotion {
    private struct Track {
        var from: Double
        var to: Double
        var start: Date
        var duration: Double
        var overshoot: Double
    }

    private var tracks: [String: Track] = [:]
    private(set) var endsAt = Date.distantPast

    func value(_ key: String, at now: Date) -> Double {
        guard let track = tracks[key] else { return 0 }
        guard now < track.start.addingTimeInterval(track.duration) else { return track.to }
        guard now > track.start else { return track.from }
        let t = now.timeIntervalSince(track.start) / track.duration
        return track.from + (track.to - track.from) * MaketGeometry.settle(t, overshoot: track.overshoot)
    }

    func target(_ key: String) -> Double { tracks[key]?.to ?? 0 }

    func set(_ key: String, to target: Double, duration: Double, delay: Double = 0, overshoot: Double = 1.1, animated: Bool) {
        let now = Date()
        let start = now.addingTimeInterval(delay)
        tracks[key] = Track(
            from: animated ? value(key, at: now) : target,
            to: target,
            start: start,
            duration: animated ? duration : 0.001,
            overshoot: overshoot
        )
        endsAt = max(endsAt, start.addingTimeInterval(animated ? duration : 0))
    }
}

/// The interactive 3D model of the home. Captured rooms stand up; missing rooms stay a dashed outline.
struct HomeModelView: View {
    let rooms: [RoomRecord]
    var selectedId: String?
    @Binding var turn: Double
    var showsRoof = false
    var roofClosed = false
    var onSelect: ((String) -> Void)?

    static let turnRange = -80.0...10.0
    static let defaultTurn = -34.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var motion = ModelMotion()
    @State private var isMoving = false
    @State private var pass = 0
    @State private var dragStart: Double?

    private var layout: [MaketGeometry.Room] {
        MaketGeometry.layout(rooms.map { ($0.id, $0.name) })
    }

    private var completed: Set<String> { Set(rooms.filter(\.isCompleted).map(\.id)) }

    var body: some View {
        let plan = layout
        GeometryReader { geo in
            TimelineView(.animation(paused: !isMoving)) { timeline in
                let now = isMoving ? timeline.date : .distantFuture
                let roof = showsRoof ? motion.value("roof", at: now) : 0
                let camera = camera(in: geo.size, roof: roof)
                Canvas { context, _ in
                    draw(context, plan: plan, camera: camera, now: now, roof: roof)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { point in
                guard let onSelect, let hit = room(at: point, plan: plan, size: geo.size) else { return }
                onSelect(hit)
            }
            .gesture(HorizontalPan { phase, distance in
                switch phase {
                case .began: dragStart = turn
                case .changed:
                    let start = dragStart ?? turn
                    turn = min(max(start - distance * 0.4, Self.turnRange.lowerBound), Self.turnRange.upperBound)
                default: dragStart = nil
                }
            })
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L.modelLabel)
        .accessibilityChildren {
            ForEach(rooms) { room in
                Button(RoomLabel.text(room.name)) { onSelect?(room.id) }
                    .accessibilityValue(room.isCompleted ? L.badgeDone : L.badgeMissing)
                    .accessibilityAddTraits(room.id == selectedId ? .isSelected : [])
            }
        }
        .onAppear { build(animated: !reduceMotion) }
        .onChange(of: rooms.map(\.id)) { build(animated: !reduceMotion) }
        .onChange(of: completed) { update() }
        .onChange(of: selectedId) { update() }
        .onChange(of: roofClosed) { update() }
        .task(id: pass) {
            guard isMoving else { return }
            let wait = motion.endsAt.timeIntervalSinceNow + 0.05
            if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
            if !Task.isCancelled { isMoving = false }
        }
    }

    private func build(animated: Bool) {
        typealias Motion = KiraKanitTokens.Motion
        for (index, room) in layout.enumerated() {
            motion.set("rise-\(room.id)", to: 0, duration: 0, animated: false)
            motion.set(
                "rise-\(room.id)",
                to: completed.contains(room.id) ? 1 : 0,
                duration: Motion.modelRiseSeconds,
                delay: 0.15 + Double(index) * Motion.modelStaggerSeconds,
                animated: animated
            )
        }
        apply(animated: animated)
    }

    private func update() {
        for room in rooms {
            let target: Double = completed.contains(room.id) ? 1 : 0
            guard motion.target("rise-\(room.id)") != target else { continue }
            motion.set("rise-\(room.id)", to: target, duration: KiraKanitTokens.Motion.modelRiseSeconds, animated: !reduceMotion)
        }
        apply(animated: !reduceMotion)
    }

    private func apply(animated: Bool) {
        typealias Motion = KiraKanitTokens.Motion
        for room in rooms {
            let target: Double = room.id == selectedId ? 20 : 0
            guard motion.target("lift-\(room.id)") != target else { continue }
            motion.set("lift-\(room.id)", to: target, duration: Motion.modelLiftSeconds, animated: animated)
        }
        let roof: Double = roofClosed ? 1 : 0
        if motion.target("roof") != roof {
            motion.set("roof", to: roof, duration: Motion.roofSeconds, overshoot: 0.7, animated: animated)
        }
        isMoving = animated
        pass += 1
    }

    private func camera(in size: CGSize, roof: Double) -> MaketGeometry.Camera {
        let fit = min(size.width / 372, size.height / (showsRoof ? 350 : 318))
        return MaketGeometry.Camera(
            tilt: 54 + 8 * roof,
            turn: turn + (showsRoof ? 6 * roof : 0),
            scale: fit,
            pivot: CGPoint(x: MaketGeometry.planSize.width / 2, y: MaketGeometry.planSize.height / 2),
            screen: CGPoint(x: size.width / 2, y: size.height * (showsRoof ? 0.58 : 0.5))
        )
    }

    private func draw(_ context: GraphicsContext, plan: [MaketGeometry.Room], camera: MaketGeometry.Camera, now: Date, roof: Double) {
        let renderer = MaketRenderer(camera: camera)
        renderer.base(context, size: MaketGeometry.planSize)
        for index in MaketGeometry.paintOrder(plan.map(\.rect), camera: camera) {
            let room = plan[index]
            renderer.room(
                context,
                room,
                rise: max(0, motion.value("rise-\(room.id)", at: now)),
                lift: max(0, motion.value("lift-\(room.id)", at: now))
            )
        }
        for room in plan where motion.value("rise-\(room.id)", at: now) <= 0.02 {
            renderer.label(context, RoomLabel.text(room.name), for: room, lift: max(0, motion.value("lift-\(room.id)", at: now)))
        }
        renderer.roof(context, closed: roof)
    }

    private func room(at point: CGPoint, plan: [MaketGeometry.Room], size: CGSize) -> String? {
        let camera = camera(in: size, roof: 0)
        let renderer = MaketRenderer(camera: camera)
        for index in MaketGeometry.paintOrder(plan.map(\.rect), camera: camera).reversed() {
            let lift: Double = plan[index].id == selectedId ? 20 : 0
            if renderer.path(renderer.floor(plan[index].rect, lift)).contains(point) { return plan[index].id }
        }
        return nil
    }
}

/// One room of the model, used on room cards and headers.
struct RoomModelView: View {
    let name: String
    let isCompleted: Bool
    var bedroomIndex = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rise = 0.0

    var body: some View {
        RoomCanvas(name: name, bedroomIndex: bedroomIndex, rise: rise)
            .accessibilityHidden(true)
            .onAppear { rise = isCompleted ? 1 : 0 }
            .onChange(of: isCompleted) { _, done in
                withAnimation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.62)) { rise = done ? 1 : 0 }
            }
    }
}

private struct RoomCanvas: View, @MainActor Animatable {
    let name: String
    let bedroomIndex: Int
    var rise: Double

    var animatableData: Double {
        get { rise }
        set { rise = newValue }
    }

    var body: some View {
        let kind = MaketGeometry.kind(forRoomNamed: name, bedroomIndex: bedroomIndex)
        let room = MaketGeometry.Room(id: name, name: name, kind: kind, rect: CGRect(x: 0, y: 0, width: 104, height: 84))
        Canvas { context, size in
            let camera = MaketGeometry.Camera(
                tilt: 54,
                turn: HomeModelView.defaultTurn,
                scale: min(size.width / 158, size.height / 128),
                pivot: CGPoint(x: 52, y: 42),
                screen: CGPoint(x: size.width / 2, y: size.height * 0.55)
            )
            let renderer = MaketRenderer(camera: camera)
            renderer.base(context, size: room.rect.size, margin: 8)
            renderer.room(context, room, rise: max(0, rise), lift: 0)
        }
    }
}

/// Pans only when the finger moves sideways, so the page around the model can still scroll.
private struct HorizontalPan: UIGestureRecognizerRepresentable {
    let onPan: (UIGestureRecognizer.State, Double) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        onPan(recognizer.state, recognizer.translation(in: recognizer.view).x)
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }
}
