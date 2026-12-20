import SwiftUI

@main
struct SeewoCloudClassApp: App {
    @StateObject private var store = AppStore()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Theme.primary)
        }
    }
}
