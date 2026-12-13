import Foundation
import Combine

#if canImport(FamilyControls) && canImport(ManagedSettings)
import FamilyControls
import ManagedSettings
#endif

/// Gerçek Apple Ekran Süresi (FamilyControls + ManagedSettings) kilit motoru.
/// Kullanıcının kendi iPhone'undaki uygulamalardan seçtiklerini sistem düzeyinde kilitler
/// ve kilidin gerçekten aktif olduğunu ManagedSettingsStore üzerinden doğrular.
final class ScreenTimeManager: ObservableObject {
    enum AuthorizationState: String {
        case notDetermined
        case approved
        case denied
        case simulatorUnsupported

        var displayLabel: String {
            switch self {
            case .notDetermined:        return "İzin Gerekli"
            case .approved:             return "Onaylı (Aktif)"
            case .denied:               return "İzin Reddedildi"
            case .simulatorUnsupported: return "Fiziksel iPhone Gerekli"
            }
        }

        var isAuthorized: Bool {
            self == .approved
        }
    }

    @Published var authorizationState: AuthorizationState = .notDetermined
    @Published var isSystemShieldVerified: Bool = false
    @Published var lastErrorMessage: String?

    #if canImport(FamilyControls) && canImport(ManagedSettings)
    private let managedStore = ManagedSettingsStore()
    @Published var selectionsByMode: [UUID: FamilyActivitySelection] = [:]
    #endif

    private let selectionsStorageKey = "poff.screenTime.selections.v1"

    init() {
        loadSavedSelections()
        refreshAuthorizationStatus()
        verifyShieldState()
    }

    var isRunningOnSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    func refreshAuthorizationStatus() {
        #if targetEnvironment(simulator)
        authorizationState = .simulatorUnsupported
        #elseif canImport(FamilyControls)
        switch AuthorizationCenter.shared.authorizationStatus {
        case .approved:      authorizationState = .approved
        case .denied:        authorizationState = .denied
        case .notDetermined: authorizationState = .notDetermined
        @unknown default:    authorizationState = .notDetermined
        }
        #else
        authorizationState = .simulatorUnsupported
        #endif
    }

    @MainActor
    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool {
        refreshAuthorizationStatus()
        if authorizationState == .approved {
            return true
        }
        return await requestAuthorization()
    }

