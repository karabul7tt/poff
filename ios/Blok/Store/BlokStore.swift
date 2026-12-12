import Foundation
import Combine
import UIKit

final class BlokStore: ObservableObject {
    // MARK: - Core State
    @Published var isLocked: Bool = false
    @Published var activeSessionStart: Date?
    @Published var selectedModeID: UUID
    @Published var modes: [FocusMode]
    @Published var sessions: [FocusSession]
    @Published var pairedBlok: PairedBlok?
    @Published var selectedColorway: BlokColorway
    @Published var emergencyUnlocksRemaining: Int
    @Published var toastMessage: String?

    // Services
    let nfcManager = NFCManager()
    let screenTimeManager = ScreenTimeManager()

    private var cancellables = Set<AnyCancellable>()

    private let defaults = UserDefaults.standard
    private enum Keys {
        static let isLocked = "blok.isLocked"
        static let activeSessionStart = "blok.activeSessionStart"
        static let selectedModeID = "blok.selectedModeID"
        static let modes = "blok.modes"
        static let sessions = "blok.sessions"
        static let pairedBlok = "blok.pairedBlok"
        static let colorway = "blok.colorway"
        static let emergencyUnlocks = "blok.emergencyUnlocks"
    }

    init() {
        let savedModes: [FocusMode] = Self.decode([FocusMode].self, forKey: Keys.modes) ?? FocusMode.defaults
        let resolvedModes = savedModes.isEmpty ? FocusMode.defaults : savedModes
        self.modes = resolvedModes

        if let savedModeStr = defaults.string(forKey: Keys.selectedModeID),
           let uuid = UUID(uuidString: savedModeStr),
           resolvedModes.contains(where: { $0.id == uuid }) {
            self.selectedModeID = uuid
        } else {
            self.selectedModeID = resolvedModes[0].id
        }

        self.isLocked = defaults.bool(forKey: Keys.isLocked)
        self.activeSessionStart = defaults.object(forKey: Keys.activeSessionStart) as? Date
        self.sessions = Self.decode([FocusSession].self, forKey: Keys.sessions) ?? Self.sampleHistory()
        self.pairedBlok = Self.decode(PairedBlok.self, forKey: Keys.pairedBlok)

        if let rawColor = defaults.string(forKey: Keys.colorway),
           let color = BlokColorway(rawValue: rawColor) {
            self.selectedColorway = color
        } else {
            self.selectedColorway = .black
        }

        if defaults.object(forKey: Keys.emergencyUnlocks) != nil {
            self.emergencyUnlocksRemaining = defaults.integer(forKey: Keys.emergencyUnlocks)
        } else {
            self.emergencyUnlocksRemaining = 5
        }

        nfcManager.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        screenTimeManager.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    // MARK: - Computed Properties

    var activeMode: FocusMode {
        modes.first(where: { $0.id == selectedModeID }) ?? modes[0]
    }

    var todayFocusMinutes: Int {
        let calendar = Calendar.current
        let finishedToday = sessions
            .filter { calendar.isDateInToday($0.endedAt) }
            .reduce(0) { $0 + $1.durationMinutes }
        let liveMinutes = isLocked && activeSessionStart != nil
            ? Int(Date().timeIntervalSince(activeSessionStart!) / 60)
            : 0
        return finishedToday + liveMinutes
    }

    var weeklyFocusMinutes: Int {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: Date())) ?? Date()
        return sessions
            .filter { $0.endedAt >= weekAgo }
            .reduce(0) { $0 + $1.durationMinutes }
    }

    var currentStreakDays: Int {
        let calendar = Calendar.current
        let activeDays = Set(sessions.map { calendar.startOfDay(for: $0.endedAt) })
        var streak = 0
        var cursor = calendar.startOfDay(for: Date())
        if !activeDays.contains(cursor), let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor) {
            cursor = yesterday
        }
        while activeDays.contains(cursor) {
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return streak
    }

    struct DailyFocusPoint: Identifiable {
        let id = UUID()
        let dayLabel: String
        let minutes: Int
    }

    var lastSevenDaysChart: [DailyFocusPoint] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "EEE"

        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            let dayStart = calendar.startOfDay(for: day)
            let mins = sessions
                .filter { calendar.isDate($0.endedAt, inSameDayAs: dayStart) }
                .reduce(0) { $0 + $1.durationMinutes }
            return DailyFocusPoint(dayLabel: formatter.string(from: day), minutes: mins)
        }
    }

    // MARK: - Actions

    func triggerNFCToggle() {
        let prompt = isLocked
            ? "Kilidi açmak için iPhone'unu Blok'a dokundur"
            : "\(activeMode.name) için iPhone'unu Blok'a dokundur"

        nfcManager.startReadScan(alertMessage: prompt) { [weak self] payload in
            guard let self else { return }
            self.handleVerifiedNFCTap(payload)
        }
    }

    func handleVerifiedNFCTap(_ payload: BlokCrypto.ParsedPayload) {
        // İlk dokunuşta otomatik eşleştir
        if pairedBlok == nil {
            pairBlok(serialNumber: payload.serialNumber)
        } else if let paired = pairedBlok, paired.serialNumber != payload.serialNumber {
            showToast("Bu cihaz eşleşmiş Blok'un (\(paired.serialNumber)) değil.")
            triggerHaptic(.error)
            return
        }

        if isLocked {
            unlock(via: .nfc)
        } else {
            lock()
        }
    }

    func simulateTapToggle() {
        if isLocked {
            unlock(via: .simulator)
        } else {
            lock()
        }
    }

    func lock() {
        guard !isLocked else { return }
        screenTimeManager.applyShield(for: activeMode.id)
        isLocked = true
        activeSessionStart = Date()
        persist()
        triggerHaptic(.success)
        showToast("\(activeMode.name) aktif — uygulamalar kilitlendi")
    }

    func unlock(via method: UnlockMethod) {
        guard isLocked else { return }
        if method == .emergency {
            guard emergencyUnlocksRemaining > 0 else {
                showToast("Acil kilit açma hakkın kalmadı. Fiziksel Blok'una dokundur.")
                triggerHaptic(.error)
                return
            }
            emergencyUnlocksRemaining -= 1
        }

        screenTimeManager.clearShield()

        if let start = activeSessionStart {
            let ended = Date()
            if ended.timeIntervalSince(start) >= 15 {
                let session = FocusSession(
                    id: UUID(),
                    modeName: activeMode.name,
                    startedAt: start,
                    endedAt: ended,
                    unlockedVia: method
                )
                sessions.insert(session, at: 0)
            }
        }

        isLocked = false
        activeSessionStart = nil
        persist()
        triggerHaptic(.success)
        showToast(method == .emergency ? "Acil kilit açıldı" : "Kilit açıldı — hoş geldin")
    }

    func pairBlok(serialNumber: String, nickname: String = "Masamdaki Blok") {
        let normalized = BlokCrypto.normalizeSerial(serialNumber)
        pairedBlok = PairedBlok(
            serialNumber: normalized,
            nickname: nickname,
            colorway: selectedColorway,
            pairedAt: Date()
        )
        persist()
        showToast("Blok (\(normalized)) eşleştirildi")
    }

    func unpairBlok() {
        guard !isLocked else {
            showToast("Kilit aktifken eşleştirme kaldırılamaz.")
            return
        }
        pairedBlok = nil
        persist()
    }

    func selectColorway(_ colorway: BlokColorway) {
        selectedColorway = colorway
        if var paired = pairedBlok {
            paired.colorway = colorway
            pairedBlok = paired
        }
        persist()
    }

    func selectMode(_ mode: FocusMode) {
        guard !isLocked else {
            showToast("Mod değiştirmek için önce kilidi aç.")
            return
        }
        selectedModeID = mode.id
        persist()
    }

    func addMode(name: String, symbolName: String, description: String, previewApps: [String]) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        let newMode = FocusMode(
            name: cleanName,
            symbolName: symbolName,
            description: description.isEmpty ? "Özel odak modu" : description,
            previewAppNames: previewApps
        )
        modes.append(newMode)
        persist()
    }

    func updatePreviewApps(for modeID: UUID, apps: [String]) {
        guard let idx = modes.firstIndex(where: { $0.id == modeID }) else { return }
        modes[idx].previewAppNames = apps
        persist()
    }

    func deleteMode(_ mode: FocusMode) {
        guard modes.count > 1, !isLocked else { return }
        modes.removeAll { $0.id == mode.id }
        if selectedModeID == mode.id {
            selectedModeID = modes[0].id
        }
        persist()
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            if self.toastMessage == message {
                self.toastMessage = nil
            }
        }
    }

    private func triggerHaptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(type)
    }

    // MARK: - Persistence

    private func persist() {
        defaults.set(isLocked, forKey: Keys.isLocked)
        defaults.set(activeSessionStart, forKey: Keys.activeSessionStart)
        defaults.set(selectedModeID.uuidString, forKey: Keys.selectedModeID)
        defaults.set(selectedColorway.rawValue, forKey: Keys.colorway)
        defaults.set(emergencyUnlocksRemaining, forKey: Keys.emergencyUnlocks)
        Self.encode(modes, forKey: Keys.modes)
        Self.encode(sessions, forKey: Keys.sessions)
        if let pairedBlok {
            Self.encode(pairedBlok, forKey: Keys.pairedBlok)
        } else {
            defaults.removeObject(forKey: Keys.pairedBlok)
        }
    }

    private static func encode<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private static func decode<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    /// İlk açılışta istatistik ekranının boş görünmemesi için örnek geçmiş
    private static func sampleHistory() -> [FocusSession] {
        let now = Date()
        let cal = Calendar.current
        func make(daysAgo: Int, durationMin: Int, mode: String) -> FocusSession {
            let end = cal.date(byAdding: .day, value: -daysAgo, to: now) ?? now
            let start = end.addingTimeInterval(TimeInterval(-durationMin * 60))
            return FocusSession(id: UUID(), modeName: mode, startedAt: start, endedAt: end, unlockedVia: .nfc)
        }
        return [
            make(daysAgo: 0, durationMin: 95, mode: "Derin Çalışma"),
            make(daysAgo: 1, durationMin: 140, mode: "Derin Çalışma"),
            make(daysAgo: 1, durationMin: 420, mode: "Uyku Modu"),
            make(daysAgo: 2, durationMin: 110, mode: "Sosyal Detoks"),
            make(daysAgo: 3, durationMin: 185, mode: "Derin Çalışma")
        ]
    }
}
