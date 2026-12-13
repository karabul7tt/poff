import SwiftUI

#if canImport(FamilyControls)
import FamilyControls
#endif

struct HomeView: View {
    @EnvironmentObject private var store: PoffStore
    @State private var showColorSheet = false
    @State private var showNativeAppPicker = false
    @State private var showEmergencySheet = false

    private let brandBlue = Color(red: 0.145, green: 0.388, blue: 0.922)

    #if canImport(FamilyControls)
    /// Seçili moda doğrudan bağlı uygulama seçimi — mod değişince her mod kendi listesini korur.
    private var currentModeSelectionBinding: Binding<FamilyActivitySelection> {
        let modeID = store.selectedModeID
        return Binding(
            get: { store.screenTimeManager.selection(for: modeID) },
            set: { newSelection in
                store.screenTimeManager.setSelection(newSelection, for: modeID)
            }
        )
    }
    #endif

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    headerBar
                    permissionStatusBanner
                    modePickerBar
                    centerHardwareHero
                    nativeBlockedAppsCard
                    strictModeRow
                    if store.isLocked {
                        emergencyUnlockBar
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 32)
            }
            .background(Color(.systemBackground).ignoresSafeArea())
            .onAppear {
                store.screenTimeManager.refreshAuthorizationStatus()
            }
            .onChange(of: store.shouldPromptAppSelection) { _, shouldOpen in
                if shouldOpen {
                    store.shouldPromptAppSelection = false
                    openRealAppPicker()
                }
            }
            #if canImport(FamilyControls)
            .familyActivityPicker(isPresented: $showNativeAppPicker, selection: currentModeSelectionBinding)
            #endif
            .sheet(isPresented: $showColorSheet) {
                ColorwayPickerSheet()
                    .presentationDetents([.height(380)])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showEmergencySheet) {
                EmergencyUnlockSheet()
                    .presentationDetents([.height(340)])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private func openRealAppPicker() {
        guard !store.isLocked else { return }
        if store.screenTimeManager.isRunningOnSimulator {
            store.showToast("Uygulama seçici gerçek iPhone'da açılır.")
            return
        }
        Task {
            store.screenTimeManager.refreshAuthorizationStatus()
            if !store.screenTimeManager.authorizationState.isAuthorized {
                let granted = await store.screenTimeManager.requestAuthorization()
                if !granted {
                    store.showToast("Uygulamalarını seçmek için Ekran Süresi izni gerekli.")
                    return
                }
            }
            await MainActor.run {
                showNativeAppPicker = true
            }
        }
    }

    // MARK: - Üst Bar
    private var headerBar: some View {
        HStack {
            PoffWordmarkView(fontSize: 26)
            Spacer()
            Button {
                showColorSheet = true
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(store.selectedColorway.bodyColor)
                        .overlay(Circle().stroke(Color.primary.opacity(0.25), lineWidth: 1))
                        .frame(width: 14, height: 14)
                    Text(store.selectedColorway.displayName)
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color(.secondarySystemBackground), in: Capsule())
            }
        }
    }

    // MARK: - Yalnızca Gerçek Cihazda İzin Eksikse Gösterilir
    @ViewBuilder
    private var permissionStatusBanner: some View {
        if store.screenTimeManager.authorizationState == .notDetermined ||
            store.screenTimeManager.authorizationState == .denied {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(brandBlue)
                    Text("Ekran Süresi İzni Gerekli")
                        .font(.subheadline.weight(.bold))
                }
                Text("Telefonundaki uygulamaları seçmek ve kilitlemek için Apple Ekran Süresi iznine ihtiyacımız var.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button {
                    Task { await store.screenTimeManager.requestAuthorization() }
                } label: {
                    Text("İzin Ver")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(brandBlue, in: Capsule())
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(brandBlue.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    // MARK: - Mod Seçici (Üstten seçince o modun uygulamaları gelir)
    private var modePickerBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.modes) { mode in
                    let isSelected = mode.id == store.selectedModeID
                    Button {
                        store.selectMode(mode)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: mode.symbolName)
                                .font(.caption.weight(.semibold))
                            Text(mode.name)
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(isSelected ? .white : .primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(
                            isSelected ? brandBlue : Color(.secondarySystemBackground),
                            in: Capsule()
                        )
                    }
                    .disabled(store.isLocked)
                    .opacity(store.isLocked && !isSelected ? 0.40 : 1)
                }
            }
        }
    }

    // MARK: - Merkez Pasif poff Bloğu (Üstüne basınca bir şey olmaz — sadece fiziksel cihaz tetikler)
    private var centerHardwareHero: some View {
        VStack(spacing: 16) {
            HStack(spacing: 7) {
                Circle()
                    .fill(store.isLocked ? (store.screenTimeManager.isSystemShieldVerified ? Color.green : brandBlue) : Color.secondary.opacity(0.45))
                    .frame(width: 8, height: 8)
                Text(store.isLocked ? "\(store.activeMode.name.uppercased()) • KİLİTLİ" : store.activeMode.name.uppercased())
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(store.isLocked ? (store.screenTimeManager.isSystemShieldVerified ? .green : brandBlue) : .secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Color(.secondarySystemBackground), in: Capsule())

            PoffHardwareView(
                colorway: store.selectedColorway,
                isLocked: store.isLocked,
                isScanning: store.nfcManager.isScanning,
                size: 204
            )
            .padding(.vertical, 4)

            if store.isLocked, let start = store.activeSessionStart {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let elapsed = max(0, context.date.timeIntervalSince(start))
                    VStack(spacing: 4) {
                        Text(formatTimer(elapsed))
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("Odak süresi işliyor")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                VStack(spacing: 4) {
                    Text(formatMinutes(store.todayFocusMinutes))
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("Bugün kazanılan odak süresi")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }

    // MARK: - Seçili Moda Özel Kilitlenecek Uygulamalar Kartı
    private var nativeBlockedAppsCard: some View {
        let mode = store.activeMode
        let summary = store.screenTimeManager.selectionSummaryText(for: mode.id)
        let hasAny = store.screenTimeManager.hasSelection(for: mode.id)

        return Button {
            openRealAppPicker()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(mode.name) • Uygulamalar")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.primary)
                        Text(summary)
                            .font(.caption)
                            .foregroundStyle(hasAny ? .secondary : brandBlue)
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        Text(store.isLocked ? "Kilitli" : (hasAny ? "Düzenle" : "Ekle"))
                            .font(.caption.weight(.bold))
                        if !store.isLocked {
                            Image(systemName: "plus")
                                .font(.caption2.weight(.bold))
                        }
                    }
                    .foregroundStyle(store.isLocked ? .secondary : brandBlue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        (store.isLocked ? Color.secondary : brandBlue).opacity(0.12),
                        in: Capsule()
                    )
                }

                #if canImport(FamilyControls)
                let sel = store.screenTimeManager.selection(for: mode.id)
                if !sel.applicationTokens.isEmpty || !sel.categoryTokens.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(sel.categoryTokens), id: \.self) { token in
                                Label(token)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(.tertiarySystemBackground), in: Capsule())
                            }
                            ForEach(Array(sel.applicationTokens), id: \.self) { token in
                                Label(token)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(.tertiarySystemBackground), in: Capsule())
                            }
                        }
                    }
                } else {
                    Text("Bu modda kilitlenecek uygulamaları telefonundan seçmek için dokun.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                #endif
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(store.isLocked)
    }

    private var strictModeRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.title3)
                .foregroundStyle(store.strictModeEnabled ? brandBlue : .secondary)
                .frame(width: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text("Katı Mod")
                    .font(.subheadline.weight(.semibold))
                Text("Kilitliyken uygulamayı silmeyi engeller")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { store.strictModeEnabled },
                set: { store.setStrictMode($0) }
            ))
            .labelsHidden()
            .tint(brandBlue)
            .disabled(store.isLocked)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var emergencyUnlockBar: some View {
        Button {
            showEmergencySheet = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.shield")
                    .font(.caption)
                Text("Acil Kilit Açma (\(store.emergencyUnlocksRemaining) hak kaldı)")
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(.secondary)
            .padding(.vertical, 4)
        }
    }

    private func formatTimer(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }

    private func formatMinutes(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        return h > 0 ? "\(h)s \(m)dk" : "\(m) dk"
    }
}

