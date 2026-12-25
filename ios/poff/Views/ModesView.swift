import SwiftUI

#if canImport(FamilyControls)
import FamilyControls
#endif

struct ModesView: View {
    @EnvironmentObject private var store: PoffStore
    @State private var showAddMode = false
    @State private var pickingModeID: UUID?
    @State private var showNativePicker = false
    @State private var editingScheduleMode: FocusMode?

    private var theme: PoffColorway { store.selectedColorway }

    #if canImport(FamilyControls)
    private var modePickerBinding: Binding<FamilyActivitySelection> {
        Binding(
            get: {
                guard let id = pickingModeID else { return FamilyActivitySelection() }
                return store.screenTimeManager.selection(for: id)
            },
            set: { newValue in
                if let id = pickingModeID {
                    store.screenTimeManager.setSelection(newValue, for: id)
                }
            }
        )
    }
    #endif

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.modes) { mode in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                Image(systemName: mode.symbolName)
                                    .font(.title3)
                                    .foregroundStyle(theme.accentColor)
                                    .frame(width: 40, height: 40)
                                    .background(theme.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(mode.name)
                                            .font(.headline)
                                        if mode.id == store.selectedModeID {
                                            Text("AKTİF")
                                                .font(.system(size: 10, weight: .bold))
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2)
                                                .background(theme.accentColor, in: Capsule())
                                                .foregroundStyle(theme.accentForeground)
                                        }
                                    }
                                    Text(store.screenTimeManager.selectionSummaryText(for: mode.id))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                            }

                            HStack(spacing: 8) {
                                Button {
                                    openNativePicker(for: mode)
                                } label: {
                                    Label("Uygulamaları Seç", systemImage: "apps.iphone")
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 7)
                                        .background(theme.chipBackground, in: Capsule())
                                }
                                .buttonStyle(.plain)
                                .disabled(store.isLocked)

                                Button {
                                    editingScheduleMode = mode
                                } label: {
                                    let schedLabel = (mode.schedule?.isEnabled == true)
                                        ? (mode.schedule?.formattedRange ?? "Program")
                                        : "Program Ekle"
                                    Label(schedLabel, systemImage: "clock")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(mode.schedule?.isEnabled == true ? theme.accentColor : .primary)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 7)
                                        .background(theme.chipBackground, in: Capsule())
                                }
                                .buttonStyle(.plain)

                                Spacer()
                            }
                        }
                        .padding(.vertical, 6)
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            store.deleteMode(store.modes[index])
                        }
                    }
                } header: {
                    Text("Modların & Otomatik Programlar")
                } footer: {
                    Text("Her mod için telefonundaki gerçek uygulamalardan kendi listeni seçebilirsin.")
                }
                .listRowBackground(theme.cardBackground)
            }
            .scrollContentBackground(.hidden)
            .background(theme.canvasBackground.ignoresSafeArea())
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
            #if canImport(FamilyControls)
            .familyActivityPicker(isPresented: $showNativePicker, selection: modePickerBinding)
            #endif
            .sheet(isPresented: $showAddMode) {
                AddModeSheet()
            }
            .sheet(item: $editingScheduleMode) { mode in
                ScheduleEditorSheet(mode: mode)
                    .presentationDetents([.height(430)])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private func openNativePicker(for mode: FocusMode) {
        if store.screenTimeManager.isRunningOnSimulator {
            store.showToast("Gerçek uygulama seçici fiziksel iPhone'da açılır.")
            return
        }
        Task {
            let granted = await store.screenTimeManager.requestAuthorizationIfNeeded()
            if !granted { return }
            await MainActor.run {
                pickingModeID = mode.id
                showNativePicker = true
            }
        }
    }
}

private struct ScheduleEditorSheet: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.dismiss) private var dismiss
    let mode: FocusMode

    @State private var enabled = false
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var selectedDays: Set<Int> = [1, 2, 3, 4, 5]

    private var theme: PoffColorway { store.selectedColorway }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Hatırlatma Programını Aç", isOn: $enabled)
                        .tint(theme.accentColor)
                } footer: {
                    Text("Saati geldiğinde iPhone'una \"\(mode.name) zamanı — telefonunu poff'la!\" bildirimi gönderilir.")
                }
                .listRowBackground(theme.cardBackground)

                if enabled {
                    Section("Saat Aralığı") {
                        DatePicker("Başlangıç", selection: $startDate, displayedComponents: .hourAndMinute)
                        DatePicker("Bitiş", selection: $endDate, displayedComponents: .hourAndMinute)
                    }
                    .listRowBackground(theme.cardBackground)

                    Section("Günler") {
                        HStack(spacing: 6) {
                            ForEach(FocusSchedule.weekdayLabels, id: \.0) { dayNum, label in
                                let active = selectedDays.contains(dayNum)
                                Button {
                                    if active { selectedDays.remove(dayNum) } else { selectedDays.insert(dayNum) }
                                } label: {
                                    Text(label)
                                        .font(.caption.weight(.bold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(active ? theme.accentColor : theme.chipBackground, in: RoundedRectangle(cornerRadius: 9))
                                        .foregroundStyle(active ? theme.accentForeground : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(theme.cardBackground)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.canvasBackground.ignoresSafeArea())
            .navigationTitle("\(mode.name) Programı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kaydet") {
                        let s = Calendar.current.dateComponents([.hour, .minute], from: startDate)
                        let e = Calendar.current.dateComponents([.hour, .minute], from: endDate)
                        store.updateSchedule(
                            for: mode.id,
                            schedule: FocusSchedule(
                                isEnabled: enabled,
                                startHour: s.hour ?? 22,
                                startMinute: s.minute ?? 30,
                                endHour: e.hour ?? 7,
                                endMinute: e.minute ?? 30,
                                weekdays: Array(selectedDays).sorted()
                            )
                        )
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                let sched = mode.schedule ?? FocusSchedule()
                enabled = sched.isEnabled
                selectedDays = Set(sched.weekdays)
                startDate = makeDate(h: sched.startHour, m: sched.startMinute)
                endDate = makeDate(h: sched.endHour, m: sched.endMinute)
            }
        }
    }

    private func makeDate(h: Int, m: Int) -> Date {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = h
        comps.minute = m
        return Calendar.current.date(from: comps) ?? Date()
    }
}

private struct AddModeSheet: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var symbol = "flame.fill"

    private var theme: PoffColorway { store.selectedColorway }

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
                .listRowBackground(theme.cardBackground)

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
                                        symbol == sym ? theme.accentColor : theme.chipBackground,
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .foregroundStyle(symbol == sym ? theme.accentForeground : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(theme.cardBackground)
            }
            .scrollContentBackground(.hidden)
            .background(theme.canvasBackground.ignoresSafeArea())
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
                            description: description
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
