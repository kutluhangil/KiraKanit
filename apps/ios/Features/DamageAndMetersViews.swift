import KiraKanitCore
import PhotosUI
import SwiftUI

public struct DamageAnnotationView: View {
    @Bindable var store: KiraKanitStore
    let reportId: String
    let roomId: String
    let media: MediaRecord

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var circle = NormalizedCircle(centerX: 0.5, centerY: 0.5, radius: 0.14)
    @State private var severity: DamageSeverity = .scratch
    @State private var note = ""
    @State private var existedAtMoveIn = false
    @State private var saveTrigger = 0
    @State private var didSave = false

    public init(store: KiraKanitStore, reportId: String, roomId: String, media: MediaRecord) {
        self.store = store
        self.reportId = reportId
        self.roomId = roomId
        self.media = media
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.md) {
                    Text("Fotoğraf üzerinde daireyi sürükleyerek hasar bölgesini işaretleyin.")
                        .font(KiraKanitFont.body(13))
                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))

                    GeometryReader { geo in
                        let projected = circle.project(width: geo.size.width, height: geo.size.height)
                        ZStack {
                            photoPreviewSurface
                            Circle()
                                .stroke(KiraKanitTokens.Colors.pendingDot(for: scheme), lineWidth: 3)
                                .fill(KiraKanitTokens.Colors.pendingDot(for: scheme).opacity(0.16))
                                .frame(width: projected.r * 2, height: projected.r * 2)
                                .position(x: projected.x, y: projected.y)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let nx = value.location.x / max(geo.size.width, 1)
                                    let ny = value.location.y / max(geo.size.height, 1)
                                    circle = NormalizedCircle(centerX: nx, centerY: ny, radius: circle.radius)
                                }
                        )
                    }
                    .aspectRatio(4.0 / 3.0, contentMode: .fit)
                    .accessibilityElement()
                    .accessibilityLabel("Hasar işaretleme alanı")
                    .accessibilityValue("Yatay yüzde \(Int(circle.centerX * 100)), dikey yüzde \(Int(circle.centerY * 100))")
                    .accessibilityAdjustableAction { direction in
                        let delta: Double = direction == .increment ? 0.08 : -0.08
                        circle = NormalizedCircle(
                            centerX: min(max(circle.centerX + delta, 0.05), 0.95),
                            centerY: circle.centerY,
                            radius: circle.radius
                        )
                    }

                    HStack {
                        Text("Daire boyutu")
                            .font(KiraKanitFont.body(13, weight: .semibold))
                        Slider(
                            value: Binding(
                                get: { circle.radius },
                                set: { circle = NormalizedCircle(centerX: circle.centerX, centerY: circle.centerY, radius: $0) }
                            ),
                            in: 0.05...0.35
                        )
                        .tint(KiraKanitTokens.Colors.primary(for: scheme))
                        .accessibilityLabel("Hasar dairesi yarıçapı")
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Şiddet")
                            .font(KiraKanitFont.body(13, weight: .semibold))
                        FlowPillLayout(spacing: 8) {
                            ForEach(DamageSeverity.allCases, id: \.self) { level in
                                Button {
                                    severity = level
                                } label: {
                                    Text(level.labelTR)
                                        .font(KiraKanitFont.body(13, weight: .semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(
                                            severity == level
                                                ? KiraKanitTokens.Colors.pendingDot(for: scheme)
                                                : KiraKanitTokens.Colors.surfaceSubtle(for: scheme),
                                            in: Capsule()
                                        )
                                        .foregroundStyle(
                                            severity == level ? .white : KiraKanitTokens.Colors.ink(for: scheme)
                                        )
                                }
                                .buttonStyle(.plain)
                                .frame(minHeight: 44)
                            }
                        }
                    }

                    TextField("Kısa hasar açıklaması (ör. Tezgâh sol köşede çizik)", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                        .padding(12)
                        .background(KiraKanitTokens.Colors.surface(for: scheme), in: RoundedRectangle(cornerRadius: 14))

                    Toggle("Bu hasar girişte zaten vardı", isOn: $existedAtMoveIn)
                        .font(KiraKanitFont.body(14))
                }
                .padding(KiraKanitTokens.Spacing.lg)
            }
            .background(KiraKanitTokens.Colors.bg(for: scheme).ignoresSafeArea())
            .navigationTitle("Hasar İşaretle")
            .navigationBarTitleDisplayMode(.inline)
            .sensoryFeedback(.success, trigger: saveTrigger)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        guard !didSave else { return }
                        didSave = true
                        store.addDamage(
                            reportId: reportId,
                            roomId: roomId,
                            mediaId: media.id,
                            circle: circle,
                            note: note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? severity.labelTR : note,
                            severity: severity,
                            existedAtMoveIn: existedAtMoveIn
                        )
                        saveTrigger += 1
                        dismiss()
                    }
                    .disabled(didSave)
                }
            }
        }
    }

    @ViewBuilder
    private var photoPreviewSurface: some View {
        if let fileURL = store.mediaFileURL(filename: media.localFilename) {
            AsyncMediaImageView(fileURL: fileURL, maxPixelSize: 1000)
        } else {
            ZStack {
                KiraKanitTokens.Colors.surfaceSubtle(for: scheme)
                VStack(spacing: 6) {
                    Image(systemName: "photo")
                        .font(.largeTitle)
                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                    Text("#\(String(media.sha256.prefix(12)))")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                }
            }
        }
    }
}

