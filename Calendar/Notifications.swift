import Foundation
import UserNotifications

enum Notifications {
    static func request() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    // إشعار قبل المهمة بساعة، للمهام الجاية غير المنتهية فقط.
    static func reschedule(tasks: [TaskItem]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for task in tasks where !task.done {
            let fire = task.date.addingTimeInterval(-3600)
            guard fire > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = task.title
            content.body = "بعد ساعة — \(Fmt.time(task.date))\(task.detail.isEmpty ? "" : " · \(task.detail)")"
            content.sound = .default
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: "task-\(task.id)", content: content, trigger: trigger))
        }
    }
}
