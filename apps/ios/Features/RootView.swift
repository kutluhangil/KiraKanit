import KiraKanitCore
import SwiftUI

public enum AppTab: String, CaseIterable, Identifiable {
    case report
    case rooms
    case compare
    case settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .report: return "Tutanak"
        case .rooms: return "Odalar"
        case .compare: return "Karşılaştır"
        case .settings: return "Ayarlar"
        }
    }

    public var systemImage: String {
        switch self {
        case .report: return "doc.text"
        case .rooms: return "house"
        case .compare: return "camera.viewfinder"
        case .settings: return "gearshape"
        }
    }
}

public struct RootView: View {
    @Bindable var store: KiraKanitStore
    var purchaseManager: PurchaseManager
    var authManager: SupabaseAuthManager
    var uploadQueue: UploadQueueManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var scheme
    @SceneStorage("selectedTab") private var selectedTabRaw: String = AppTab.report.rawValue
    @State private var showOnboarding: Bool = false

    public init(
        store: KiraKanitStore,
        purchaseManager: PurchaseManager = PurchaseManager(),
        authManager: SupabaseAuthManager = SupabaseAuthManager(),
        uploadQueue: UploadQueueManager = UploadQueueManager()
    ) {
        self.store = store
        self.purchaseManager = purchaseManager
        self.authManager = authManager
        self.uploadQueue = uploadQueue
    }

    private var selectedTab: Binding<AppTab> {
        Binding(
            get: { AppTab(rawValue: selectedTabRaw) ?? .report },
            set: { selectedTabRaw = $0.rawValue }
        )
    }

    public var body: some View {
        Group {
            if !store.hasCompletedOnboarding {
                OnboardingView(store: store)
            } else if horizontalSizeClass == .regular {
                // iPhone Duo inner screen & iPad: 3-column adaptive layout matching Unfolded.dc.html
                NavigationSplitView {
                    List(AppTab.allCases, selection: Binding<AppTab?>(
                        get: { selectedTab.wrappedValue },
                        set: { if let v = $0 { selectedTab.wrappedValue = v } }
                    )) { tab in
                        Label(tab.title, systemImage: tab.systemImage)
                            .tag(tab)
                    }
                    .navigationTitle("KiraKanıt")
                } content: {
                    centerColumn(for: selectedTab.wrappedValue)
                } detail: {
                    detailColumn(for: selectedTab.wrappedValue)
                }
                .navigationSplitViewStyle(.balanced)
            } else {
                // Compact iPhone / iPhone Duo outer screen: native Liquid Glass TabView
                TabView(selection: selectedTab) {
                    Tab(AppTab.report.title, systemImage: AppTab.report.systemImage, value: AppTab.report) {
                        NavigationStack {
                            ReportOverviewView(
                                store: store,
                                purchaseManager: purchaseManager,
                                authManager: authManager,
                                uploadQueue: uploadQueue,
                                onSelectRoom: { room in
                                    store.selectedRoomId = room.id
                                }
                            )
                        }
                    }
                    Tab(AppTab.rooms.title, systemImage: AppTab.rooms.systemImage, value: AppTab.rooms) {
                        NavigationStack {
                            RoomsDirectoryView(store: store)
                        }
                    }
                    Tab(AppTab.compare.title, systemImage: AppTab.compare.systemImage, value: AppTab.compare) {
                        NavigationStack {
                            ComparisonPaneView(store: store)
                        }
                    }
                    Tab(AppTab.settings.title, systemImage: AppTab.settings.systemImage, value: AppTab.settings) {
                        NavigationStack {
                            SettingsView(
                                store: store,
                                purchaseManager: purchaseManager,
                                authManager: authManager,
                                uploadQueue: uploadQueue
                            )
                        }
                    }
                }
                .tint(KiraKanitTokens.Colors.primary(for: scheme))
            }
        }
        .sheet(isPresented: $showOnboarding) {
            OnboardingView(store: store)
        }
    }

    @ViewBuilder
    private func centerColumn(for tab: AppTab) -> some View {
        switch tab {
        case .report:
            ReportOverviewView(
                store: store,
                purchaseManager: purchaseManager,
                authManager: authManager,
                uploadQueue: uploadQueue,
                onSelectRoom: { room in
                    store.selectedRoomId = room.id
                }
            )
        case .rooms:
            RoomsDirectoryView(store: store)
        case .compare:
            RoomsDirectoryView(store: store)
        case .settings:
            SettingsView(
                store: store,
                purchaseManager: purchaseManager,
                authManager: authManager,
                uploadQueue: uploadQueue
            )
        }
    }

    @ViewBuilder
    private func detailColumn(for tab: AppTab) -> some View {
        switch tab {
        case .report, .compare, .rooms:
            ComparisonPaneView(store: store)
        case .settings:
            PrivacyLegalSummaryPane()
        }
    }
}
