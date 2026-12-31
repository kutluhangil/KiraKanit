import KiraKanitCore
import SwiftUI

struct DamageAnnotationView: View {
    let store: KiraKanitStore
    let reportId: String
    let roomId: String
    let media: MediaRecord

    @Environment(\.dismiss) private var dismiss
    @State private var circle = NormalizedCircle(centerX: 0.5, centerY: 0.5, radius: 0.14)
    @State private var severity: DamageSeverity = .scratch
    @State private var note = ""
    @State private var existedAtMoveIn = false
    @State private var saved = false

    private var room: RoomRecord? {
        store.reports.first { $0.id == reportId }?.rooms.first { $0.id == roomId }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.md) {
                    Text(L.damageHint).font(KiraFont.body)
                    marker
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L.damageSize).font(KiraFont.headline)
                        Slider(value: Binding(get: { circle.radius }, set: { move(radius: $0) }), in: 0.05...0.35)
                            .tint(KK.action)
                            .accessibilityLabel(L.damageSize)
                    }
                    FlowLayout {
                        ForEach(DamageSeverity.allCases, id: \.self) { level in
                            ChoiceChip(title: level.label, isSelected: level == severity) { severity = level }
                        }
                    }
                    VStack(spacing: KiraKanitTokens.Spacing.sm) {
                        TextField(L.damageNotePlaceholder, text: $note, axis: .vertical).lineLimit(2...5)
                        Divider().overlay(KK.divider)
                        Toggle(L.damageKnown, isOn: $existedAtMoveIn).tint(KK.action)
                    }
                    .font(KiraFont.body)
                    .maketCard()
                    Button(L.actionSaveDamage, action: save).buttonStyle(.maket()).disabled(saved)
                }
                .padding(KiraKanitTokens.Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .maketScreen()
            .navigationTitle(L.damageTitle)
            .navigationBarTitleDisplayMode(.inline)
            .sensoryFeedback(.success, trigger: saved)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.actionCancel) { dismiss() } }
            }
        }
    }

    private var marker: some View {
        GeometryReader { geo in
            let p = circle.project(width: geo.size.width, height: geo.size.height)
            ZStack {
                MediaPicture(store: store, media: media, room: room, maxPixelSize: 1200)
                Circle()
                    .fill(KK.action.opacity(0.18))
                    .stroke(KK.action, lineWidth: 4)
                    .frame(width: p.r * 2, height: p.r * 2)
                    .position(x: p.x, y: p.y)
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                move(x: value.location.x / max(geo.size.width, 1), y: value.location.y / max(geo.size.height, 1))
            })
        }
        .aspectRatio(4 / 3, contentMode: .fit)
        .clipShape(.rect(cornerRadius: KiraKanitTokens.Radius.card))
        .accessibilityElement()
        .accessibilityLabel(L.damageArea)
        .accessibilityValue(L.damagePosition(Int(circle.centerX * 100), Int(circle.centerY * 100)))
        .accessibilityAction(named: L.damageMoveLeft) { move(x: circle.centerX - 0.08) }
        .accessibilityAction(named: L.damageMoveRight) { move(x: circle.centerX + 0.08) }
        .accessibilityAction(named: L.damageMoveUp) { move(y: circle.centerY - 0.08) }
        .accessibilityAction(named: L.damageMoveDown) { move(y: circle.centerY + 0.08) }
    }

    private func move(x: Double? = nil, y: Double? = nil, radius: Double? = nil) {
        circle = NormalizedCircle(
            centerX: x ?? circle.centerX,
            centerY: y ?? circle.centerY,
            radius: radius ?? circle.radius
        )
    }

    private func save() {
        guard !saved else { return }
        saved = true
        let text = note.trimmingCharacters(in: .whitespacesAndNewlines)
        store.addDamage(
            reportId: reportId,
            roomId: roomId,
            mediaId: media.id,
            circle: circle,
            note: text.isEmpty ? severity.labelTR : text,
            severity: severity,
            existedAtMoveIn: existedAtMoveIn
        )
        dismiss()
    }
}
