import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.scenePhase) private var scenePhase
    private let brandBlue = Color(red: 0.145, green: 0.388, blue: 0.922)

    var body: some View {
        ZStack(alignment: .top) {
            TabView {
                HomeView()
                    .tabItem {
                        Label("Odak", systemImage: "square.fill")
                    }

                ModesView()
                    .tabItem {
                        Label("Modlar", systemImage: "slider.horizontal.3")
                    }

                StatsView()
                    .tabItem {
                        Label("İstatistik", systemImage: "chart.bar.fill")
                    }

                SettingsView()
                    .tabItem {
                        Label("Cihaz", systemImage: "wave.3.right")
                    }
            }
            .tint(brandBlue)

            if let toast = store.toastMessage {
                Text(toast)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.88), in: Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: store.toastMessage)
        .preferredColorScheme(store.theme.colorScheme)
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
                .preferredColorScheme(store.theme.colorScheme)
        }
    }
}
