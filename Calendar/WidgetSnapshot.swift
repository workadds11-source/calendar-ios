import Foundation
import WidgetKit

// لقطة الودجت عبر App Group؛ إن فشل تحت توقيع مصعب يقرأ الودجت data.json مباشرة.
struct WidgetSnapshot: Codable {
    var nextTitle: String
    var nextDetail: String
    var nextDate: Date?
    var todayCount: Int
    var needsCount: Int
    var updatedAt: Date

    static let appGroup = "group.com.mosab.calendar"
    static let key = "widgetSnapshot"

    static func write(tasks: [TaskItem]) {
        let cal = Calendar.current
        let open = tasks.filter { !$0.done }
        let next = open.filter { $0.date >= Date().addingTimeInterval(-3600) }.first ?? open.first
        let snap = WidgetSnapshot(
            nextTitle: next?.title ?? "ما في مهام جاية",
            nextDetail: next.map { "\(Fmt.dayTitle($0.date)) — \(Fmt.time($0.date))" } ?? "يومك فاضي",
            nextDate: next?.date,
            todayCount: open.filter { cal.isDateInToday($0.date) }.count,
            needsCount: open.filter { $0.priority == .red }.count,
            updatedAt: Date()
        )
        if let defaults = UserDefaults(suiteName: appGroup),
           let data = try? JSONEncoder.calendar.encode(snap) {
            defaults.set(data, forKey: key)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func read() -> WidgetSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroup),
              let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder.calendar.decode(WidgetSnapshot.self, from: data)
    }
}
