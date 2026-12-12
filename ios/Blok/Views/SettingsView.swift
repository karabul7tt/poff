import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: BlokStore
    @State private var showProvisioningSheet = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.05, green: 0.055, blue: 0.065)
                    .ignoresSafeArea()

                List {
                    Section("Fiziksel poff Cihazı") {
                        if let paired = store.pairedBlok {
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
                                store.unpairBlok()
                            }
                            .disabled(store.isLocked)
                        } else {
                            Button {
                                store.nfcManager.startReadScan(alertMessage: "Eşleştirmek için Blok'u iPhone'a yaklaştır") { payload in
                                    store.pairBlok(serialNumber: payload.serialNumber)
                                }
                            } label: {
                                Label("Blok Cihazı Eşleştir (NFC)", systemImage: "wave.3.right")
                            }

                            #if targetEnvironment(simulator)
                            Button {
                                store.pairBlok(serialNumber: "POFF-0001")
                            } label: {
                                Label("Simülatör Demo poff Eşleştir", systemImage: "cpu")
                            }
                            #endif
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.05))

                    Section("Sistem İzinleri") {
                        HStack {
                            Label("Ekran Süresi API", systemImage: "hourglass")
                            Spacer()
                            Text(store.screenTimeManager.authorizationState.displayLabel)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Button("Ekran Süresi İznini İste / Yenile") {
                            Task { await store.screenTimeManager.requestAuthorization() }
                        }

                        HStack {
                            Label("Acil Kilit Açma Hakkı", systemImage: "exclamationmark.shield")
                            Spacer()
                            Text("\(store.emergencyUnlocksRemaining) / 5")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.05))

                    Section {
                        Button {
                            showProvisioningSheet = true
                        } label: {
                            Label("NFC Çip Kodlayıcı (Üretici Modu)", systemImage: "wrench.and.screwdriver.fill")
                        }
                    } header: {
                        Text("Üretim Araçları")
                    } footer: {
                        Text("Ürettiğin boş Anti-Metal NTAG215 çiplerine doğrudan iPhone'unla imzalı Blok seri numarası yazabilirsin.")
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("poff Ayarları")
            .sheet(isPresented: $showProvisioningSheet) {
                NFCProvisioningSheet()
            }
        }
    }
}

// MARK: - Üretici Modu: Boş NTAG215 Çipine İmzalı Blok Kimliği Yazma
private struct NFCProvisioningSheet: View {
    @EnvironmentObject private var store: BlokStore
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

                    let previewURI = BlokCrypto.makeSignedURI(serialNumber: serialNumber)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Çipe Yazılacak İmzalı Paket")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(previewURI)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.white)
                    }
                } header: {
                    Text("Yeni Blok Seri Numarası")
                } footer: {
                    Text("Bu imzalı NDEF URI kaydı sadece Blok uygulaması tarafından doğrulanır. Standart boş etiketler kabul edilmez.")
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
