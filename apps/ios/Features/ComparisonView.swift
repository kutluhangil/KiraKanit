import KiraKanitCore
import SwiftUI

struct ComparisonView: View {
    let services: AppServices
    let flow: RoomFlow

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var time = 0.0
    @State private var stepKey = "wide"

    private var store: KiraKanitStore { services.store }

    var body: some View {
        ScrollView {
            if let report = store.activeReport, let room = selectedRoom(in: report) {
                content(report: report, roomName: room.name)
                    .padding(KiraKanitTokens.Spacing.lg)
            } else {
                EmptyHome(title: L.emptyReportTitle, message: L.emptyCompareMessage)
            }
        }
        .maketScreen()
        .sensoryFeedback(.selection, trigger: Int(time * 4))
    }

    private func selectedRoom(in report: InspectionReport) -> RoomRecord? {
        report.rooms.first { $0.id == store.selectedRoomId } ?? report.rooms.first
    }

    private func room(_ name: String, in report: InspectionReport?) -> RoomRecord? {
        report?.rooms.first { $0.name == name }
    }

    @ViewBuilder
    private func content(report: InspectionReport, roomName: String) -> some View {
        let moveIn = store.pairedMoveInReport(for: report)
        let moveOut = store.pairedMoveOutReport(for: report)
        let before = room(roomName, in: moveIn)
        let after = room(roomName, in: moveOut)

        VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.md) {
            ScreenHeading(title: L.compareTitle(RoomLabel.text(roomName)))
            roomPicker(report, selected: roomName)
            if horizontalSizeClass == .regular {
                HStack(alignment: .top, spacing: 28) {
                    timeMachine(roomName, before: before, after: after, moveIn: moveIn, moveOut: moveOut)
                    VStack(spacing: KiraKanitTokens.Spacing.md) {
                        damages(before: before, after: after)
                        photos(roomName, before: before, after: after)
                    }
                    .frame(maxWidth: 440)
                }
            } else {
                timeMachine(roomName, before: before, after: after, moveIn: moveIn, moveOut: moveOut)
                damages(before: before, after: after)
                photos(roomName, before: before, after: after)
            }
        }
        .onChange(of: roomName) { time = 0 }
        .task(id: "\(roomName)-\(moveOut?.id ?? "")") {
            guard moveOut != nil, time == 0 else { return }
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.6)) { time = 1 }
        }
    }

    private func roomPicker(_ report: InspectionReport, selected: String) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(report.rooms.filter { !$0.isMetersArea }) { room in
                    ChoiceChip(title: RoomLabel.text(room.name), isSelected: room.name == selected) {
                        store.selectedRoomId = room.id
                    }
                }
            }
        }
        .scrollClipDisabled()
    }

    @ViewBuilder
    private func timeMachine(
        _ roomName: String,
        before: RoomRecord?,
        after: RoomRecord?,
        moveIn: InspectionReport?,
        moveOut: InspectionReport?
    ) -> some View {
        VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.xs) {
            RoomCornerView(
                roomName: roomName,
                time: time,
                newDamageCount: (after?.damages ?? []).filter { !$0.existedAtMoveIn }.count,
                knownDamageCount: (before?.damages ?? after?.damages.filter(\.existedAtMoveIn) ?? []).count,
                keepsFurniture: moveIn?.turkeyDetails.furnished ?? false
            )
            .frame(height: horizontalSizeClass == .regular ? 460 : 330)
            .id(roomName)

            if let moveOut {
                let shown = time < 0.5 ? moveIn : moveOut
                Text(L.compareMoment(
                    time < 0.5 ? L.chipMoveIn : L.chipMoveOut,
                    shown?.createdAt.formatted(date: .long, time: .omitted) ?? L.compareNoDate
                ))
                .font(KiraFont.headline)
                .contentTransition(.opacity)
                Slider(value: $time, in: 0...1)
                    .tint(KK.action)
                    .accessibilityLabel(L.compareSlider)
                    .accessibilityValue(time < 0.5 ? L.chipMoveIn : L.chipMoveOut)
                HStack {
                    Text(L.chipMoveIn)
                    Spacer()
                    Text(L.chipMoveOut)
                }
                .font(KiraFont.caption)
                .foregroundStyle(KK.onBgMuted)
            } else if let moveIn {
                VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.sm) {
                    Text(L.compareNoMoveOut).font(KiraFont.body)
                    Button(L.actionStartMoveOut) {
                        if services.purchases.canExportOrShare(isDemoReport: moveIn.isDemo) {
                            let name = roomName
                            if let created = store.createMoveOutReport(fromMoveInId: moveIn.id) {
                                store.selectedRoomId = created.rooms.first { $0.name == name }?.id
                            }
                        } else {
                            flow.sheet = .paywall
                        }
                    }
                    .buttonStyle(.maket())
                }
                .maketCard()
            }
        }
    }

    @ViewBuilder
    private func damages(before: RoomRecord?, after: RoomRecord?) -> some View {
        let items = after?.damages ?? before?.damages ?? []
        VStack(spacing: 0) {
            if items.isEmpty {
                Text(L.compareNoDamage)
                    .font(KiraFont.body)
                    .foregroundStyle(KK.muted)
                    .frame(maxWidth: .infinity, minHeight: 62, alignment: .leading)
            }
            ForEach(items) { item in
                let isKnown = item.existedAtMoveIn || after == nil
                HStack(spacing: KiraKanitTokens.Spacing.sm) {
                    Text(item.note).font(KiraFont.headline)
                    Spacer(minLength: 0)
                    Badge(text: isKnown ? L.compareKnown : L.compareNew, tone: isKnown ? .done : .pending)
                }
                .padding(.vertical, 10)
                .frame(minHeight: 62)
                if item.id != items.last?.id { Divider().overlay(KK.divider) }
            }
        }
        .padding(.horizontal, KiraKanitTokens.Spacing.lg)
        .background(KK.surface, in: .rect(cornerRadius: KiraKanitTokens.Radius.card))
    }

    // MARK: Photos

    @ViewBuilder
    private func photos(_ roomName: String, before: RoomRecord?, after: RoomRecord?) -> some View {
        let old = before?.media.first { $0.stepKey == stepKey }
        let new = after?.media.first { $0.stepKey == stepKey }
        VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.sm) {
            Text(L.comparePhotos).font(KiraFont.section)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(CaptureStep.standardSteps) { step in
                        ChoiceChip(title: step.title, isSelected: step.key == stepKey) { stepKey = step.key }
                    }
                }
            }
            .scrollClipDisabled()

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    photo(old, room: before, roomName: roomName, emptyText: L.compareNoMoveInPhoto)
                    photo(new, room: after, roomName: roomName, emptyText: L.compareNoMoveOutPhoto)
                        .mask(alignment: .trailing) { Rectangle().frame(width: geo.size.width * time) }
                    Rectangle()
                        .fill(.white)
                        .frame(width: 4)
                        .offset(x: geo.size.width * (1 - time) - 2)
                        .opacity(time > 0.01 && time < 0.99 ? 1 : 0)
                }
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 8).onChanged { value in
                    guard after != nil else { return }
                    time = min(max(1 - value.location.x / max(geo.size.width, 1), 0), 1)
                })
            }
            .aspectRatio(4 / 3, contentMode: .fit)
            .clipShape(.rect(cornerRadius: KiraKanitTokens.Radius.card))
            .accessibilityElement()
            .accessibilityLabel(L.comparePhotos)
            .accessibilityValue(time < 0.5 ? L.chipMoveIn : L.chipMoveOut)

            if let shown = time < 0.5 ? old : new {
                Text(L.photoFingerprint(String(shown.sha256.prefix(16))))
                    .font(KiraFont.hash)
                    .foregroundStyle(KK.onBgMuted)
            }
        }
    }

    private func photo(_ media: MediaRecord?, room: RoomRecord?, roomName: String, emptyText: String) -> some View {
        MediaPicture(store: store, media: media, room: room, emptyText: emptyText, maxPixelSize: 1100)
    }
}

