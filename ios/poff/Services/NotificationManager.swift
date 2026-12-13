import Foundation
import UserNotifications

/// Programlanan odak saatleri geldiğinde iOS yerel bildirimi gönderen yönetici.
/// Onay verilmişse tekrar izin istemez.
final class NotificationManager {
    static let shared = NotificationManager()
    private let center = UNUserNotificationCenter.current()

    private init() {}

    func currentStatus() async -> UNAuthorizationStatus {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }

    /// Yalnızca henüz karar verilmemişse (.notDetermined) sistem iznini ister.
    /// Daha önce onaylandıysa tekrar sormadan doğrudan `true` döner.
    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool {
        let status = await currentStatus()
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                return false
            }
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    func syncSchedule(for mode: FocusMode, strictMode: Bool) async {
        removeSchedule(for: mode.id)

        guard let schedule = mode.schedule, schedule.isEnabled, !schedule.weekdays.isEmpty else {
            return
        }

        let granted = await requestAuthorizationIfNeeded()
        guard granted else { return }

        let timeText = String(format: "%02d:%02d", schedule.startHour, schedule.startMinute)
        let content = UNMutableNotificationContent()
        content.title = "\(mode.name) zamanı"
        content.body = strictMode
            ? "Saat \(timeText) oldu — telefonunu poff'la! (Katı Mod hazır)"
            : "Saat \(timeText) oldu — telefonunu poff'la!"
        content.sound = .default

        for day in schedule.weekdays {
            let appleWeekday = (day == 7) ? 1 : (day + 1)

            var comps = DateComponents()
            comps.weekday = appleWeekday
            comps.hour = schedule.startHour
            comps.minute = schedule.startMinute

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let identifier = requestID(modeID: mode.id, weekday: day)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

            try? await center.add(request)
        }
    }

    func removeSchedule(for modeID: UUID) {
        let ids = (1...7).map { requestID(modeID: modeID, weekday: $0) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    private func requestID(modeID: UUID, weekday: Int) -> String {
        "poff.schedule.\(modeID.uuidString).day\(weekday)"
    }
}
