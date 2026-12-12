import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: BlokStore
    @State private var showColorSheet = false
    @State private var showEmergencySheet = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.05, green: 0.055, blue: 0.065)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 26) {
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
            }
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

    // MARK: - Subviews

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("poff")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .tracking(-0.8)
                    .foregroundStyle(.white)
                Text(store.pairedBlok?.serialNumber ?? "Cihaz Eşleşmedi")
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
                        .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1))
                        .frame(width: 14, height: 14)
                    Text(store.selectedColorway.displayName)
                        .font(.caption.weight(.medium))
                }
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.08), in: Capsule())
            }
        }
    }

    private var statusHero: some View {
        VStack(spacing: 22) {
            // Durum rozeti
            HStack(spacing: 7) {
                Circle()
                    .fill(store.isLocked ? Color.green : Color.gray.opacity(0.6))
                    .frame(width: 8, height: 8)
                Text(store.isLocked ? "ODAK KİLİDİ AKTİF" : "SERBEST MOD")
                    .font(.caption.weight(.semibold))
                    .tracking(1.6)
                    .foregroundStyle(store.isLocked ? .white : .secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.06), in: Capsule())

            // Fiziksel Blok illüstrasyonu
            BlokHardwareView(
                colorway: store.selectedColorway,
                isLocked: store.isLocked,
                isScanning: store.nfcManager.isScanning,
                size: 196
            )
            .padding(.vertical, 6)
            .onTapGesture {
                if store.nfcManager.isHardwareSupported {
                    store.triggerNFCToggle()
                } else {
                    store.simulateTapToggle()
                }
            }

            // Canlı sayaç veya günlük özet
            if store.isLocked, let start = store.activeSessionStart {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let elapsed = max(0, context.date.timeIntervalSince(start))
                    VStack(spacing: 6) {
                        Text(formatTimer(elapsed))
                            .font(.system(size: 42, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text("\(store.activeMode.name) • Dikkat dağıtanlar kapalı")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                VStack(spacing: 6) {
                    Text(formatMinutes(store.todayFocusMinutes))
                        .font(.system(size: 36, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text("Bugün geri kazanılan odak süresi")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private var modeSelectorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("ODAK MODU")
                    .font(.caption.weight(.semibold))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                Spacer()
                let appCount = store.screenTimeManager.selectedCountSummary(
                    for: store.activeMode.id,
                    fallbackCount: store.activeMode.previewAppNames.count
                )
                Text("\(appCount) uygulama kilitlenecek")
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
                            HStack(spacing: 8) {
                                Image(systemName: mode.symbolName)
                                    .font(.subheadline)
                                Text(mode.name)
                                    .font(.subheadline.weight(.medium))
                            }
                            .foregroundStyle(selected ? .black : .white.opacity(0.85))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(
                                selected ? Color.white : Color.white.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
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
        VStack(spacing: 12) {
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
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            // Simülatör / geliştirici test bilgisi
            if !store.nfcManager.isHardwareSupported {
                Text("Simülatör modu: Yukarıdaki buton veya bloğa dokunarak NFC temasını test edebilirsin.")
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
            .padding(.vertical, 8)
        }
    }

    private var screenTimeBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "hourglass")
                    .foregroundStyle(.yellow)
                Text("Ekran Süresi İzni Gerekli")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            Text("Blok'un seçtiğin uygulamaları gerçekten kilitleyebilmesi için Apple Ekran Süresi izni vermelisin.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                Task { await store.screenTimeManager.requestAuthorization() }
            } label: {
                Text("İzin Ver")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.white, in: Capsule())
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private func formatTimer(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        let hrs = total / 3600
        let mins = (total % 3600) / 60
        let secs = total % 60
        return String(format: "%02d:%02d:%02d", hrs, mins, secs)
    }

    private func formatMinutes(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        if h > 0 {
            return "\(h)s \(m)dk"
        }
        return "\(m) dk"
    }
}

// MARK: - 6 Renk Seçici Sheet
private struct ColorwayPickerSheet: View {
    @EnvironmentObject private var store: BlokStore
    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        VStack(spacing: 20) {
            Text("poff Rengini Seç")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.top, 16)

            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(BlokColorway.allCases) { color in
                    let isSelected = store.selectedColorway == color
                    Button {
                        store.selectColorway(color)
                    } label: {
                        VStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(color.bodyColor)
                                .frame(width: 54, height: 54)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(isSelected ? Color.white : color.edgeColor, lineWidth: isSelected ? 2.5 : 1.2)
                                }
                            Text(color.displayName)
                                .font(.caption.weight(isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? .white : .secondary)
                        }
                    }
                }
            }
            .padding(.horizontal, 24)

            Button("Tamam") { dismiss() }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.horizontal, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.08, green: 0.085, blue: 0.10))
    }
}

// MARK: - 3 Saniye Basılı Tutmalı Acil Kilit Açma
private struct EmergencyUnlockSheet: View {
    @EnvironmentObject private var store: BlokStore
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
                .foregroundStyle(.white)

            Text("Blok'unu yanında taşımıyorsan kilidi buradan açabilirsin. Kalan acil hakkın: \(store.emergencyUnlocksRemaining)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.10))
                    .frame(height: 54)

                GeometryReader { geo in
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.orange)
                        .frame(width: geo.size.width * holdProgress, height: 54)
                }
                .frame(height: 54)

                Text(isHolding ? "Basılı tut..." : "Açmak için 3 saniye basılı tut")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !isHolding, store.emergencyUnlocksRemaining > 0 else { return }
                        startHold()
                    }
                    .onEnded { _ in
                        cancelHold()
                    }
            )

            Button("Vazgeç") { dismiss() }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.08, green: 0.085, blue: 0.10))
    }

    private func startHold() {
        isHolding = true
        holdProgress = 0
        holdTask = Task { @MainActor in
            let steps = 30
            for step in 1...steps {
                try? await Task.sleep(for: .milliseconds(100))
                if Task.isCancelled { return }
                withAnimation(.linear(duration: 0.1)) {
                    holdProgress = CGFloat(step) / CGFloat(steps)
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
