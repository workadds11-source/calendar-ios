import Foundation
import UserNotifications

enum Notifications {
    static func request() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    static func setBadge(_ count: Int) {
        UNUserNotificationCenter.current().setBadgeCount(count) { _ in }
    }

    // إشعار قبل المهمة بالمدة المختارة في الإعدادات، للمهام الجاية غير المنتهية فقط.
    static func reschedule(tasks: [TaskItem], lead: Int = 3600) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for task in tasks where !task.done {
            let fire = task.date.addingTimeInterval(-TimeInterval(lead))
            guard fire > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = task.title
            content.body = "\(leadLabel(lead)) — \(Fmt.time(task.date))\(task.detail.isEmpty ? "" : " · \(task.detail)")"
            content.sound = .default
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: "task-\(task.id)", content: content, trigger: trigger))
        }
    }

    static func leadLabel(_ lead: Int) -> String {
        switch lead {
        case 900: return "بعد ربع ساعة"
        case 86400: return "بكرة"
        default: return "بعد ساعة"
        }
    }
}
