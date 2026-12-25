import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: PoffStore
    #if DEBUG
    @State private var showProvisioningSheet = false
    #endif

    private var theme: PoffColorway { store.selectedColorway }

    var body: some View {
        NavigationStack {
            List {
                // MARK: - Fiziksel poff Cihazı
                Section("Fiziksel poff Cihazı") {
                    if let paired = store.pairedPoff {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(paired.nickname)
                                    .font(.headline)
                                Text("Seri No: \(paired.serialNumber)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("Eşleşti")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.green)
                        }

                        Button("Eşleştirmeyi Kaldır", role: .destructive) {
                            store.unpairPoff()
                        }
                        .disabled(store.isLocked)
                    } else {
                        Button {
                            store.nfcManager.startReadScan(alertMessage: "Eşleştirmek için poff'u iPhone'a yaklaştır") { payload in
                                store.pairPoff(serialNumber: payload.serialNumber)
                            }
                        } label: {
                            Label("poff Cihazı Eşleştir (NFC)", systemImage: "wave.3.right")
                                .foregroundStyle(theme.accentColor)
                        }

                        #if DEBUG && targetEnvironment(simulator)
                        Button {
                            store.pairPoff(serialNumber: "POFF-0001")
                        } label: {
                            Label("Simülatör: Demo poff Eşleştir", systemImage: "cpu")
                        }
                        Button {
                            store.simulateTapToggle()
                        } label: {
                            Label(store.isLocked ? "Simülatör: NFC Açma Simüle Et" : "Simülatör: NFC Kilit Simüle Et", systemImage: "wave.3.right")
                        }
                        #endif
                    }
                }
                .listRowBackground(theme.cardBackground)

                // MARK: - Güvenlik & Kilit (Brick tarzı: Katı Mod + Acil Kilit Açma Ayarlar içinde)
                Section {
                    Toggle(isOn: Binding(
                        get: { store.strictModeEnabled },
                        set: { store.setStrictMode($0) }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Label("Katı Mod", systemImage: "shield.lefthalf.filled")
                                .font(.subheadline.weight(.semibold))
                            Text("Kilitliyken uygulamayı silmeyi engeller")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(theme.accentColor)
                    .disabled(store.isLocked)

                    HStack {
                        Label("Acil Kilit Açma Hakkı", systemImage: "exclamationmark.shield")
                        Spacer()
                        Text("\(store.emergencyUnlocksRemaining) / 5")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Güvenlik & Kilit")
                } footer: {
                    Text("Katı Mod açıkken odak oturumu boyunca cihazından poff uygulamasını silerek kilidi aşamazsın.")
                }
                .listRowBackground(theme.cardBackground)

                // MARK: - poff Rengi & Tam Tema Seçici
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(PoffColorway.allCases) { color in
                                let isSelected = store.selectedColorway == color
                                Button {
                                    withAnimation(.easeInOut(duration: 0.25)) {
                                        store.selectColorway(color)
                                    }
                                } label: {
                                    VStack(spacing: 6) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(color.bodyColor)
                                                .frame(width: 44, height: 44)
                                                .overlay {
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .stroke(
                                                            isSelected ? color.accentColor : color.edgeColor,
                                                            lineWidth: isSelected ? 2.8 : 1
                                                        )
                                                }
                                            if isSelected {
                                                Image(systemName: "checkmark")
                                                    .font(.caption2.weight(.bold))
                                                    .foregroundStyle(color.isLightSurface ? .black : .white)
                                            }
                                        }
                                        Text(color.displayName)
                                            .font(.caption2.weight(isSelected ? .bold : .regular))
                                            .foregroundStyle(isSelected ? .primary : .secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                } header: {
                    Text("poff Rengi & Uygulama Teması")
                } footer: {
                    Text("Seçtiğin poff rengi arka planı, butonları ve tüm uygulama temasını otomatik olarak uyarlar.")
                }
                .listRowBackground(theme.cardBackground)

                // MARK: - Sistem İzinleri
                Section("Sistem İzinleri") {
                    HStack {
                        Label("Ekran Süresi", systemImage: "hourglass")
                        Spacer()
                        Text(store.screenTimeManager.authorizationState.displayLabel)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(store.screenTimeManager.authorizationState.isAuthorized ? .green : .secondary)
                    }

                    if !store.screenTimeManager.authorizationState.isAuthorized && !store.screenTimeManager.isRunningOnSimulator {
                        Button("Ekran Süresi İzni Ver") {
                            Task { _ = await store.screenTimeManager.requestAuthorizationIfNeeded() }
                        }
                        .foregroundStyle(theme.accentColor)
                    }

                    HStack {
                        Label("Bildirimler", systemImage: "bell.fill")
                        Spacer()
                        Text(store.notificationsAuthorized ? "Onaylı" : "Kapalı")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(store.notificationsAuthorized ? .green : .secondary)
                    }

                    if !store.notificationsAuthorized {
                        Button("Bildirim İzni Ver") {
                            Task {
                                let ok = await NotificationManager.shared.requestAuthorizationIfNeeded()
                                await MainActor.run { store.notificationsAuthorized = ok }
                            }
                        }
                        .foregroundStyle(theme.accentColor)
                    }
                }
                .listRowBackground(theme.cardBackground)

                #if DEBUG
                // MARK: - Üretim Araçları (Sadece geliştirici Debug derlemesinde görünür — App Store Release sürümünde tamamen gizlenir)
                Section {
                    Button {
                        showProvisioningSheet = true
                    } label: {
                        Label("NFC Çip Kodlayıcı (Üretici Modu)", systemImage: "wrench.and.screwdriver.fill")
                            .foregroundStyle(theme.accentColor)
                    }
                } header: {
                    Text("Üretim Araçları (Sadece Geliştirici)")
                } footer: {
                    Text("Bu bölüm yalnızca Xcode Debug sürümünde görünür. App Store sürümünde müşterilere gizlidir.")
                }
                .listRowBackground(theme.cardBackground)
                #endif
            }
            .scrollContentBackground(.hidden)
            .background(theme.canvasBackground.ignoresSafeArea())
            .navigationTitle("Ayarlar")
            #if DEBUG
            .sheet(isPresented: $showProvisioningSheet) {
                NFCProvisioningSheet()
            }
            #endif
        }
    }
}

#if DEBUG
private struct NFCProvisioningSheet: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.dismiss) private var dismiss

    @State private var serialNumber = "POFF-0001"
    @State private var writtenURI: String?

    private var theme: PoffColorway { store.selectedColorway }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Seri Numarası", text: $serialNumber)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()

                    let previewURI = PoffCrypto.makeSignedURI(serialNumber: serialNumber)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Çipe Yazılacak İmzalı URL")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(previewURI)
                            .font(.system(.caption, design: .monospaced))
                    }
                } header: {
                    Text("Yeni poff Seri Numarası")
                } footer: {
                    Text("Uygulama yüklü olmayan bir iPhone bu çipe dokunursa doğrudan poff.com.tr açılır; poff uygulaması yüklüyse imzayı doğrulayıp kilidi çalıştırır.")
                }
                .listRowBackground(theme.cardBackground)

                Section {
                    Button {
                        store.nfcManager.startWriteProvisioning(serialNumber: serialNumber) { uri in
                            writtenURI = uri
                            incrementSerial()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Label("Boş NFC Çipine Yaz", systemImage: "wave.3.right.circle.fill")
                                .font(.headline)
                                .foregroundStyle(theme.accentColor)
                            Spacer()
                        }
                    }
                }
                .listRowBackground(theme.cardBackground)

                if let writtenURI {
                    Section("Son Başarılı Yazma") {
                        Text(writtenURI)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.green)
                    }
                    .listRowBackground(theme.cardBackground)
                }

                if let err = store.nfcManager.lastErrorMessage {
                    Section("Bilgi") {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    .listRowBackground(theme.cardBackground)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.canvasBackground.ignoresSafeArea())
            .navigationTitle("Üretici Modu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }

    private func incrementSerial() {
        let parts = serialNumber.split(separator: "-")
        if parts.count == 2, let num = Int(parts[1]) {
            serialNumber = String(format: "%@-%04d", String(parts[0]), num + 1)
        }
    }
}
#endif
