import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var store: PoffStore
    @State private var isRequesting = false

    private let brandBlue = Color(red: 0.145, green: 0.388, blue: 0.922)

    var body: some View {
        VStack(spacing: 26) {
            Spacer()

            PoffHardwareView(
                colorway: store.selectedColorway,
                isLocked: false,
                isScanning: false,
                size: 146
            )

            VStack(spacing: 8) {
                PoffWordmarkView(fontSize: 34)
                Text("Dokun. Zamanını geri al.")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 14) {
                permissionRow(
                    icon: "hourglass",
                    title: "Apple Ekran Süresi",
                    subtitle: "Telefonundaki uygulamaları seçebilmen ve gerçekten kilitleyebilmen için."
                )
                permissionRow(
                    icon: "bell.badge.fill",
                    title: "Bildirimler",
                    subtitle: "Programladığın saat geldiğinde \"telefonunu poff'la\" hatırlatması için."
                )
                permissionRow(
                    icon: "wave.3.right",
                    title: "Fiziksel poff NFC",
                    subtitle: "Kurulum gerekmez — telefonunu bloğa yaklaştırdığında otomatik çalışır."
                )
            }
            .padding(.horizontal, 24)

            Spacer()

            VStack(spacing: 12) {
                Button {
                    guard !isRequesting else { return }
                    isRequesting = true
                    Task {
                        await store.requestAllInitialPermissions()
                        await MainActor.run {
                            isRequesting = false
                            store.completeOnboarding()
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if isRequesting {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isRequesting ? "İzinler İsteniyor..." : "İzinleri Ver ve Başla")
                            .font(.headline)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(brandBlue, in: Capsule())
                }
                .disabled(isRequesting)

                Text("Onay verdiğin izinler bir daha sorulmaz.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }

    private func permissionRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(brandBlue)
                .frame(width: 32, height: 32)
                .background(brandBlue.opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
