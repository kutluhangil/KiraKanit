import SwiftUI

@main
struct KiraKanitApp: App {
    @State private var store: KiraKanitStore
    @State private var purchaseManager = PurchaseManager()
    @State private var authManager = CloudAuthManager()
    @State private var uploadQueue = UploadQueueManager(stateURL: KiraKanitStore.defaultUploadQueueURL())

    init() {
        let isUITestDemo = ProcessInfo.processInfo.arguments.contains("--ui-testing-demo")
        let isUITestEmpty = ProcessInfo.processInfo.arguments.contains("--ui-testing-empty")
        let storageURL: URL? = isUITestDemo || isUITestEmpty ? nil : KiraKanitStore.defaultStorageURL()
        Self.useBrandFontInNavigationBars()
        _store = State(initialValue: KiraKanitStore(storageURL: storageURL, loadDemoIfEmpty: isUITestDemo))
    }

    private static func useBrandFontInNavigationBars() {
        guard let title = UIFont(name: "RedHatDisplay-Bold", size: 17) else { return }
        UINavigationBar.appearance().titleTextAttributes = [.font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: title)]
    }

    var body: some Scene {
        WindowGroup {
            RootView(services: AppServices(store: store, purchases: purchaseManager, auth: authManager, uploads: uploadQueue))
        }
    }
}
