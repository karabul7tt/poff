import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: PoffStore
    @State private var showColorSheet = false
    @State private var showEmergencySheet = false

    private let brandBlue = Color(red: 0.145, green: 0.388, blue: 0.922)

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    headerBar
                    statusHero
                    modeSelectorSection
                    actionControls
                    if store.isLocked {
                        emergencyUnlockBar
                    }
                    if store.screenTimeManager.authorizationState == .notDetermined {
                        screenTimeBanner
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 36)
            }
            .background(Color(.systemBackground).ignoresSafeArea())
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

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                PoffWordmarkView(fontSize: 25)
                Text(store.pairedPoff?.serialNumber ?? "Cihaz Eşleşmedi")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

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

    private var statusHero: some View {
        VStack(spacing: 20) {
            HStack(spacing: 7) {
                Circle()
                    .fill(store.isLocked ? brandBlue : Color.gray.opacity(0.5))
                    .frame(width: 8, height: 8)
                Text(store.isLocked ? "POFF AKTİF" : "SERBEST MOD")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(store.isLocked ? brandBlue : .secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Color(.secondarySystemBackground), in: Capsule())

            PoffHardwareView(
                colorway: store.selectedColorway,
                isLocked: store.isLocked,
                isScanning: store.nfcManager.isScanning,
                size: 192
            )
            .padding(.vertical, 6)
            .onTapGesture {
                if store.nfcManager.isHardwareSupported {
                    store.triggerNFCToggle()
                } else {
                    store.simulateTapToggle()
                }
            }

            if store.isLocked, let start = store.activeSessionStart {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let elapsed = max(0, context.date.timeIntervalSince(start))
                    VStack(spacing: 5) {
                        Text(formatTimer(elapsed))
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("\(store.activeMode.name) • Dikkat dağıtanlar kapalı")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                VStack(spacing: 5) {
                    Text(formatMinutes(store.todayFocusMinutes))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("Bugün geri kazanılan odak süresi")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var modeSelectorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("ODAK MODU")
                    .font(.caption.weight(.bold))
                    .tracking(1.1)
                    .foregroundStyle(.secondary)
                Spacer()
                let appCount = store.screenTimeManager.selectedCountSummary(
                    for: store.activeMode.id,
                    fallbackCount: store.activeMode.previewAppNames.count
                )
                Text("\(appCount) uygulama")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(store.modes) { mode in
                        let selected = mode.id == store.selectedModeID
                        Button {
                            store.selectMode(mode)
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: mode.symbolName)
                                    .font(.subheadline)
                                Text(mode.name)
                                    .font(.subheadline.weight(.semibold))
                            }
                            .foregroundStyle(selected ? .white : .primary)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 10)
                            .background(
                                selected ? brandBlue : Color(.secondarySystemBackground),
                                in: Capsule()
                            )
                        }
                        .disabled(store.isLocked)
                        .opacity(store.isLocked && !selected ? 0.45 : 1)
                    }
                }
            }
        }
    }

    private var actionControls: some View {
        VStack(spacing: 10) {
            Button {
                if store.nfcManager.isHardwareSupported {
                    store.triggerNFCToggle()
                } else {
                    store.simulateTapToggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: store.isLocked ? "lock.open.fill" : "wave.3.right")
                        .font(.headline)
                    Text(store.isLocked ? "Kilidi Açmak İçin poff'a Dokundur" : "Kilitlemek İçin poff'a Dokundur")
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
                .background(brandBlue, in: Capsule())
            }

            if !store.nfcManager.isHardwareSupported {
                Text("Simülatör modu: Butona veya bloğa dokunarak NFC temasını test edebilirsin.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if let nfcErr = store.nfcManager.lastErrorMessage {
                Text(nfcErr)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
            }
        }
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
            .padding(.vertical, 6)
        }
    }

    private var screenTimeBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "hourglass")
                    .foregroundStyle(brandBlue)
                Text("Ekran Süresi İzni Gerekli")
                    .font(.subheadline.weight(.semibold))
            }
            Text("poff'un seçtiğin uygulamaları sistem düzeyinde kilitleyebilmesi için Apple Ekran Süresi izni vermelisin.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                Task { await store.screenTimeManager.requestAuthorization() }
            } label: {
                Text("İzin Ver")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(brandBlue, in: Capsule())
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
