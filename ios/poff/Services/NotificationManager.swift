import Foundation
import UserNotifications

/// Programlanan odak saatleri geldiğinde iOS yerel bildirimi gönderen yönetici.
final class NotificationManager {
    static let shared = NotificationManager()
    private let center = UNUserNotificationCenter.current()

    private init() {}

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// Seçili modun programına göre her seçili gün için tekrarlayan yerel bildirim planlar.
    func syncSchedule(for mode: FocusMode, strictMode: Bool) async {
        removeSchedule(for: mode.id)

        guard let schedule = mode.schedule, schedule.isEnabled, !schedule.weekdays.isEmpty else {
            return
        }

        let granted = await requestAuthorization()
        guard granted else { return }

        let timeText = String(format: "%02d:%02d", schedule.startHour, schedule.startMinute)
        let content = UNMutableNotificationContent()
        content.title = "\(mode.name) zamanı"
        content.body = strictMode
            ? "Saat \(timeText) oldu — telefonunu poff'la! (Katı Mod hazır)"
            : "Saat \(timeText) oldu — telefonunu poff'la!"
        content.sound = .default

        for day in schedule.weekdays {
            // Bizim model: 1=Pzt ... 6=Cmt, 7=Paz
            // Apple Calendar weekday: 1=Paz, 2=Pzt ... 7=Cmt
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
