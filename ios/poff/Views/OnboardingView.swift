import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var store: PoffStore

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            PoffHardwareView(
                colorway: store.selectedColorway,
                isLocked: false,
                isScanning: false,
                size: 148
            )

            VStack(spacing: 10) {
                PoffWordmarkView(fontSize: 34)
                Text("Dokun. Zamanını geri al.")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 16) {
                featureRow(num: "1", title: "Uygulamaları seç", subtitle: "Sadece dikkatini dağıtan uygulamaları işaretle.")
                featureRow(num: "2", title: "poff'a dokundur", subtitle: "Seçili uygulamalar sistem düzeyinde anında kilitlenir.")
                featureRow(num: "3", title: "Açmak için ayağa kalk", subtitle: "Tekrar erişmek için bloğun yanına gidip dokundur.")
            }
            .padding(.horizontal, 24)

            Spacer()

            VStack(spacing: 12) {
                Button {
                    Task {
                        await store.screenTimeManager.requestAuthorization()
                        store.completeOnboarding()
                    }
                } label: {
                    Text("Ekran Süresi İzni Ver & Başla")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color(red: 0.145, green: 0.388, blue: 0.922), in: Capsule())
                }

                Button("Şimdilik Geç") {
                    store.completeOnboarding()
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }

    private func featureRow(num: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(num)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color(red: 0.145, green: 0.388, blue: 0.922))
                .frame(width: 28, height: 28)
                .background(Color(red: 0.145, green: 0.388, blue: 0.922).opacity(0.14), in: Circle())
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
