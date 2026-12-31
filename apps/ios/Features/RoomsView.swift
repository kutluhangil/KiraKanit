import KiraKanitCore
import SwiftUI

struct RoomsView: View {
    let services: AppServices
    @Bindable var flow: RoomFlow

    @State private var newRoomName = ""

    private var store: KiraKanitStore { services.store }

    var body: some View {
        ScrollView {
            VStack(spacing: KiraKanitTokens.Spacing.lg) {
                if let report = store.activeReport {
                    ScreenHeading(
                        title: L.tabRooms,
                        subtitle: L.reportProgress(report.kind.label, report.completedRoomCount, report.totalRoomCount)
                    )
                    records(report)
                    rooms(report)
                } else {
                    EmptyHome(title: L.emptyReportTitle, message: L.emptyRoomsMessage)
                }
            }
            .padding(KiraKanitTokens.Spacing.lg)
        }
        .maketScreen()
        .alert(L.addRoomTitle, isPresented: $flow.asksRoomName) {
            TextField(L.addRoomPlaceholder, text: $newRoomName)
            Button(L.actionCancel, role: .cancel) { newRoomName = "" }
            Button(L.actionAdd) {
                if let report = store.activeReport { store.addCustomRoom(reportId: report.id, name: newRoomName) }
                newRoomName = ""
            }
        }
    }

    private func records(_ report: InspectionReport) -> some View {
        VStack(spacing: 0) {
            recordRow(L.detailsTitle, detail: L.detailsSubtitle(report.keyCount), systemImage: "key.fill") { flow.sheet = .handover }
            Divider().overlay(KK.divider)
            recordRow(
                L.damagesAndMetersTitle,
                detail: L.damagesAndMetersSubtitle(report.allDamages.count, report.meters.filter { !$0.value.isEmpty }.count),
                systemImage: "gauge.with.needle.fill"
            ) { flow.sheet = .meters }
            if report.status != .locked {
                Divider().overlay(KK.divider)
                recordRow(L.addRoomTitle, detail: L.addRoomSubtitle, systemImage: "plus") { flow.asksRoomName = true }
            }
        }
        .padding(.horizontal, KiraKanitTokens.Spacing.lg)
        .background(KK.surface, in: .rect(cornerRadius: KiraKanitTokens.Radius.card))
    }

    private func recordRow(_ title: String, detail: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(KK.action)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(KiraFont.headline)
                    Text(detail).font(KiraFont.caption).foregroundStyle(KK.muted)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .heavy)).foregroundStyle(KK.muted)
            }
            .foregroundStyle(KK.ink)
            .padding(.vertical, KiraKanitTokens.Spacing.sm)
            .frame(minHeight: 62)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
    }

    private func rooms(_ report: InspectionReport) -> some View {
        let bedrooms = report.rooms.filter { $0.name.hasPrefix("Yatak") }.map(\.id)
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 158), spacing: 14)], spacing: 14) {
            ForEach(report.rooms) { room in
                Button { flow.open(room) } label: {
                    VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.xs) {
                        RoomModelView(
                            name: room.name,
                            isCompleted: room.isCompleted,
                            bedroomIndex: bedrooms.firstIndex(of: room.id) ?? 0
                        )
                        .frame(height: 112)
                        Text(RoomLabel.text(room.name)).font(KiraFont.section)
                        Text(room.summary)
                            .font(KiraFont.caption)
                            .foregroundStyle(KK.muted)
                            .lineLimit(2, reservesSpace: true)
                        Badge(text: room.isCompleted ? L.badgeDone : L.badgeMissing, tone: room.isCompleted ? .done : .pending)
                    }
                    .foregroundStyle(KK.ink)
                    .multilineTextAlignment(.leading)
                    .maketCard(padding: 16)
                }
                .buttonStyle(PressableStyle())
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
            }
        }
    }
}
