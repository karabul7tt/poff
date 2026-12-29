import SwiftUI
import AppIntents

@main
struct poffApp: App {
    @StateObject private var store = PoffStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .onOpenURL { url in
                    store.handleIncomingURL(url)
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    if let url = activity.webpageURL {
                        store.handleIncomingURL(url)
                    }
                }
        }
    }
}

struct TogglePoffLockIntent: AppIntent {
    static var title: LocalizedStringResource = "poff Kilidini Aç / Kapat"
    static var description = IntentDescription("Fiziksel poff bloğuna dokunduğunda uygulamayı açıp odak kilidini anında başlatır veya kaldırır.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        PoffStore.shared.toggleFromAutomation()
        return .result()
    }
}

struct PoffShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TogglePoffLockIntent(),
            phrases: [
                "\(.applicationName) kilidini değiştir",
                "\(.applicationName) odak başlat"
            ],
            shortTitle: "poff Kilidini Aç / Kapat",
            systemImageName: "lock.shield.fill"
        )
    }
}
