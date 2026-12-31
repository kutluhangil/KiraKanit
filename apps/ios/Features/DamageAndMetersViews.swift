import KiraKanitCore
import PhotosUI
import SwiftUI

struct DamagesAndMetersView: View {
    let services: AppServices
    let flow: RoomFlow

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                if let report = services.store.activeReport {
                    MaketSection(title: L.metersTitle, footer: L.metersFooter) {
                        ForEach(report.meters) { meter in
                            MeterRow(services: services, report: report, meter: meter)
                        }
                    }
                    if let room = report.rooms.first(where: \.isMetersArea), report.status != .locked {
                        Section {
                            Button {
                                flow.next = .capture(room)
                                dismiss()
                            } label: {
                                Label(L.actionCaptureMeters, systemImage: "camera.fill")
                            }
                            .buttonStyle(.maket())
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }
                    MaketSection(title: L.damagesTitle, footer: report.allDamages.isEmpty ? L.damagesEmpty : nil) {
                        ForEach(report.rooms) { room in
                            ForEach(room.damages) { damage in damageRow(damage, room: room, report: report) }
                        }
                    }
                }
            }
            .maketForm()
            .navigationTitle(L.damagesAndMetersTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.actionClose) { dismiss() } }
            }
        }
    }

    /// Damage carried over from move-in points at a photo of the move-in report.
    private func damageRow(_ damage: DamageRecord, room: RoomRecord, report: InspectionReport) -> some View {
        let source = services.store.pairedMoveInReport(for: report)?.rooms.first { $0.name == room.name }
        let owner = room.media.contains { $0.id == damage.mediaId } ? room : source
        return HStack(spacing: KiraKanitTokens.Spacing.sm) {
            MediaPicture(store: services.store, media: owner?.media.first { $0.id == damage.mediaId }, room: owner, maxPixelSize: 260)
                .frame(width: 76, height: 57)
                .clipShape(.rect(cornerRadius: KiraKanitTokens.Radius.chip))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(damage.note).font(KiraFont.headline)
                Text(L.damageRow(RoomLabel.text(room.name), damage.severity.label))
                    .font(KiraFont.caption)
                    .foregroundStyle(KK.muted)
            }
            Spacer(minLength: 0)
            if damage.existedAtMoveIn { Badge(text: L.compareKnown, tone: .done) }
        }
    }
}

private struct MeterRow: View {
    let services: AppServices
    let report: InspectionReport
    let meter: MeterReading

    @State private var value: String
    @State private var subscriber: String
    @State private var picked: PhotosPickerItem?
    @State private var isReading = false
    @State private var message: String?

    init(services: AppServices, report: InspectionReport, meter: MeterReading) {
        self.services = services
        self.report = report
        self.meter = meter
        _value = State(initialValue: meter.value)
        _subscriber = State(initialValue: meter.subscriberNo)
    }

    private var isLocked: Bool { report.status == .locked }

    var body: some View {
        VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.xs) {
            HStack {
                Label(meter.kind.label, systemImage: meter.kind.systemImage).font(KiraFont.headline)
                Spacer()
                TextField("0", text: $value)
                    .font(KiraFont.section.monospacedDigit())
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 130)
                    .accessibilityLabel(L.meterValue(meter.kind.label, meter.kind.unit))
                Text(meter.kind.unit).font(KiraFont.callout).foregroundStyle(KK.muted)
            }
            TextField(L.fieldSubscriber, text: $subscriber)
                .font(KiraFont.callout)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
            if !isLocked {
                let title = isReading ? L.meterReading : L.actionReadMeter
                PhotosPicker(selection: $picked, matching: .images) {
                    Label(title, systemImage: "text.viewfinder")
                        .font(KiraFont.caption)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.borderless)
                .disabled(isReading)
            }
            if let message { Text(message).font(KiraFont.caption).foregroundStyle(KK.pendingText) }
        }
        .disabled(isLocked)
        .onChange(of: value) { save(confirmed: true) }
        .onChange(of: subscriber) { save(confirmed: meter.ocrConfirmed) }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            Task { await read(item) }
        }
    }

    private func save(confirmed: Bool) {
        services.store.updateMeter(reportId: report.id, kind: meter.kind, value: value, subscriberNo: subscriber, ocrConfirmed: confirmed)
    }

    /// Keeps the photo as evidence in the meters area, then suggests the number it shows.
    private func read(_ item: PhotosPickerItem) async {
        isReading = true
        message = nil
        defer {
            isReading = false
            picked = nil
        }
        guard let bytes = try? await item.loadTransferable(type: Data.self) else {
            message = L.errorPhotoLoad
            return
        }
        if let room = report.rooms.first(where: \.isMetersArea) {
            guard let media = services.store.addCapturedMedia(reportId: report.id, roomId: room.id, stepKey: "wide", rawBytes: bytes) else {
                message = L.errorPhotoSave
                return
            }
            services.uploads.enqueue(reportId: report.id, media: media, ownerUserId: services.auth.session?.userId)
            services.store.updateMeter(reportId: report.id, kind: meter.kind, value: value, mediaId: media.id, ocrConfirmed: meter.ocrConfirmed)
            Task { await services.processUploads() }
        }
        if let recognized = await MeterOcrExtractor.recognizeMeterReading(from: bytes) {
            value = recognized
            message = L.meterCheck
        } else {
            message = L.meterNotRead
        }
    }
}
