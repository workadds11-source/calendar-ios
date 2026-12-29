import Foundation
import SwiftUI
import WidgetKit

struct TaskItem: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var detail: String
    var date: Date
    var priority: Priority
    var project: String
    var icon: String          // SF Symbol للصورة المصغرة
    var done: Bool = false
    var approved: Bool = false
}

struct CalendarData: Codable {
    var updatedAt: String
    var tasks: [TaskItem]
}

// تعديلات مصعب داخل التطبيق تُحفظ محلياً فقط (اعتماد/تم/تأجيل/تعديل)
// ولا تصل كايلا ولا تعدّل Google Calendar — المزامنة اتجاه واحد من data.json.
struct LocalOverride: Codable {
    var title: String?
    var detail: String?
    var date: Date?
    var priority: Priority?
    var done: Bool?
    var approved: Bool?
}

@MainActor
final class CalendarStore: ObservableObject {
    @Published var tasks: [TaskItem] = []
    @Published var updatedAt: String = ""
    @Published var syncNote: String = "لسه ما اتزامن"
    @Published var appearance: String = UserDefaults.standard.string(forKey: "appearance") ?? "auto" {
        didSet { UserDefaults.standard.set(appearance, forKey: "appearance") }
    }

    static let dataURL = URL(string: "https://raw.githubusercontent.com/workadds11-source/calendar-ios/main/data.json")!

    private var overrides: [String: LocalOverride] = [:]
    private var localTasks: [TaskItem] = []
    private var deletedIDs: Set<String> = []
    @Published var reminderLead: Int = UserDefaults.standard.integer(forKey: "reminderLead") == 0
        ? 3600 : UserDefaults.standard.integer(forKey: "reminderLead") {
        didSet {
            UserDefaults.standard.set(reminderLead, forKey: "reminderLead")
            Notifications.reschedule(tasks: tasks, lead: reminderLead)
        }
    }

    init() {
        loadLocal()
        tasks = merged(remote: Self.seed)
        Task { await refresh() }
    }

    var colorScheme: ColorScheme? {
        switch appearance {
        case "dark": return .dark
        case "light": return .light
        default: return nil
        }
    }

    func refresh() async {
        do {
            var req = URLRequest(url: Self.dataURL)
            req.cachePolicy = .reloadIgnoringLocalCacheData
            let (data, _) = try await URLSession.shared.data(for: req)
            let decoded = try JSONDecoder.calendar.decode(CalendarData.self, from: data)
            updatedAt = decoded.updatedAt
            syncNote = "آخر تحديث للبيانات: \(decoded.updatedAt)"
            tasks = merged(remote: decoded.tasks)
        } catch {
            syncNote = "ما وصلت للبيانات — عارض آخر نسخة محفوظة"
            if tasks.isEmpty { tasks = merged(remote: Self.seed) }
        }
        sideEffects()
    }

    func sideEffects() {
        WidgetSnapshot.write(tasks: tasks)
        Notifications.reschedule(tasks: tasks, lead: reminderLead)
        Notifications.setBadge(tasks.filter { !$0.done && $0.priority == .red }.count)
    }

    private func merged(remote: [TaskItem]) -> [TaskItem] {
        var all = (remote + localTasks.filter { lt in !remote.contains { $0.id == lt.id } })
            .filter { !deletedIDs.contains($0.id) }
        all = all.map { t in
            guard let o = overrides[t.id] else { return t }
            var t = t
            if let v = o.title { t.title = v }
            if let v = o.detail { t.detail = v }
            if let v = o.date { t.date = v }
            if let v = o.priority { t.priority = v }
            if let v = o.done { t.done = v }
            if let v = o.approved { t.approved = v }
            return t
        }
        return all.sorted { $0.date < $1.date }
    }

    // MARK: إجراءات البطاقة (محلية)
    func approve(_ task: TaskItem) { apply(task) { $0.approved = true; $0.priority = .yellow } }
    func markDone(_ task: TaskItem) { apply(task) { $0.done = true; $0.priority = .green } }
    func postpone(_ task: TaskItem, hours: Int = 24) {
        apply(task) { $0.date = $0.date.addingTimeInterval(TimeInterval(hours * 3600)) }
    }
    func reopen(_ task: TaskItem) { apply(task) { $0.done = false; $0.priority = .yellow } }
    func edit(_ task: TaskItem) { apply(task) { $0 = task } }

