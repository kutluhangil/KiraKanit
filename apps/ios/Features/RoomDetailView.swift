import KiraKanitCore
import SwiftUI

struct RoomDetailView: View {
    let services: AppServices
    let flow: RoomFlow
    let reportId: String
    let roomId: String

    @Environment(\.dismiss) private var dismiss
    @State private var editedDamage: DamageRecord?
    @State private var mediaToDelete: MediaRecord?

    private var store: KiraKanitStore { services.store }
    private var report: InspectionReport? { store.reports.first { $0.id == reportId } }
    private var room: RoomRecord? { report?.rooms.first { $0.id == roomId } }
    private var isLocked: Bool { report?.status == .locked }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let room {
                    VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.lg) {
                        HStack(spacing: KiraKanitTokens.Spacing.md) {
                            RoomModelView(name: room.name, isCompleted: room.isCompleted).frame(width: 128, height: 100)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(room.summary).font(KiraFont.headline)
                                Text(isLocked ? L.lockedNotice((report?.version ?? 1) + 1) : L.roomDetailHint)
                                    .font(KiraFont.caption)
                                    .foregroundStyle(KK.muted)
                            }
                        }
                        .maketCard(padding: 16)
                        if !isLocked {
                            Button {
                                flow.next = .capture(room)
                                dismiss()
                            } label: {
                                Label(room.isCompleted ? L.actionAddPhoto : L.actionCaptureRoom, systemImage: "camera.fill")
                            }
                            .buttonStyle(.maket())
                        }
                        photos(room)
                        damages(room)
                    }
                    .padding(KiraKanitTokens.Spacing.lg)
                }
            }
            .maketScreen()
            .navigationTitle(room.map { RoomLabel.text($0.name) } ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.actionClose) { dismiss() } }
            }
            .sheet(item: $editedDamage) { damage in
                DamageEditor(store: store, reportId: reportId, roomId: roomId, damage: damage)
            }
            .alert(L.deletePhotoTitle, isPresented: Binding(
                get: { mediaToDelete != nil },
                set: { if !$0 { mediaToDelete = nil } }
            ), presenting: mediaToDelete) { media in
                Button(L.actionCancel, role: .cancel) {}
                Button(L.actionDelete, role: .destructive) {
                    services.uploads.removeJobs(forMediaId: media.id)
                    store.deleteMedia(reportId: reportId, roomId: roomId, mediaId: media.id)
                }
            } message: { _ in
                Text(L.deletePhotoMessage)
            }
        }
    }

    private func photos(_ room: RoomRecord) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 14) {
            ForEach(room.media) { media in
                let title = CaptureStep.title(for: media.stepKey)
                VStack(alignment: .leading, spacing: 6) {
                    Button {
                        flow.next = .sheet(.annotate(roomId: room.id, media))
                        dismiss()
                    } label: {
                        MediaPicture(store: store, media: media, room: room)
                            .aspectRatio(4 / 3, contentMode: .fit)
                            .clipShape(.rect(cornerRadius: KiraKanitTokens.Radius.control))
                    }
                    .buttonStyle(PressableStyle())
                    .disabled(isLocked || media.kind == "video")
                    .accessibilityLabel(L.photoOf(title))
                    .accessibilityHint(L.photoMarkHint)
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(title).font(KiraFont.caption)
                            Text(String(media.sha256.prefix(10))).font(KiraFont.hash).foregroundStyle(KK.muted)
                        }
                        Spacer(minLength: 0)
                        if !isLocked {
                            Button { mediaToDelete = media } label: {
                                Image(systemName: "trash").frame(width: 44, height: 44).contentShape(.rect)
                            }
                            .foregroundStyle(KK.pendingText)
                            .accessibilityLabel(L.photoDelete(title))
                        }
                    }
                    .padding(.leading, 4)
                }
                .padding(8)
                .background(KK.surface, in: .rect(cornerRadius: KiraKanitTokens.Radius.bar))
            }
        }
    }

    @ViewBuilder
    private func damages(_ room: RoomRecord) -> some View {
        Text(L.damagesTitle).font(KiraFont.section)
        if room.damages.isEmpty {
            Text(L.damagesEmpty).font(KiraFont.callout).foregroundStyle(KK.onBgMuted)
        }
        ForEach(room.damages) { damage in
            Button { editedDamage = damage } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(damage.note).font(KiraFont.headline)
                        Text(damage.severity.label).font(KiraFont.caption).foregroundStyle(KK.muted)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    if damage.existedAtMoveIn { Badge(text: L.compareKnown, tone: .done) }
                }
                .foregroundStyle(KK.ink)
                .maketCard(padding: 16)
            }
            .buttonStyle(PressableStyle())
            .disabled(isLocked)
        }
    }
}

private struct DamageEditor: View {
    let store: KiraKanitStore
    let reportId: String
    let roomId: String

    @Environment(\.dismiss) private var dismiss
    @State private var damage: DamageRecord

    init(store: KiraKanitStore, reportId: String, roomId: String, damage: DamageRecord) {
        self.store = store
        self.reportId = reportId
        self.roomId = roomId
        _damage = State(initialValue: damage)
    }

    var body: some View {
        NavigationStack {
            Form {
                MaketSection(title: L.damageNoteTitle) {
                    TextField(L.damageNotePlaceholder, text: $damage.note, axis: .vertical).lineLimit(2...5)
                    Picker(L.damageKind, selection: $damage.severity) {
                        ForEach(DamageSeverity.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    Toggle(L.damageKnown, isOn: $damage.existedAtMoveIn)
                }
                Section {
                    Button(L.actionDeleteDamage, role: .destructive) {
                        store.deleteDamage(reportId: reportId, roomId: roomId, damageId: damage.id)
                        dismiss()
                    }
                    .buttonStyle(.maket(.danger))
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            .maketForm()
            .navigationTitle(L.damageEditTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.actionCancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.actionSave) {
                        store.updateDamage(
                            reportId: reportId,
                            roomId: roomId,
                            damageId: damage.id,
                            note: damage.note,
                            severity: damage.severity,
                            existedAtMoveIn: damage.existedAtMoveIn
                        )
                        dismiss()
                    }
                    .disabled(damage.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
