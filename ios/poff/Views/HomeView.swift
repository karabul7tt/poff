import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: PoffStore
    @State private var showColorSheet = false
    @State private var showAppPicker = false
    @State private var showEmergencySheet = false

    private let brandBlue = Color(red: 0.145, green: 0.388, blue: 0.922)

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    headerBar
                    modePickerBar
                    centerHardwareHero
                    blockedAppsCard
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
            .sheet(isPresented: $showColorSheet) {
                ColorwayPickerSheet()
                    .presentationDetents([.height(380)])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showAppPicker) {
                QuickAppPickerSheet(mode: store.activeMode)
            }
            .sheet(isPresented: $showEmergencySheet) {
                EmergencyUnlockSheet()
                    .presentationDetents([.height(340)])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Üst Bar (Logo + Renk)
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

    // MARK: - Brick Stili Tek Dokunuş Mod Çubuğu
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

    // MARK: - Merkez Doğrudan Dokunmalı poff Bloğu (Ekstra Buton Yok!)
    private var centerHardwareHero: some View {
        VStack(spacing: 18) {
            HStack(spacing: 7) {
                Circle()
                    .fill(store.isLocked ? brandBlue : Color.secondary.opacity(0.45))
                    .frame(width: 8, height: 8)
                Text(store.isLocked ? "\(store.activeMode.name.uppercased()) • KİLİTLİ" : "HAZIR")
                    .font(.caption.weight(.bold))
                    .tracking(1.3)
                    .foregroundStyle(store.isLocked ? brandBlue : .secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Color(.secondarySystemBackground), in: Capsule())

            // Doğrudan dokun -> anında moda geç veya kilidi aç
            Button {
                store.handleDirectBlockTap()
            } label: {
                PoffHardwareView(
                    colorway: store.selectedColorway,
                    isLocked: store.isLocked,
                    isScanning: store.nfcManager.isScanning,
                    size: 204
                )
            }
            .buttonStyle(.plain)
            .padding(.vertical, 4)

            if store.isLocked, let start = store.activeSessionStart {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let elapsed = max(0, context.date.timeIntervalSince(start))
                    VStack(spacing: 4) {
                        Text(formatTimer(elapsed))
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("Açmak için bloğa tekrar dokun")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                VStack(spacing: 4) {
                    Text(formatMinutes(store.todayFocusMinutes))
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("Bugün kazanılan odak • Başlamak için bloğa dokun")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if let err = store.nfcManager.lastErrorMessage {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    // MARK: - Ana Ekrandan Tek Tıkla Uygulama Seçimi (Brick Tarzı)
    private var blockedAppsCard: some View {
        let mode = store.activeMode
        let apps = mode.previewAppNames
        let count = store.screenTimeManager.selectedCountSummary(for: mode.id, fallbackCount: apps.count)

        return Button {
            showAppPicker = true
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Kilitlenecek Uygulamalar")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.primary)
                        Text("\(count) uygulama seçili")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        Text(store.isLocked ? "Kilitli" : "Düzenle")
                            .font(.caption.weight(.bold))
                        if !store.isLocked {
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.bold))
                        }
                    }
                    .foregroundStyle(store.isLocked ? .secondary : brandBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        (store.isLocked ? Color.secondary : brandBlue).opacity(0.12),
                        in: Capsule()
                    )
                }

                // Seçili uygulamaların mini rozetleri
                if apps.isEmpty {
                    Text("Engellenecek uygulamaları seçmek için dokun")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(apps, id: \.self) { appName in
                                let item = AppPresetCategory.item(named: appName)
                                HStack(spacing: 6) {
                                    Image(systemName: item.symbol)
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(item.tint)
                                    Text(item.name)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.primary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(.tertiarySystemBackground), in: Capsule())
                            }
                        }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(store.isLocked)
    }

    // MARK: - Brick Katı Mod (Strict Mode)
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
