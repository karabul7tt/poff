import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.scenePhase) private var scenePhase

    private var theme: PoffColorway { store.selectedColorway }

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $store.selectedTab) {
                HomeView()
                    .tag(0)
                    .tabItem {
                        Label("Odak", systemImage: "square.fill")
                    }

                ModesView()
                    .tag(1)
                    .tabItem {
                        Label("Modlar", systemImage: "slider.horizontal.3")
                    }

                StatsView()
                    .tag(2)
                    .tabItem {
                        Label("İstatistik", systemImage: "chart.bar.fill")
                    }

                SettingsView()
                    .tag(3)
                    .tabItem {
                        Label("Ayarlar", systemImage: "gearshape.fill")
                    }
            }
            .tint(theme.accentColor)

            if let toast = store.toastMessage {
                Text(toast)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.accentForeground)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(theme.accentColor, in: Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: store.toastMessage)
        .animation(.easeInOut(duration: 0.28), value: store.selectedColorway)
        .preferredColorScheme(theme.preferredColorScheme)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await store.refreshPermissionsStatus() }
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { !store.hasCompletedOnboarding },
            set: { if !$0 { store.completeOnboarding() } }
        )) {
            OnboardingView()
                .preferredColorScheme(theme.preferredColorScheme)
        }
    }
}
