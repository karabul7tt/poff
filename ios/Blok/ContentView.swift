import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: BlokStore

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
            .tint(.white)

            if let toast = store.toastMessage {
                Text(toast)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white, in: Capsule())
                    .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: store.toastMessage)
        .preferredColorScheme(.dark)
    }
}
