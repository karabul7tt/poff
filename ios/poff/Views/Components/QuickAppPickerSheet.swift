import SwiftUI

#if canImport(FamilyControls)
import FamilyControls
#endif

/// Brick tarzı hızlı, kategorili uygulama seçici (1 tıkla tüm Sosyal Medya / Video kapatma + Apple Ekran Süresi seçici).
struct QuickAppPickerSheet: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.dismiss) private var dismiss

    let mode: FocusMode

    @State private var selectedApps: Set<String> = []
    @State private var showNativePicker = false

    #if canImport(FamilyControls)
    @State private var nativeSelection = FamilyActivitySelection()
    #endif

    private let brandBlue = Color(red: 0.145, green: 0.388, blue: 0.922)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    #if !targetEnvironment(simulator) && canImport(FamilyControls)
                    Button {
                        showNativePicker = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "apps.iphone")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(brandBlue, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text("iPhone Uygulamalarını Seç")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.primary)
                                let total = nativeSelection.applicationTokens.count + nativeSelection.categoryTokens.count
                                Text(total > 0 ? "\(total) uygulama / kategori seçili" : "Apple Ekran Süresi listesini aç")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(14)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .familyActivityPicker(isPresented: $showNativePicker, selection: $nativeSelection)
                    .onChange(of: nativeSelection) { _, newValue in
                        store.screenTimeManager.setSelection(newValue, for: mode.id)
                    }
                    #endif

                    // Kategorili Tek Tık Seçici
                    ForEach(AppPresetCategory.all) { category in
                        categoryCard(category)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .background(Color(.systemBackground))
            .navigationTitle("\(mode.name) — Uygulamalar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Tamam") { dismiss() }
                        .fontWeight(.bold)
                }
            }
            .onAppear {
                selectedApps = Set(mode.previewAppNames)
                #if canImport(FamilyControls)
                nativeSelection = store.screenTimeManager.selection(for: mode.id)
                #endif
            }
        }
    }

    private func categoryCard(_ category: AppPresetCategory) -> some View {
        let allNames = Set(category.apps.map(\.name))
        let allSelected = allNames.isSubset(of: selectedApps)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(category.title, systemImage: category.icon)
                    .font(.subheadline.weight(.bold))
                Spacer()
                Button(allSelected ? "Kaldır" : "Tümünü Seç") {
                    if allSelected {
                        selectedApps.subtract(allNames)
                    } else {
                        selectedApps.formUnion(allNames)
                    }
                    persistSelection()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(brandBlue)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(category.apps) { app in
                    let isOn = selectedApps.contains(app.name)
                    Button {
                        if isOn {
                            selectedApps.remove(app.name)
                        } else {
                            selectedApps.insert(app.name)
                        }
                        persistSelection()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: app.symbol)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(isOn ? .white : app.tint)
                                .frame(width: 30, height: 30)
                                .background(
                                    isOn ? brandBlue : app.tint.opacity(0.14),
                                    in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                                )

                            Text(app.name)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)

                            Spacer()

                            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                .font(.body)
                                .foregroundStyle(isOn ? brandBlue : Color.secondary.opacity(0.4))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(
                            isOn ? brandBlue.opacity(0.10) : Color(.tertiarySystemBackground),
                            in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .stroke(isOn ? brandBlue.opacity(0.55) : Color.clear, lineWidth: 1.2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func persistSelection() {
        store.updatePreviewApps(for: mode.id, apps: Array(selectedApps).sorted())
    }
}
