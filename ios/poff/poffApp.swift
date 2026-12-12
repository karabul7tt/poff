import SwiftUI

@main
struct poffApp: App {
    @StateObject private var store = PoffStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
