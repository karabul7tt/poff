import SwiftUI

@main
struct BlokApp: App {
    @StateObject private var store = BlokStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
