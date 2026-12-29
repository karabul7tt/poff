import Foundation
import Combine
import UIKit

final class PoffStore: ObservableObject {
    static let shared = PoffStore()

    @Published var isLocked: Bool = false
    @Published var activeSessionStart: Date?
    @Published var selectedModeID: UUID
    @Published var modes: [FocusMode]
    @Published var sessions: [FocusSession]
    @Published var pairedPoff: PairedPoff?
    @Published var selectedColorway: PoffColorway
    @Published var theme: PoffTheme
    @Published var strictModeEnabled: Bool
    @Published var emergencyUnlocksRemaining: Int
    @Published var hasCompletedOnboarding: Bool
    @Published var notificationsAuthorized: Bool = false
    @Published var shouldPromptAppSelection: Bool = false
    @Published var toastMessage: String?
    @Published var selectedTab: Int = 0

    let nfcManager = NFCManager()
    let screenTimeManager = ScreenTimeManager()

    private var cancellables = Set<AnyCancellable>()
    private let defaults = UserDefaults.standard
    private var lastIncomingURLHandledAt: Date = .distantPast

    private enum Keys {
        static let isLocked = "poff.isLocked"
        static let activeSessionStart = "poff.activeSessionStart"
        static let selectedModeID = "poff.selectedModeID"
        static let modes = "poff.modes"
        static let sessions = "poff.sessions"
        static let pairedPoff = "poff.pairedPoff"
        static let colorway = "poff.colorway"
        static let theme = "poff.theme"
        static let strictMode = "poff.strictMode"
        static let emergencyUnlocks = "poff.emergencyUnlocks"
        static let onboarding = "poff.hasCompletedOnboarding"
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
        self.sessions = Self.decode([FocusSession].self, forKey: Keys.sessions) ?? []
        self.pairedPoff = Self.decode(PairedPoff.self, forKey: Keys.pairedPoff)
        self.hasCompletedOnboarding = defaults.bool(forKey: Keys.onboarding)
        self.strictModeEnabled = defaults.object(forKey: Keys.strictMode) == nil ? true : defaults.bool(forKey: Keys.strictMode)

        if let rawColor = defaults.string(forKey: Keys.colorway),
           let color = PoffColorway(rawValue: rawColor) {
            self.selectedColorway = color
        } else {
            self.selectedColorway = .black
        }

        if let rawTheme = defaults.string(forKey: Keys.theme),
           let savedTheme = PoffTheme(rawValue: rawTheme) {
            self.theme = savedTheme
        } else {
            self.theme = .dark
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

        // Uygulama yeniden açıldığında kilit aktifse sistem kilidini tekrar doğrula
        if self.isLocked && !screenTimeManager.isRunningOnSimulator {
            _ = screenTimeManager.applyShield(for: self.selectedModeID, strictMode: self.strictModeEnabled)
        }

        Task { await refreshPermissionsStatus() }
    }

    /// İlk açılışta tüm gerekli izinleri tek seferde ister. Daha önce onaylananları tekrar sormaz.
    @MainActor
    func requestAllInitialPermissions() async {
        _ = await screenTimeManager.requestAuthorizationIfNeeded()
        notificationsAuthorized = await NotificationManager.shared.requestAuthorizationIfNeeded()
    }

    @MainActor
    func refreshPermissionsStatus() async {
        screenTimeManager.refreshAuthorizationStatus()
        let status = await NotificationManager.shared.currentStatus()
        notificationsAuthorized = (status == .authorized || status == .provisional || status == .ephemeral)
    }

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

    // MARK: - Instant Tap & Background NFC Universal Link

    func handleIncomingURL(_ url: URL) {
        guard let payload = PoffCrypto.verifyPayload(url.absoluteString) else { return }
        let now = Date()
        guard now.timeIntervalSince(lastIncomingURLHandledAt) > 1.5 else { return }
        lastIncomingURLHandledAt = now
        DispatchQueue.main.async {
            self.selectedTab = 0
            self.handleVerifiedNFCTap(payload)
        }
    }

    /// iOS Kestirmeler (Shortcuts) NFC Otomasyonu tarafından çağrılır.
    /// Kullanıcı bloğa dokunduğu an (bildirime basmadan) uygulamayı açıp kilidi anında açar/kapatır.
    @MainActor
    func toggleFromAutomation() {
        let now = Date()
        guard now.timeIntervalSince(lastIncomingURLHandledAt) > 1.5 else { return }
        lastIncomingURLHandledAt = now
        selectedTab = 0

        if isLocked {
            unlock(via: .nfc)
        } else {
            lock()
        }
    }

    /// Ortadaki poff bloğuna dokunulduğunda SADECE fiziksel NFC taraması başlatır.
    /// Ekrandan yazılımsal kilitleme/açma yapmaz — gerçek imzalı poff çipine dokunmadan kilit değişmez.
    @MainActor
    func handleDirectBlockTap() async {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()

        if !nfcManager.isHardwareSupported {
            showToast("Kilitleme ve açma yalnızca fiziksel poff cihazına NFC ile dokunarak çalışır.")
            triggerHaptic(.warning)
            return
        }

        if !isLocked {
            screenTimeManager.refreshAuthorizationStatus()
            if !screenTimeManager.authorizationState.isAuthorized {
                let ok = await screenTimeManager.requestAuthorization()
                if !ok {
                    showToast("Önce Apple Ekran Süresi izni vermelisin.")
                    triggerHaptic(.error)
                    return
                }
            }
            if !screenTimeManager.hasSelection(for: activeMode.id) {
                shouldPromptAppSelection = true
                showToast("Önce telefonundan kilitlenecek uygulamaları seç.")
                return
            }
        }

        // Her zaman fiziksel NFC okumasını aç — çipe değmeden kilitlenmez / açılmaz
        triggerNFCToggle()
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        persist()
    }

