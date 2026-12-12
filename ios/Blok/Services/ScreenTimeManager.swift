import Foundation
import Combine

#if canImport(FamilyControls) && canImport(ManagedSettings)
import FamilyControls
import ManagedSettings
#endif

/// Apple Screen Time API (FamilyControls + ManagedSettings) yöneticisi.
/// Fiziksel iPhone'da uygulamaları sistem seviyesinde kilitler ve kilitliyken
/// Blok uygulamasının silinmesini engeller.
final class ScreenTimeManager: ObservableObject {
    enum AuthorizationState: String {
        case notDetermined
        case approved
        case denied
        case simulated

        var displayLabel: String {
            switch self {
            case .notDetermined: return "İzin Bekleniyor"
            case .approved:      return "Aktif"
            case .denied:        return "İzin Reddedildi"
            case .simulated:     return "Simülatör Modu"
            }
        }
    }

    @Published var authorizationState: AuthorizationState = .notDetermined
    @Published var lastErrorMessage: String?

    #if canImport(FamilyControls) && canImport(ManagedSettings)
    private let managedStore = ManagedSettingsStore()
    @Published var selectionsByMode: [UUID: FamilyActivitySelection] = [:]
    #endif

    private let selectionsStorageKey = "blok.screenTime.selections.v1"

    init() {
        refreshAuthorizationStatus()
        loadSavedSelections()
    }

    func refreshAuthorizationStatus() {
        #if targetEnvironment(simulator)
        authorizationState = .simulated
        #elseif canImport(FamilyControls)
        switch AuthorizationCenter.shared.authorizationStatus {
        case .approved:
            authorizationState = .approved
        case .denied:
            authorizationState = .denied
        case .notDetermined:
            authorizationState = .notDetermined
        @unknown default:
            authorizationState = .notDetermined
        }
        #else
        authorizationState = .simulated
        #endif
    }

    @MainActor
    func requestAuthorization() async {
        lastErrorMessage = nil
        #if targetEnvironment(simulator)
        authorizationState = .simulated
        #elseif canImport(FamilyControls)
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            refreshAuthorizationStatus()
        } catch {
            lastErrorMessage = "Ekran Süresi izni alınamadı: \(error.localizedDescription)"
            refreshAuthorizationStatus()
        }
        #else
        authorizationState = .simulated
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

    func selectedCountSummary(for modeID: UUID, fallbackCount: Int) -> Int {
        let sel = selection(for: modeID)
        let nativeCount = sel.applicationTokens.count + sel.categoryTokens.count
        return nativeCount > 0 ? nativeCount : fallbackCount
    }
    #else
    func selectedCountSummary(for modeID: UUID, fallbackCount: Int) -> Int {
        fallbackCount
    }
    #endif

    /// Seçili modun uygulamalarını sistem düzeyinde kilitler.
    func applyShield(for modeID: UUID) {
        #if !targetEnvironment(simulator) && canImport(FamilyControls) && canImport(ManagedSettings)
        let sel = selection(for: modeID)
        managedStore.shield.applications = sel.applicationTokens.isEmpty ? nil : sel.applicationTokens
        managedStore.shield.applicationCategories = sel.categoryTokens.isEmpty
            ? nil
            : ShieldSettings.ActivityCategoryPolicy.specific(sel.categoryTokens)
        managedStore.shield.webDomains = sel.webDomainTokens.isEmpty ? nil : sel.webDomainTokens
        // Kilit aktifken uygulamayı silerek kaçmayı engelle
        managedStore.application.denyAppRemoval = true
        #endif
    }

    /// Tüm uygulama kilitlerini kaldırır.
    func clearShield() {
        #if !targetEnvironment(simulator) && canImport(FamilyControls) && canImport(ManagedSettings)
        managedStore.shield.applications = nil
        managedStore.shield.applicationCategories = nil
        managedStore.shield.webDomains = nil
        managedStore.application.denyAppRemoval = false
        #endif
    }

    // MARK: - Persistence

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