private struct ColorwayPickerSheet: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        VStack(spacing: 20) {
            Text("poff Rengini Seç")
                .font(.headline)
                .padding(.top, 18)

            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(PoffColorway.allCases) { color in
                    let isSelected = store.selectedColorway == color
                    Button {
                        store.selectColorway(color)
                    } label: {
                        VStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(color.bodyColor)
                                .frame(width: 56, height: 56)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(
                                            isSelected ? Color(red: 0.145, green: 0.388, blue: 0.922) : color.edgeColor,
                                            lineWidth: isSelected ? 3 : 1.2
                                        )
                                }
                            Text(color.displayName)
                                .font(.caption.weight(isSelected ? .bold : .regular))
                                .foregroundStyle(isSelected ? .primary : .secondary)
                        }
                    }
                }
            }
            .padding(.horizontal, 24)

            Button("Tamam") { dismiss() }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color(red: 0.145, green: 0.388, blue: 0.922), in: Capsule())
                .padding(.horizontal, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct EmergencyUnlockSheet: View {
    @EnvironmentObject private var store: PoffStore
    @Environment(\.dismiss) private var dismiss

    @State private var holdProgress: CGFloat = 0
    @State private var isHolding = false
    @State private var holdTask: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 32))
                .foregroundStyle(.orange)
                .padding(.top, 16)

            Text("Acil Kilit Açma")
                .font(.title3.weight(.bold))

            Text("poff'unu yanında taşımıyorsan kilidi buradan açabilirsin. Kalan acil hakkın: \(store.emergencyUnlocksRemaining)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color(.secondarySystemBackground))
                    .frame(height: 54)

                GeometryReader { geo in
                    Capsule()
                        .fill(Color.orange)
                        .frame(width: geo.size.width * holdProgress, height: 54)
                }
                .frame(height: 54)

                Text(isHolding ? "Basılı tut..." : "Açmak için 3 saniye basılı tut")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !isHolding, store.emergencyUnlocksRemaining > 0 else { return }
                        startHold()
                    }
                    .onEnded { _ in cancelHold() }
            )

            Button("Vazgeç") { dismiss() }
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func startHold() {
        isHolding = true
        holdProgress = 0
        holdTask = Task { @MainActor in
            for step in 1...30 {
                try? await Task.sleep(for: .milliseconds(100))
                if Task.isCancelled { return }
                withAnimation(.linear(duration: 0.1)) {
                    holdProgress = CGFloat(step) / 30.0
                }
            }
            store.unlock(via: .emergency)
            dismiss()
        }
    }

    private func cancelHold() {
        holdTask?.cancel()
        holdTask = nil
        isHolding = false
        withAnimation(.easeOut(duration: 0.2)) {
            holdProgress = 0
        }
    }
}
