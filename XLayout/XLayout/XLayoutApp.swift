import SwiftUI

@main
struct XLayoutApp: App {
    @StateObject private var layoutStore = LayoutStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(layoutStore)
        }
    }
}
