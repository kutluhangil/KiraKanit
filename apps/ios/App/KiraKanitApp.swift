import SwiftUI

@main
struct KiraKanitApp: App {
    @State private var store = KiraKanitStore(storageURL: KiraKanitStore.defaultStorageURL())

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
        }
    }
}
