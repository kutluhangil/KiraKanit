import KiraKanitCore
import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case report, rooms, compare, approval, settings

    /// The phone bar holds four tabs; settings open from the report header.
    static let bar: [AppTab] = [.report, .rooms, .compare, .approval]

    var id: String { rawValue }

    var title: String {
        switch self {
        case .report: L.tabReport
        case .rooms: L.tabRooms
        case .compare: L.tabCompare
        case .approval: L.tabApproval
        case .settings: L.tabSettings
        }
    }

    var systemImage: String {
        switch self {
        case .report: "cube"
        case .rooms: "square.grid.2x2"
        case .compare: "arrow.left.arrow.right"
        case .approval: "house"
        case .settings: "gearshape"
        }
    }
}

struct RootView: View {
    @Bindable var store: KiraKanitStore
    private let services: AppServices

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @AppStorage("retentionYears") private var retentionYears = 3
    @AppStorage("retentionAskAfter") private var retentionAskAfter = 0.0
    @SceneStorage("selectedTab") private var tab: AppTab = .report
    @State private var flow: RoomFlow
    @State private var expiredReport: InspectionReport?

    init(services: AppServices) {
        self.services = services
        store = services.store
        _flow = State(initialValue: RoomFlow(services: services))
    }

    var body: some View {
        Group {
            if !store.hasCompletedOnboarding {
                OnboardingView(store: store, flow: flow)
            } else if horizontalSizeClass == .regular {
                wideLayout
            } else {
                phoneLayout
            }
        }
        .background { presenters }
        .task {
            guard Date().timeIntervalSince1970 >= retentionAskAfter else { return }
            expiredReport = store.reportsPastRetention(years: retentionYears).first
        }
    }

    /// Kept beside the screens, not around them: an outer alert would silence the alerts of the screens inside.
    private var presenters: some View {
        Color.clear
            .modifier(RoomFlowPresenter(services: services, flow: flow))
            .alert(L.alertStorageTitle, isPresented: Binding(
                get: { store.recoveryErrorMessage != nil },
                set: { if !$0 { store.recoveryErrorMessage = nil } }
            )) {
                Button(L.actionOk, role: .cancel) {}
            } message: {
                Text(store.recoveryErrorMessage ?? "")
            }
            .alert(L.retentionAskTitle, isPresented: Binding(
                get: { expiredReport != nil },
                set: { if !$0 { expiredReport = nil } }
            ), presenting: expiredReport) { report in
                Button(L.retentionKeep, role: .cancel) {
                    retentionAskAfter = Date().addingTimeInterval(180 * 86_400).timeIntervalSince1970
                }
                Button(L.actionDelete, role: .destructive) {
                    services.uploads.removeJobs(forReportId: report.id)
                    store.deleteReportPair(moveOutId: report.id)
                }
            } message: { report in
                Text(L.retentionAskMessage(report.propertyLabel, retentionYears))
            }
    }

    private var phoneLayout: some View {
        screen(for: tab == .settings ? .report : tab)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                MaketTabBar(selection: $tab)
            }
    }

    private var wideLayout: some View {
        NavigationSplitView {
            List(AppTab.allCases, selection: Binding<AppTab?>(
                get: { tab },
                set: { if let value = $0 { tab = value } }
            )) { item in
                Label(item.title, systemImage: item.systemImage)
                    .font(KiraFont.headline)
                    .tag(item)
            }
            .scrollContentBackground(.hidden)
            .background(KK.surface)
            .navigationTitle(L.appName)
            .navigationSplitViewColumnWidth(min: 200, ideal: 230)
        } detail: {
            if tab == .settings {
                NavigationStack { SettingsView(services: services) }
            } else {
                screen(for: tab)
            }
        }
        .tint(KK.primary)
    }

    @ViewBuilder
    private func screen(for tab: AppTab) -> some View {
        switch tab {
        case .report, .settings:
            ReportOverviewView(
                services: services,
                flow: flow,
                onOpenSettings: horizontalSizeClass == .regular ? nil : { flow.sheet = .settings }
            )
        case .rooms:
            RoomsView(services: services, flow: flow)
        case .compare:
            ComparisonView(services: services, flow: flow)
        case .approval:
            ApprovalView(services: services, flow: flow)
        }
    }
}

private struct MaketTabBar: View {
    @Binding var selection: AppTab
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.bar) { tab in
                let isSelected = tab == selection || (tab == .report && selection == .settings)
                Button {
                    withAnimation(.kira(reduceMotion: reduceMotion)) { selection = tab }
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: tab.systemImage).font(.system(size: 18, weight: .semibold))
                        Text(tab.title)
                            .font(KiraFont.micro)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(isSelected ? KK.onPrimary : KK.muted)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: KiraKanitTokens.Radius.control)
                                .fill(KK.primary)
                                .matchedGeometryEffect(id: "selection", in: namespace)
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(5)
        .background(KK.surface, in: .rect(cornerRadius: KiraKanitTokens.Radius.bar))
        .shadow(color: KiraKanitTokens.Model.ink.opacity(0.18), radius: 12, y: 8)
        .padding(.horizontal, KiraKanitTokens.Spacing.md)
        .padding(.top, KiraKanitTokens.Spacing.xs)
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }
}