/// A stored photo with its damage circles. Sample reports have no files, so they show the model room instead.
struct MediaPicture: View {
    let store: KiraKanitStore
    let media: MediaRecord?
    let room: RoomRecord?
    var emptyText = ""
    var maxPixelSize = 600

    private var circles: [NormalizedCircle] {
        guard let media else { return [] }
        return (room?.damages ?? []).filter { $0.mediaId == media.id }.map(\.circle)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                KK.surfaceSubtle
                if let media {
                    if media.kind == "video" {
                        Image(systemName: "video.fill").font(.largeTitle).foregroundStyle(KK.muted)
                    } else if let url = store.mediaFileURL(filename: media.localFilename) {
                        AsyncMediaImageView(fileURL: url, maxPixelSize: maxPixelSize)
                    } else if media.localFilename.isEmpty, media.id.hasPrefix("demo-"), let room {
                        SamplePhoto(room: room, media: media)
                    } else {
                        Label(L.photoMissing, systemImage: "exclamationmark.triangle")
                            .font(KiraFont.caption)
                            .foregroundStyle(KK.pendingText)
                    }
                } else {
                    Text(emptyText)
                        .font(KiraFont.caption)
                        .foregroundStyle(KK.muted)
                        .multilineTextAlignment(.center)
                        .padding()
                }
                ForEach(Array(circles.enumerated()), id: \.offset) { _, circle in
                    let p = circle.project(width: geo.size.width, height: geo.size.height)
                    Circle()
                        .fill(KK.action.opacity(0.18))
                        .stroke(KK.action, lineWidth: 3)
                        .frame(width: p.r * 2, height: p.r * 2)
                        .position(x: p.x, y: p.y)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
    }
}

/// Stands in for a photograph in the sample report.
struct SamplePhoto: View {
    let room: RoomRecord
    let media: MediaRecord

    @MainActor
    static func jpeg(room: RoomRecord, media: MediaRecord) -> Data? {
        let renderer = ImageRenderer(content: SamplePhoto(room: room, media: media).frame(width: 800, height: 600))
        renderer.isOpaque = true
        return renderer.uiImage?.jpegData(compressionQuality: 0.85)
    }

    @MainActor
    static func jpeg(room: RoomRecord, stepKey: String) -> Data? {
        jpeg(room: room, media: MediaRecord(roomId: room.id, stepKey: stepKey, sha256: ""))
    }

    private var turn: Double {
        switch media.stepKey {
        case "walls": 24
        case "floor": 52
        case "ceiling": 34
        case "doors_windows": 66
        case "appliances": 16
        default: 42
        }
    }

    var body: some View {
        let isMoveOut = media.id.hasPrefix("demo-cikis")
        RoomCornerView(
            roomName: room.name,
            time: isMoveOut ? 1 : 0,
            newDamageCount: isMoveOut ? room.damages.filter { !$0.existedAtMoveIn }.count : 0,
            knownDamageCount: room.damages.filter(\.existedAtMoveIn).count,
            keepsFurniture: false,
            turn: turn
        )
        .scaleEffect(1.25)
        .background(KK.primaryContainer)
    }
}