    func setTheme(_ newTheme: PoffTheme) {
        theme = newTheme
        persist()
    }

    func setStrictMode(_ enabled: Bool) {
        guard !isLocked else {
            showToast("Kilit aktifken Katı Mod kapatılamaz.")
            return
        }
        strictModeEnabled = enabled
        persist()
    }

    func triggerNFCToggle() {
        let prompt = isLocked
            ? "Kilidi açmak için iPhone'unu poff'a yaklaştır"
            : "\(activeMode.name) için iPhone'unu poff'a yaklaştır"

        nfcManager.startReadScan(alertMessage: prompt) { [weak self] payload in
            self?.handleVerifiedNFCTap(payload)
        }
    }

    func handleVerifiedNFCTap(_ payload: PoffCrypto.ParsedPayload) {
        if pairedPoff == nil {
            pairPoff(serialNumber: payload.serialNumber)
        } else if let paired = pairedPoff, paired.serialNumber != payload.serialNumber {
            showToast("Bu cihaz eşleşmiş poff'un (\(paired.serialNumber)) değil.")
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

        if !screenTimeManager.isRunningOnSimulator {
            let verified = screenTimeManager.applyShield(for: activeMode.id, strictMode: strictModeEnabled)
            guard verified else {
                triggerHaptic(.error)
                showToast(screenTimeManager.lastErrorMessage ?? "Sistem kilidi doğrulanamadı.")
                if !screenTimeManager.hasSelection(for: activeMode.id) {
                    shouldPromptAppSelection = true
                }
                return
            }
        }

        isLocked = true
        activeSessionStart = Date()
        persist()
        triggerHaptic(.success)
        showToast(
            screenTimeManager.isRunningOnSimulator
                ? "Simülatör modu: Gerçek kilitleme fiziksel iPhone'da uygulanır"
                : "poff aktif — \(activeMode.name) kilitlendi"
        )
    }

    func unlock(via method: UnlockMethod) {
        guard isLocked else { return }
        if method == .emergency {
            guard emergencyUnlocksRemaining > 0 else {
                showToast("Acil kilit açma hakkın kalmadı. Fiziksel poff'una dokundur.")
                triggerHaptic(.error)
                return
            }
            emergencyUnlocksRemaining -= 1
        }

        screenTimeManager.clearShield()

        if let start = activeSessionStart {
            let ended = Date()
            if ended.timeIntervalSince(start) >= 1 {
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
        showToast(method == .emergency ? "Acil kilit açıldı" : "poff kapatıldı — Kilit açıldı")
    }

    func pairPoff(serialNumber: String, nickname: String = "poff Cihazım") {
        let normalized = PoffCrypto.normalizeSerial(serialNumber)
        pairedPoff = PairedPoff(
            serialNumber: normalized,
            nickname: nickname,
            colorway: selectedColorway,
            pairedAt: Date()
        )
        persist()
        showToast("poff (\(normalized)) eşleştirildi")
    }

    func unpairPoff() {
        guard !isLocked else {
            showToast("Kilit aktifken eşleştirme kaldırılamaz.")
            return
        }
        pairedPoff = nil
        persist()
    }

    func selectColorway(_ colorway: PoffColorway) {
        selectedColorway = colorway
        if var paired = pairedPoff {
            paired.colorway = colorway
            pairedPoff = paired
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

    func addMode(name: String, symbolName: String, description: String) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        let created = FocusMode(
            name: cleanName,
            symbolName: symbolName,
            description: description.isEmpty ? "Özel odak modu" : description
        )
        modes.append(created)
        selectedModeID = created.id
        persist()
    }

    func updateSchedule(for modeID: UUID, schedule: FocusSchedule) {
        guard let idx = modes.firstIndex(where: { $0.id == modeID }) else { return }
        modes[idx].schedule = schedule
        let updatedMode = modes[idx]
        let strict = strictModeEnabled
        persist()

        Task {
            await NotificationManager.shared.syncSchedule(for: updatedMode, strictMode: strict)
        }

        if schedule.isEnabled {
            let startText = String(format: "%02d:%02d", schedule.startHour, schedule.startMinute)
            showToast("\(updatedMode.name) için \(startText) bildirimi ayarlandı")
        } else {
            showToast("\(updatedMode.name) programı kapatıldı")
        }
    }

    func deleteMode(_ mode: FocusMode) {
        guard modes.count > 1, !isLocked else { return }
        NotificationManager.shared.removeSchedule(for: mode.id)
        modes.removeAll { $0.id == mode.id }
        if selectedModeID == mode.id {
            selectedModeID = modes[0].id
        }
        persist()
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3.0))
            if self.toastMessage == message {
                self.toastMessage = nil
            }
        }
    }

    private func triggerHaptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(type)
    }

    private func persist() {
        defaults.set(isLocked, forKey: Keys.isLocked)
        defaults.set(activeSessionStart, forKey: Keys.activeSessionStart)
        defaults.set(selectedModeID.uuidString, forKey: Keys.selectedModeID)
        defaults.set(selectedColorway.rawValue, forKey: Keys.colorway)
        defaults.set(theme.rawValue, forKey: Keys.theme)
        defaults.set(strictModeEnabled, forKey: Keys.strictMode)
        defaults.set(emergencyUnlocksRemaining, forKey: Keys.emergencyUnlocks)
        defaults.set(hasCompletedOnboarding, forKey: Keys.onboarding)
        Self.encode(modes, forKey: Keys.modes)
        Self.encode(sessions, forKey: Keys.sessions)
        if let pairedPoff {
            Self.encode(pairedPoff, forKey: Keys.pairedPoff)
        } else {
            defaults.removeObject(forKey: Keys.pairedPoff)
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
}
