import SwiftUI

#if canImport(FamilyControls)
import FamilyControls
#endif

struct ModesView: View {
    @EnvironmentObject private var store: PoffStore
    @State private var showAddMode = false
    @State private var editingMode: FocusMode?

    private let brandBlue = Color(red: 0.145, green: 0.388, blue: 0.922)

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.modes) { mode in
                        Button {
                            editingMode = mode
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: mode.symbolName)
                                    .font(.title3)
                                    .foregroundStyle(brandBlue)
                                    .frame(width: 42, height: 42)
                                    .background(brandBlue.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Text(mode.name)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        if mode.id == store.selectedModeID {
                                            Text("AKTİF")
                                                .font(.system(size: 10, weight: .bold))
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2)
                                                .background(brandBlue, in: Capsule())
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    Text(mode.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)

                                    HStack(spacing: 8) {
                                        let count = store.screenTimeManager.selectedCountSummary(
                                            for: mode.id,
                                            fallbackCount: mode.previewAppNames.count
                                        )
                                        Text("\(count) uygulama")
                                        if let sched = mode.schedule, sched.isEnabled {
                                            Text("• \(sched.formattedTime)")
                                                .foregroundStyle(brandBlue)
                                        }
                                    }
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            store.deleteMode(store.modes[index])
                        }
                    }
                } header: {
                    Text("Odak Modları")
                } footer: {
                    Text("Bir moda dokunarak kilitlenecek uygulamaları seçebilir veya hatırlatma saati ayarlayabilirsin.")
                }
            }
            .navigationTitle("Modlar")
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

private struct ModeAppConfigSheet: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.dismiss) private var dismiss
    let mode: FocusMode

    @State private var showNativePicker = false
    @State private var selectedPreviewApps: Set<String> = []
    @State private var scheduleEnabled = false
    @State private var scheduleDate = Date()

    #if canImport(FamilyControls)
    @State private var nativeSelection = FamilyActivitySelection()
    #endif

    var body: some View {
        NavigationStack {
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
                #endif

                Section("Günlük Hatırlatma / Zamanlama") {
                    Toggle("Zamanlayıcıyı Aç", isOn: $scheduleEnabled)
                    if scheduleEnabled {
                        DatePicker("Başlangıç Saati", selection: $scheduleDate, displayedComponents: .hourAndMinute)
                    }
                }
                .onChange(of: scheduleEnabled) { _, _ in saveSchedule() }
                .onChange(of: scheduleDate) { _, _ in saveSchedule() }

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
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(isOn ? Color(red: 0.145, green: 0.388, blue: 0.922) : .secondary)
                            }
                        }
                    }
                } header: {
                    Text("Hızlı Şablon / Simülatör Listesi")
                } footer: {
                    Text("Fiziksel iPhone'da Apple Ekran Süresi seçicisi doğrudan yüklü uygulamalarını kilitler.")
                }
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
                if let sched = mode.schedule {
                    scheduleEnabled = sched.isEnabled
                    var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                    comps.hour = sched.startHour
                    comps.minute = sched.startMinute
                    scheduleDate = Calendar.current.date(from: comps) ?? Date()
                }
                #if canImport(FamilyControls)
                nativeSelection = store.screenTimeManager.selection(for: mode.id)
                #endif
            }
        }
    }

    private func saveSchedule() {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: scheduleDate)
        store.updateSchedule(
            for: mode.id,
            schedule: FocusSchedule(
                isEnabled: scheduleEnabled,
                startHour: comps.hour ?? 22,
                startMinute: comps.minute ?? 0
            )
        )
    }
}

private struct AddModeSheet: View {
    @EnvironmentObject private var store: PoffStore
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
                                        symbol == sym ? Color(red: 0.145, green: 0.388, blue: 0.922) : Color(.secondarySystemBackground),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .foregroundStyle(symbol == sym ? .white : .primary)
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
