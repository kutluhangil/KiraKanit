import SwiftUI

@main
struct KiraKanitApp: App {
    @State private var store: KiraKanitStore
    @State private var purchaseManager = PurchaseManager()
    @State private var authManager = CloudAuthManager()
    @State private var uploadQueue = UploadQueueManager(stateURL: KiraKanitStore.defaultUploadQueueURL())

    init() {
        let isUITestDemo = ProcessInfo.processInfo.arguments.contains("--ui-testing-demo")
        let storageURL: URL? = isUITestDemo ? nil : KiraKanitStore.defaultStorageURL()
        _store = State(initialValue: KiraKanitStore(storageURL: storageURL, loadDemoIfEmpty: isUITestDemo))
    }

    var body: some Scene {
        WindowGroup {
            RootView(
                store: store,
                purchaseManager: purchaseManager,
                authManager: authManager,
                uploadQueue: uploadQueue
            )
        }
    }
}