    @MainActor
    @discardableResult
    func requestAuthorization() async -> Bool {
        lastErrorMessage = nil
        #if targetEnvironment(simulator)
        authorizationState = .simulatorUnsupported
        return false
        #elseif canImport(FamilyControls)
        refreshAuthorizationStatus()
        if authorizationState == .approved {
            return true
        }
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            refreshAuthorizationStatus()
            return authorizationState == .approved
        } catch {
            lastErrorMessage = "Ekran Süresi izni alınamadı: \(error.localizedDescription)"
            refreshAuthorizationStatus()
            return false
        }
        #else
        authorizationState = .simulatorUnsupported
        return false
        #endif
    }

    #if canImport(FamilyControls) && canImport(ManagedSettings)
    func selection(for modeID: UUID) -> FamilyActivitySelection {
        selectionsByMode[modeID] ?? FamilyActivitySelection()
    }

    func setSelection(_ selection: FamilyActivitySelection, for modeID: UUID) {
        selectionsByMode[modeID] = selection
        persistSelections()
    }

    func selectionCounts(for modeID: UUID) -> (apps: Int, categories: Int, domains: Int) {
        let sel = selection(for: modeID)
        return (sel.applicationTokens.count, sel.categoryTokens.count, sel.webDomainTokens.count)
    }

    func hasSelection(for modeID: UUID) -> Bool {
        let c = selectionCounts(for: modeID)
        return (c.apps + c.categories + c.domains) > 0
    }

    func selectionSummaryText(for modeID: UUID) -> String {
        let c = selectionCounts(for: modeID)
        var parts: [String] = []
        if c.apps > 0 { parts.append("\(c.apps) uygulama") }
        if c.categories > 0 { parts.append("\(c.categories) kategori") }
        if c.domains > 0 { parts.append("\(c.domains) web sitesi") }
        return parts.isEmpty ? "Henüz uygulama seçilmedi" : parts.joined(separator: ", ")
    }
    #else
    func selectionCounts(for modeID: UUID) -> (apps: Int, categories: Int, domains: Int) { (0, 0, 0) }
    func hasSelection(for modeID: UUID) -> Bool { false }
    func selectionSummaryText(for modeID: UUID) -> String { "Henüz uygulama seçilmedi" }
    #endif

    /// Seçili modun gerçek uygulamalarını Apple ManagedSettings üzerinden kilitler
    /// ve kilidin sistemde aktifleştiğini geri okuyarak doğrular.
    @discardableResult
    func applyShield(for modeID: UUID, strictMode: Bool = true) -> Bool {
        lastErrorMessage = nil
        #if targetEnvironment(simulator)
        isSystemShieldVerified = false
        return false
        #elseif canImport(FamilyControls) && canImport(ManagedSettings)
        refreshAuthorizationStatus()
        guard authorizationState == .approved else {
            lastErrorMessage = "Uygulamaları kilitlemek için önce Ekran Süresi izni vermelisin."
            isSystemShieldVerified = false
            return false
        }

        let sel = selection(for: modeID)
        guard !sel.applicationTokens.isEmpty || !sel.categoryTokens.isEmpty || !sel.webDomainTokens.isEmpty else {
            lastErrorMessage = "Kilitlenecek en az 1 uygulama veya kategori seçmelisin."
            isSystemShieldVerified = false
            return false
        }

        // Önce eski ayarları temizle, sonra güncel seçimi kesin uygula
        managedStore.clearAllSettings()
        managedStore.shield.applications = sel.applicationTokens.isEmpty ? nil : sel.applicationTokens
        managedStore.shield.applicationCategories = sel.categoryTokens.isEmpty
            ? nil
            : ShieldSettings.ActivityCategoryPolicy.specific(sel.categoryTokens)
        managedStore.shield.webDomains = sel.webDomainTokens.isEmpty ? nil : sel.webDomainTokens
        managedStore.application.denyAppRemoval = strictMode

        return verifyShieldState()
        #else
        isSystemShieldVerified = false
        return false
        #endif
    }

    /// ManagedSettingsStore'dan aktif kilitleri geri okuyarak gerçekten kilitli olduğunu doğrular.
    @discardableResult
    func verifyShieldState() -> Bool {
        #if !targetEnvironment(simulator) && canImport(FamilyControls) && canImport(ManagedSettings)
        let hasApps = !(managedStore.shield.applications?.isEmpty ?? true)
        let hasCats = managedStore.shield.applicationCategories != nil
        let hasWebs = !(managedStore.shield.webDomains?.isEmpty ?? true)
        let active = hasApps || hasCats || hasWebs
        isSystemShieldVerified = active
        return active
        #else
        isSystemShieldVerified = false
        return false
        #endif
    }

    func clearShield() {
        #if !targetEnvironment(simulator) && canImport(FamilyControls) && canImport(ManagedSettings)
        managedStore.clearAllSettings()
        #endif
        isSystemShieldVerified = false
    }

    private func persistSelections() {
        #if canImport(FamilyControls) && canImport(ManagedSettings)
        var encodedDict: [String: Data] = [:]
        let encoder = PropertyListEncoder()
        for (modeID, selection) in selectionsByMode {
            if let data = try? encoder.encode(selection) {
                encodedDict[modeID.uuidString] = data
            }
        }
        UserDefaults.standard.set(encodedDict, forKey: selectionsStorageKey)
        #endif
    }

    private func loadSavedSelections() {
        #if canImport(FamilyControls) && canImport(ManagedSettings)
        guard let saved = UserDefaults.standard.dictionary(forKey: selectionsStorageKey) as? [String: Data] else {
            return
        }
        let decoder = PropertyListDecoder()
        for (key, data) in saved {
            if let uuid = UUID(uuidString: key),
               let selection = try? decoder.decode(FamilyActivitySelection.self, from: data) {
                selectionsByMode[uuid] = selection
            }
        }
        #endif
    }
}
