import SwiftUI

@main
struct KiraKanitApp: App {
    @State private var store = KiraKanitStore(storageURL: KiraKanitStore.defaultStorageURL())
    @State private var purchaseManager = PurchaseManager()
    @State private var authManager = SupabaseAuthManager()
    @State private var uploadQueue = UploadQueueManager(stateURL: KiraKanitStore.defaultUploadQueueURL())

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