    private func apply(_ task: TaskItem, _ change: (inout TaskItem) -> Void) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        var t = tasks[i]; change(&t); tasks[i] = t
        tasks.sort { $0.date < $1.date }
        if localTasks.contains(where: { $0.id == t.id }) {
            localTasks = localTasks.map { $0.id == t.id ? t : $0 }
        } else {
            overrides[t.id] = LocalOverride(title: t.title, detail: t.detail, date: t.date,
                                            priority: t.priority, done: t.done, approved: t.approved)
        }
        saveLocal()
        sideEffects()
    }

    func add(title: String, detail: String, date: Date, priority: Priority, project: String, icon: String = "calendar") {
        let t = TaskItem(id: "local-\(UUID().uuidString)", title: title, detail: detail,
                         date: date, priority: priority, project: project, icon: icon)
        localTasks.append(t)
        tasks = merged(remote: tasks.filter { !$0.id.hasPrefix("local-") })
        saveLocal()
        sideEffects()
    }

    func delete(_ task: TaskItem) {
        localTasks.removeAll { $0.id == task.id }
        overrides[task.id] = nil
        deletedIDs.insert(task.id)
        tasks.removeAll { $0.id == task.id }
        saveLocal()
        sideEffects()
    }

    // MARK: حفظ محلي
    private func loadLocal() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: "overrides"),
           let v = try? JSONDecoder.calendar.decode([String: LocalOverride].self, from: data) { overrides = v }
        if let data = d.data(forKey: "localTasks"),
           let v = try? JSONDecoder.calendar.decode([TaskItem].self, from: data) { localTasks = v }
        if let v = d.array(forKey: "deletedIDs") as? [String] { deletedIDs = Set(v) }
    }
    private func saveLocal() {
        let d = UserDefaults.standard
        if let data = try? JSONEncoder.calendar.encode(overrides) { d.set(data, forKey: "overrides") }
        if let data = try? JSONEncoder.calendar.encode(localTasks) { d.set(data, forKey: "localTasks") }
        d.set(Array(deletedIDs), forKey: "deletedIDs")
    }

    // نسخة احتياطية عند أول تشغيل/انقطاع — نفس محتوى data.json عند الإطلاق.
    static let seed: [TaskItem] = [
        TaskItem(id: "nocturne-check-2026-12-29", title: "فحص فيديو النوم",
                 detail: "فحص Nocturne الطويل وأرقامه", date: CalendarStore.d("2026-12-29T10:00:00+03:00"),
                 priority: .red, project: "Nocturne Drift", icon: "moon.stars.fill"),
        TaskItem(id: "flopflip-sample-2026-12-30", title: "عيّنة FlopFlip",
                 detail: "حد الفيديو يتصفّر 9:25م — قول «اعمليها» وتنتج العيّنة للاعتماد",
                 date: CalendarStore.d("2026-12-30T21:30:00+03:00"),
                 priority: .red, project: "FlopFlip", icon: "play.rectangle.fill"),
        TaskItem(id: "leave-followup-2026-12-31", title: "متابعة طلب الإجازة",
                 detail: "إجازة 25 فبراير – 16 مارس 2027 لكيغالي، الاعتماد لسه منتظر",
                 date: CalendarStore.d("2026-12-31T09:00:00+03:00"),
                 priority: .orange, project: "الشغل", icon: "airplane"),
        TaskItem(id: "birthday-2027-01-04", title: "عيد ميلاد بيييبيي",
                 detail: "من 4 إلى 6 يناير — المفاجأة لسه ما اخترتها",
                 date: CalendarStore.d("2027-01-04T01:00:00+03:00"),
                 priority: .yellow, project: "شخصي", icon: "gift.fill"),
    ]
    static func d(_ s: String) -> Date { ISO8601DateFormatter().date(from: s) ?? Date() }
}

extension JSONDecoder {
    static var calendar: JSONDecoder {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }
}
extension JSONEncoder {
    static var calendar: JSONEncoder {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e
    }
}

enum Fmt {
    static func dayTitle(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar"); f.dateFormat = "EEEE d MMMM"
        return f.string(from: date)
    }
    static func time(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar"); f.dateFormat = "h:mm a"
        return f.string(from: date)
    }
    static func full(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar")
        f.timeZone = TimeZone(identifier: "Asia/Riyadh")
        f.dateFormat = "EEEE d MMMM yyyy — h:mm a"
        return f.string(from: date)
    }
    static func relative(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "ar"); f.unitsStyle = .full
        return f.localizedString(for: date, relativeTo: Date())
    }
    static func greeting() -> String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12: return "صباح الخير بابا"
        case 12..<17: return "نهارك سعيد بابا"
        case 17..<22: return "مساء الخير بابا"
        default: return "ليلة هادية بابا"
        }
    }
    static func monthTitle(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ar"); f.dateFormat = "MMMM yyyy"
        return f.string(from: date)
    }
}