public struct DamagesAndMetersView: View {
    @Bindable var store: KiraKanitStore
    @Environment(\.colorScheme) private var scheme
    @FocusState private var keyboardFocused: Bool

    public init(store: KiraKanitStore) {
        self.store = store
    }

    public var body: some View {
        List {
            if let report = store.activeReport {
                Section("Sayaçlar (OCR Onaylı)") {
                    ForEach(report.meters) { meter in
                        MeterRowEditor(store: store, reportId: report.id, meter: meter, isLocked: report.status == .locked)
                    }
                }

                ForEach(DamageSeverity.allCases, id: \.self) { severity in
                    let items = report.allDamages.filter { $0.damage.severity == severity }
                    if !items.isEmpty {
                        Section(severity.labelTR) {
                            ForEach(items, id: \.damage.id) { entry in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(entry.roomName)
                                            .font(KiraKanitFont.body(14, weight: .semibold))
                                        Spacer()
                                        if entry.damage.existedAtMoveIn {
                                            Text("Girişte vardı")
                                                .font(KiraKanitFont.body(11, weight: .semibold))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 3)
                                                .background(KiraKanitTokens.Colors.primaryContainer(for: scheme), in: Capsule())
                                                .foregroundStyle(KiraKanitTokens.Colors.onPrimaryContainer(for: scheme))
                                        }
                                    }
                                    Text(entry.damage.note)
                                        .font(KiraKanitFont.body(13))
                                        .foregroundStyle(KiraKanitTokens.Colors.muted(for: scheme))
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Hasar ve Sayaçlar")
        .scrollDismissesKeyboard(.interactively)
    }
}

private struct MeterRowEditor: View {
    @Bindable var store: KiraKanitStore
    let reportId: String
    let meter: MeterReading
    let isLocked: Bool
    @State private var draftValue: String
    @State private var draftSubscriberNo: String
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var ocrBusy = false

    init(store: KiraKanitStore, reportId: String, meter: MeterReading, isLocked: Bool) {
        self.store = store
        self.reportId = reportId
        self.meter = meter
        self.isLocked = isLocked
        _draftValue = State(initialValue: meter.value)
        _draftSubscriberNo = State(initialValue: meter.subscriberNo)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(meter.kind.labelTR)
                        .font(KiraKanitFont.body(15, weight: .semibold))
                    Text(meter.ocrConfirmed ? "Onaylandı (\(meter.kind.unit))" : "Değer girin veya OCR okutun (\(meter.kind.unit))")
                        .font(KiraKanitFont.body(12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                TextField("0", text: $draftValue)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 96)
                    .disabled(isLocked)
                    .accessibilityLabel("\(meter.kind.labelTR) endeks değeri (\(meter.kind.unit))")
                    .onChange(of: draftValue) { _, newValue in
                        if !isLocked && newValue != meter.value {
                            store.updateMeter(reportId: reportId, kind: meter.kind, value: newValue, subscriberNo: draftSubscriberNo, ocrConfirmed: meter.ocrConfirmed)
                        }
                    }
                Button("Onayla") {
                    store.updateMeter(reportId: reportId, kind: meter.kind, value: draftValue, subscriberNo: draftSubscriberNo, ocrConfirmed: true)
                }
                .buttonStyle(.bordered)
                .disabled(isLocked)
            }
            TextField("Tesisat / Abone No (isteğe bağlı, ör. İSKİ / İGDAŞ)", text: $draftSubscriberNo)
                .font(KiraKanitFont.body(12.5))
                .textInputAutocapitalization(.characters)
                .disabled(isLocked)
                .accessibilityLabel("\(meter.kind.labelTR) tesisat veya abone numarası")
                .onChange(of: draftSubscriberNo) { _, newValue in
                    if !isLocked && newValue != meter.subscriberNo {
                        store.updateMeter(reportId: reportId, kind: meter.kind, value: draftValue, subscriberNo: newValue, ocrConfirmed: meter.ocrConfirmed)
                    }
                }
            if !isLocked {
                HStack {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label(ocrBusy ? "OCR okunuyor..." : "Fotoğraftan OCR oku", systemImage: "text.viewfinder")
                            .font(KiraKanitFont.body(12.5, weight: .semibold))
                    }
                    .disabled(ocrBusy)
                }
            }
        }
        .onChange(of: meter.value) { _, external in
            if external != draftValue { draftValue = external }
        }
        .onChange(of: meter.subscriberNo) { _, external in
            if external != draftSubscriberNo { draftSubscriberNo = external }
        }
        .onChange(of: selectedPhoto) { _, item in
            guard let item else { return }
            ocrBusy = true
            Task { @MainActor in
                if let data = try? await item.loadTransferable(type: Data.self),
                   let recognized = await MeterOcrExtractor.recognizeMeterReading(from: data) {
                    draftValue = recognized
                    store.updateMeter(reportId: reportId, kind: meter.kind, value: recognized, subscriberNo: draftSubscriberNo, ocrConfirmed: false)
                }
                ocrBusy = false
                selectedPhoto = nil
            }
        }
    }
}
