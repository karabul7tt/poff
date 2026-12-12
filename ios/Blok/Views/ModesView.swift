import SwiftUI

#if canImport(FamilyControls)
import FamilyControls
#endif

struct ModesView: View {
    @EnvironmentObject private var store: BlokStore
    @State private var showAddMode = false
    @State private var editingMode: FocusMode?

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.05, green: 0.055, blue: 0.065)
                    .ignoresSafeArea()

                List {
                    Section {
                        ForEach(store.modes) { mode in
                            Button {
                                editingMode = mode
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: mode.symbolName)
                                        .font(.title3)
                                        .foregroundStyle(.white)
                                        .frame(width: 42, height: 42)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Text(mode.name)
                                                .font(.headline)
                                                .foregroundStyle(.white)
                                            if mode.id == store.selectedModeID {
                                                Text("AKTİF")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(Color.white, in: Capsule())
                                                    .foregroundStyle(.black)
                                            }
                                        }
                                        Text(mode.description)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)

                                        let count = store.screenTimeManager.selectedCountSummary(
                                            for: mode.id,
                                            fallbackCount: mode.previewAppNames.count
                                        )
                                        Text("\(count) uygulama / kategori seçili")
                                            .font(.caption2)
                                            .foregroundStyle(.white.opacity(0.6))
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 6)
                            }
                            .listRowBackground(Color.white.opacity(0.05))
                        }
                        .onDelete { indexSet in
                            for index in indexSet {
                                store.deleteMode(store.modes[index])
                            }
                        }
                    } header: {
                        Text("Kayıtlı Modlar")
                    } footer: {
                        Text("Bir moda dokunarak kilitlenecek uygulamaları Apple Ekran Süresi seçicisiyle belirleyebilirsin.")
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Odak Modları")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddMode = true
                    } label: {
                        Image(systemName: "plus")
                            .fontWeight(.semibold)
                    }
                    .disabled(store.isLocked)
                }
            }
            .sheet(isPresented: $showAddMode) {
                AddModeSheet()
            }
            .sheet(item: $editingMode) { mode in
                ModeAppConfigSheet(mode: mode)
            }
        }
    }
}

// MARK: - Mod Uygulama Seçimi
private struct ModeAppConfigSheet: View {
    @EnvironmentObject private var store: BlokStore
    @Environment(\.dismiss) private var dismiss
    let mode: FocusMode

    @State private var showNativePicker = false
    @State private var selectedPreviewApps: Set<String> = []

    #if canImport(FamilyControls)
    @State private var nativeSelection = FamilyActivitySelection()
    #endif

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.06, green: 0.065, blue: 0.08).ignoresSafeArea()

                List {
                    #if !targetEnvironment(simulator) && canImport(FamilyControls)
                    Section("Apple Ekran Süresi Uygulamaları") {
                        Button {
                            showNativePicker = true
                        } label: {
                            HStack {
                                Label("Kilitlenecek Uygulamaları Seç", systemImage: "apps.iphone")
                                Spacer()
                                Text("\(nativeSelection.applicationTokens.count + nativeSelection.categoryTokens.count) seçili")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .familyActivityPicker(isPresented: $showNativePicker, selection: $nativeSelection)
                        .onChange(of: nativeSelection) { _, newValue in
                            store.screenTimeManager.setSelection(newValue, for: mode.id)
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.06))
                    #endif

                    Section {
                        ForEach(FocusMode.catalogPreviewApps, id: \.self) { appName in
                            let isOn = selectedPreviewApps.contains(appName)
                            Button {
                                if isOn {
                                    selectedPreviewApps.remove(appName)
                                } else {
                                    selectedPreviewApps.insert(appName)
                                }
                                store.updatePreviewApps(for: mode.id, apps: Array(selectedPreviewApps).sorted())
                            } label: {
                                HStack {
                                    Text(appName)
                                        .foregroundStyle(.white)
                                    Spacer()
                                    Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(isOn ? .white : .secondary)
                                }
                            }
                            .listRowBackground(Color.white.opacity(0.05))
                        }
                    } header: {
                        Text("Hızlı Şablon / Simülatör Listesi")
                    } footer: {
                        Text("Fiziksel iPhone'da yukarıdaki Apple Ekran Süresi seçicisi doğrudan yüklü uygulamalarını kilitler.")
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(mode.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Bitti") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                selectedPreviewApps = Set(mode.previewAppNames)
                #if canImport(FamilyControls)
                nativeSelection = store.screenTimeManager.selection(for: mode.id)
                #endif
            }
        }
    }
}

// MARK: - Yeni Mod Ekleme
private struct AddModeSheet: View {
    @EnvironmentObject private var store: BlokStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var symbol = "flame.fill"

    private let symbols = [
        "flame.fill", "book.fill", "laptopcomputer",
        "moon.stars.fill", "figure.run", "leaf.fill", "graduationcap.fill"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Mod Bilgileri") {
                    TextField("Mod adı (ör. YKS Kampı)", text: $name)
                    TextField("Kısa açıklama", text: $description)
                }

                Section("Simge") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 12) {
                        ForEach(symbols, id: \.self) { sym in
                            Button {
                                symbol = sym
                            } label: {
                                Image(systemName: sym)
                                    .font(.title3)
                                    .frame(width: 38, height: 38)
                                    .background(
                                        symbol == sym ? Color.white : Color.white.opacity(0.1),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .foregroundStyle(symbol == sym ? .black : .white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
            .navigationTitle("Yeni Odak Modu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kaydet") {
                        store.addMode(
                            name: name,
                            symbolName: symbol,
                            description: description,
                            previewApps: ["Instagram", "TikTok", "X"]
                        )
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
