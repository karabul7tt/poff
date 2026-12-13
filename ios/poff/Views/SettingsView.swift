import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: PoffStore
    @State private var showProvisioningSheet = false

    var body: some View {
        NavigationStack {
            List {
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

                Section("Görünüm") {
                    Picker("Tema", selection: Binding(
                        get: { store.theme },
                        set: { store.setTheme($0) }
                    )) {
                        ForEach(PoffTheme.allCases) { theme in
                            Text(theme.label).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                }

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
                    }

                    HStack {
                        Label("Acil Kilit Açma Hakkı", systemImage: "exclamationmark.shield")
                        Spacer()
                        Text("\(store.emergencyUnlocksRemaining) / 5")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button {
                        showProvisioningSheet = true
                    } label: {
                        Label("NFC Çip Kodlayıcı (Üretici Modu)", systemImage: "wrench.and.screwdriver.fill")
                    }
                } header: {
                    Text("Üretim Araçları")
                } footer: {
                    Text("Boş Anti-Metal NTAG215 çiplerine doğrudan iPhone'unla imzalı poff.com.tr/t/POFF-0001 kimliği yazabilirsin.")
                }
            }
            .navigationTitle("poff")
            .sheet(isPresented: $showProvisioningSheet) {
                NFCProvisioningSheet()
            }
        }
    }
}

private struct NFCProvisioningSheet: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.dismiss) private var dismiss

    @State private var serialNumber = "POFF-0001"
    @State private var writtenURI: String?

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

                Section {
                    Button {
                        store.nfcManager.startWriteProvisioning(serialNumber: serialNumber) { uri in
                            writtenURI = uri
                            incrementSerial()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Label("Boş NTAG215 Çipine Yaz", systemImage: "wave.3.right.circle.fill")
                                .font(.headline)
                            Spacer()
                        }
                    }
                }

                if let writtenURI {
                    Section("Son Başarılı Yazma") {
                        Text(writtenURI)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.green)
                    }
                }

                if let err = store.nfcManager.lastErrorMessage {
                    Section("Bilgi") {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
            }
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
