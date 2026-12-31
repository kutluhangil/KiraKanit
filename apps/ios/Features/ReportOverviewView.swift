import KiraKanitCore
import SwiftUI

struct ReportOverviewView: View {
    let services: AppServices
    @Bindable var flow: RoomFlow
    /// Nil when settings already have a place in the sidebar.
    var onOpenSettings: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var turn = HomeModelView.defaultTurn

    private var store: KiraKanitStore { services.store }

    private func selectedRoom(in report: InspectionReport) -> RoomRecord? {
        report.rooms.first { $0.id == store.selectedRoomId }
            ?? report.rooms.first { !$0.isCompleted }
            ?? report.rooms.first
    }

    var body: some View {
        ScrollView {
            if let report = store.activeReport {
                VStack(spacing: KiraKanitTokens.Spacing.md) {
                    header(report)
                    if horizontalSizeClass == .regular {
                        HStack(alignment: .center, spacing: KiraKanitTokens.Spacing.xl) {
                            model(report, height: 520)
                            roomCard(report).frame(maxWidth: 360)
                        }
                    } else {
                        model(report, height: 296)
                        roomCard(report)
                    }
                }
                .padding(KiraKanitTokens.Spacing.lg)
            } else {
                EmptyHome(
                    title: L.emptyReportTitle,
                    message: L.emptyReportMessage,
                    actionTitle: L.actionNewReport,
                    action: { flow.sheet = .newReport }
                )
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .maketScreen()
        .sensoryFeedback(.impact(flexibility: .soft), trigger: store.selectedRoomId)
        .alert(L.deleteReportTitle, isPresented: $flow.confirmsReportDeletion) {
            Button(L.actionCancel, role: .cancel) {}
            Button(L.actionDelete, role: .destructive) {
                guard let report = store.activeReport else { return }
                services.uploads.removeJobs(forReportId: report.id)
                store.deleteReport(id: report.id)
            }
        } message: {
            Text(L.deleteReportMessage)
        }
    }

    private func header(_ report: InspectionReport) -> some View {
        HStack(alignment: .top, spacing: KiraKanitTokens.Spacing.xs) {
            VStack(alignment: .leading, spacing: 4) {
                reportMenu(report)
                Text(L.reportProgress(report.kind.label, report.completedRoomCount, report.totalRoomCount))
                    .font(KiraFont.text(16, .semibold))
                    .foregroundStyle(KK.onBgMuted)
                    .contentTransition(.numericText())
                    .animation(.kira(reduceMotion: reduceMotion), value: report.completedRoomCount)
            }
            Spacer(minLength: 0)
            RoundIconButton(systemImage: "plus", label: L.actionNewReport) { flow.sheet = .newReport }
            if let onOpenSettings {
                RoundIconButton(systemImage: "gearshape.fill", label: L.tabSettings, action: onOpenSettings)
            }
        }
    }

    private func reportMenu(_ report: InspectionReport) -> some View {
        Menu {
            ForEach(store.reports) { item in
                Button {
                    store.selectReport(id: item.id)
                } label: {
                    Label(
                        L.reportMenuItem(item.propertyLabel, item.kind.label, item.version),
                        systemImage: item.id == report.id ? "checkmark" : "doc.text"
                    )
                }
            }
            Divider()
            Button(role: .destructive) { flow.confirmsReportDeletion = true } label: {
                Label(L.actionDeleteReport, systemImage: "trash")
            }
        } label: {
            HStack(spacing: 6) {
                Text(report.propertyLabel)
                    .font(KiraFont.display)
                    .tracking(-0.8)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .multilineTextAlignment(.leading)
                Image(systemName: "chevron.down").font(.system(size: 15, weight: .heavy))
            }
            .foregroundStyle(KK.ink)
        }
        .accessibilityLabel(L.reportMenuLabel(report.propertyLabel))
    }

    private func model(_ report: InspectionReport, height: CGFloat) -> some View {
        VStack(spacing: 0) {
            HomeModelView(
                rooms: report.rooms,
                selectedId: selectedRoom(in: report)?.id,
                turn: $turn,
                onSelect: { store.selectedRoomId = $0 }
            )
            .frame(height: height)
            .id(report.id)
            HStack(spacing: 14) {
                Text(L.modelTurn)
                    .font(KiraFont.caption)
                    .foregroundStyle(KK.onBgMuted)
                Slider(value: $turn, in: HomeModelView.turnRange)
                    .tint(KK.primary)
                    .accessibilityLabel(L.modelTurn)
            }
            .frame(minHeight: 44)
        }
    }

    @ViewBuilder
    private func roomCard(_ report: InspectionReport) -> some View {
        if let room = selectedRoom(in: report) {
            VStack(alignment: .leading, spacing: KiraKanitTokens.Spacing.md) {
                HStack(spacing: KiraKanitTokens.Spacing.sm) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(RoomLabel.text(room.name)).font(KiraFont.title).tracking(-0.4)
                        Text(room.summary).font(KiraFont.callout).foregroundStyle(KK.muted)
                    }
                    Spacer(minLength: 0)
                    Badge(text: room.isCompleted ? L.badgeDone : L.badgeMissing, tone: room.isCompleted ? .done : .pending)
                }
                if report.status == .locked {
                    Button(L.actionOpenRoom) { flow.open(room) }.buttonStyle(.maket(.ink))
                } else if room.isCompleted {
                    Button { flow.startCapture(room) } label: { Label(L.actionAddPhoto, systemImage: "camera.fill") }
                        .buttonStyle(.maket())
                    Button(L.actionOpenRoom) { flow.open(room) }.buttonStyle(.maket(.quiet))
                } else {
                    Button { flow.open(room) } label: {
                        Label(
                            room.isMetersArea ? L.actionEnterMeters : L.actionCaptureRoom,
                            systemImage: room.isMetersArea ? "gauge.with.needle.fill" : "camera.fill"
                        )
                    }
                    .buttonStyle(.maket())
                }
            }
            .maketCard()
            .id(room.id)
            .transition(reduceMotion ? .opacity : .push(from: .bottom).combined(with: .opacity))
            .animation(.kira(reduceMotion: reduceMotion), value: room.id)
        }
    }
}

extension RoomRecord {
    var summary: String {
        if !isCompleted { return isMetersArea ? L.metersSubtitle : L.roomNotCaptured }
        return noteCount > 0 ? L.roomSummaryNotes(photoCount, noteCount) : L.roomSummary(photoCount)
    }
}
