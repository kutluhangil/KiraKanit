import KiraKanitCore
import SwiftUI

public struct RoomDetailView: View {
    @Bindable var store: KiraKanitStore
    let reportId: String
    let roomId: String
    var uploadQueue: UploadQueueManager?
    var onStartCapture: () -> Void
    var onAnnotateMedia: (MediaRecord) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var editingDamage: DamageRecord?
    @State private var editNote = ""
    @State private var editSeverity: DamageSeverity = .scratch
    @State private var editExisted = false

    public init(
        store: KiraKanitStore,
        reportId: String,
        roomId: String,
        uploadQueue: UploadQueueManager? = nil,
        onStartCapture: @escaping () -> Void,
        onAnnotateMedia: @escaping (MediaRecord) -> Void
    ) {
        self.store = store
        self.reportId = reportId
        self.roomId = roomId
        self.uploadQueue = uploadQueue
        self.onStartCapture = onStartCapture
        self.onAnnotateMedia = onAnnotateMedia
    }

    private var report: InspectionReport? {
        store.reports.first(where: { $0.id == reportId })
    }

    private var room: RoomRecord? {
        report?.rooms.first(where: { $0.id == roomId })
    }

    private var isLocked: Bool {
        report?.status == .locked
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.lg) {
                    if let room {
                        headerCard(room: room)
                        mediaGridSection(room: room)
                        damagesSection(room: room)
                    }
                }
                .padding(KiraKanitTokens.Spacing.lg)
            }
            .background(KiraKanitTokens.Colors.bg(for: scheme).ignoresSafeArea())
            .navigationTitle(room?.name ?? "Oda Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
                if !isLocked {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            onStartCapture()
                            dismiss()
                        } label: {
                            Label("Çekim Yap", systemImage: "camera")
                        }
                    }
                }
            }
            .sheet(item: $editingDamage) { dmg in
                NavigationStack {
                    Form {
                        Section("Hasar Notu") {
                            TextField("Açıklama", text: $editNote, axis: .vertical)
                            Picker("Şiddet", selection: $editSeverity) {
                                ForEach(DamageSeverity.allCases, id: \.self) { level in
                                    Text(level.labelTR).tag(level)
                                }
                            }
                            Toggle("Girişte vardı", isOn: $editExisted)
                        }
                        if !isLocked {
                            Section {
                                Button("Hasar kaydını sil", role: .destructive) {
                                    store.deleteDamage(reportId: reportId, roomId: roomId, damageId: dmg.id)
                                    editingDamage = nil
                                }
                            }
                        }
                    }
                    .navigationTitle("Hasarı Düzenle")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Vazgeç") { editingDamage = nil }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Kaydet") {
                                store.updateDamage(
                                    reportId: reportId,
                                    roomId: roomId,
                                    damageId: dmg.id,
                                    note: editNote,
                                    severity: editSeverity,
                                    existedAtMoveIn: editExisted
                                )
                                editingDamage = nil
                            }
                            .disabled(isLocked)
                        }
                    }
                }
            }
        }
    }

    private func headerCard(room: RoomRecord) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(room.photoCount) medya · \(room.noteCount) hasar notu")
                    .font(KiraKanitFont.body(15, weight: .semibold))
                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                Text(isLocked ? "Kilitli tutanak — değişiklik için yeni sürüm açın." : "Fotoğrafa dokunarak hasar işaretleyebilir veya taslakken silebilirsiniz.")
                    .font(KiraKanitFont.body(12.5))
                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
            }
            Spacer()
        }
        .padding(16)
        .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 18))
    }

    private func mediaGridSection(room: RoomRecord) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Fotoğraf ve Videolar")
                .font(KiraKanitFont.body(16, weight: .bold))
                .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))

            if room.media.isEmpty {
                VStack(spacing: 10) {
                    Text("Bu odada henüz çekim yapılmadı.")
                        .font(KiraKanitFont.body(14))
                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                    if !isLocked {
                        Button("Rehberli Çekimi Başlat") {
                            onStartCapture()
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(KiraKanitTokens.Colors.primary(for: scheme))
                        .foregroundStyle(KiraKanitTokens.Colors.onPrimary(for: scheme))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 18))
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(room.media) { media in
                        let circles = room.damages.filter { $0.mediaId == media.id }.map(\.circle)
                        let fileURL = media.kind == "video" ? nil : store.mediaFileURL(filename: media.localFilename)
                        VStack(alignment: .leading, spacing: 6) {
                            Button {
                                if !isLocked {
                                    onAnnotateMedia(media)
                                    dismiss()
                                }
                            } label: {
                                GeometryReader { geo in
                                    ZStack {
                                        KiraKanitTokens.Colors.surfaceSubtle(for: scheme)
                                        if let fileURL {
                                            AsyncMediaImageView(fileURL: fileURL, maxPixelSize: 500)
                                        } else {
                                            Image(systemName: media.kind == "video" ? "video.fill" : "photo")
                                                .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                                        }
                                        ForEach(Array(circles.enumerated()), id: \.offset) { _, circle in
                                            let p = circle.project(width: geo.size.width, height: geo.size.height)
                                            Circle()
                                                .stroke(KiraKanitTokens.Colors.pendingDot(for: scheme), lineWidth: 2.5)
                                                .fill(KiraKanitTokens.Colors.pendingDot(for: scheme).opacity(0.18))
                                                .frame(width: p.r * 2, height: p.r * 2)
                                                .position(x: p.x, y: p.y)
                                        }
                                    }
                                    .frame(width: geo.size.width, height: geo.size.height)
                                    .clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                }
                                .aspectRatio(4.0 / 3.0, contentMode: .fit)
                            }
                            .buttonStyle(.plain)
                            .disabled(isLocked)
                            .accessibilityLabel("\(stepTitle(for: media.stepKey)) medyası")
                            .accessibilityHint(isLocked ? "Kilitli tutanak" : "Hasar işaretlemek için dokunun")

                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(stepTitle(for: media.stepKey))
                                        .font(KiraKanitFont.body(12.5, weight: .semibold))
                                    Text("#\(String(media.sha256.prefix(10)))")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                                }
                                Spacer()
                                if !isLocked {
                                    Button(role: .destructive) {
                                        uploadQueue?.removeJobs(forMediaId: media.id)
                                        store.deleteMedia(reportId: reportId, roomId: roomId, mediaId: media.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.subheadline)
                                            .frame(width: 44, height: 44)
                                            .contentShape(Rectangle())
                                    }
                                    .accessibilityLabel("\(stepTitle(for: media.stepKey)) medyasını sil")
                                }
                            }
                        }
                        .padding(10)
                        .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
        }
    }

    private func damagesSection(room: RoomRecord) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Oda Hasar Notları")
                .font(KiraKanitFont.body(16, weight: .bold))
                .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))

            if room.damages.isEmpty {
                Text("Bu odada kayıtlı hasar notu yok.")
                    .font(KiraKanitFont.body(13.5))
                    .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
            } else {
                ForEach(room.damages) { dmg in
                    Button {
                        editNote = dmg.note
                        editSeverity = dmg.severity
                        editExisted = dmg.existedAtMoveIn
                        editingDamage = dmg
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(dmg.note)
                                    .font(KiraKanitFont.body(14, weight: .semibold))
                                    .foregroundStyle(KiraKanitTokens.Colors.ink(for: scheme))
                                Text(dmg.severity.labelTR)
                                    .font(KiraKanitFont.body(12))
                                    .foregroundStyle(KiraKanitTokens.Colors.pendingText(for: scheme))
                            }
                            Spacer()
                            if dmg.existedAtMoveIn {
                                Text("Girişte vardı")
                                    .font(KiraKanitFont.body(11, weight: .semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(KiraKanitTokens.Colors.primaryContainer(for: scheme), in: Capsule())
                                    .foregroundStyle(KiraKanitTokens.Colors.onPrimaryContainer(for: scheme))
                            }
                        }
                        .padding(14)
                        .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func stepTitle(for key: String) -> String {
        CaptureStep.standardSteps.first(where: { $0.key == key })?.titleTR ?? key
    }
}
