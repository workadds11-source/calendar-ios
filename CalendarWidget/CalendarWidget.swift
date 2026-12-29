import SwiftUI
import WidgetKit

struct Snap: Codable {
    var nextTitle: String
    var nextDetail: String
    var nextDate: Date?
    var todayCount: Int
    var needsCount: Int
    var updatedAt: Date
}

struct RemoteTask: Codable {
    var title: String
    var date: Date
    var priority: String
    var done: Bool?
}
struct RemoteData: Codable { var tasks: [RemoteTask] }

struct Entry: TimelineEntry {
    var date: Date
    var snap: Snap
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: Date(), snap: Snap(nextTitle: "فحص فيديو النوم",
                                       nextDetail: "اليوم — 10:00 ص",
                                       nextDate: nil, todayCount: 1, needsCount: 1, updatedAt: Date()))
    }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        Task { completion(Entry(date: Date(), snap: await load())) }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        Task {
            let entry = Entry(date: Date(), snap: await load())
            completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(3600))))
        }
    }

    // أولاً لقطة التطبيق عبر App Group، وإن فشلت تحت التوقيع نقرأ data.json مباشرة.
    func load() async -> Snap {
        let decoder = JSONDecoder(); decoder.dateDecodingStrategy = .iso8601
        if let defaults = UserDefaults(suiteName: "group.com.mosab.calendar"),
           let data = defaults.data(forKey: "widgetSnapshot"),
           let snap = try? decoder.decode(Snap.self, from: data) {
            return snap
        }
        if let url = URL(string: "https://raw.githubusercontent.com/workadds11-source/calendar-ios/main/data.json"),
           let (data, _) = try? await URLSession.shared.data(from: url),
           let remote = try? decoder.decode(RemoteData.self, from: data) {
            let open = remote.tasks.filter { !($0.done ?? false) }.sorted { $0.date < $1.date }
            let next = open.first { $0.date >= Date().addingTimeInterval(-3600) } ?? open.first
            let f = DateFormatter(); f.locale = Locale(identifier: "ar"); f.dateFormat = "EEEE d MMMM — h:mm a"
            return Snap(nextTitle: next?.title ?? "ما في مهام جاية",
                        nextDetail: next.map { f.string(from: $0.date) } ?? "يومك فاضي",
                        nextDate: next?.date,
                        todayCount: open.filter { Calendar.current.isDateInToday($0.date) }.count,
                        needsCount: open.filter { $0.priority == "red" }.count,
                        updatedAt: Date())
        }
        return Snap(nextTitle: "كلندر الشغل", nextDetail: "افتح التطبيق للتحديث",
                    nextDate: nil, todayCount: 0, needsCount: 0, updatedAt: Date())
    }
}

struct CalendarWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: Entry
    private let accent = Color(red: 0.05, green: 0.58, blue: 0.55)
    private let red = Color(red: 0.90, green: 0.22, blue: 0.21)

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Text("\(entry.snap.todayCount)").font(.title3.bold())
                    Text("اليوم").font(.caption2)
                }
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.snap.nextTitle).font(.headline).lineLimit(1)
                Text(entry.snap.nextDetail).font(.caption).lineLimit(1)
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "calendar").foregroundStyle(accent)
                    Text("اللي جاي عليك").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    if entry.snap.needsCount > 0 {
                        Text("يحتاجك \(entry.snap.needsCount)")
                            .font(.caption.weight(.bold)).foregroundStyle(red)
                    }
                }
                Text(entry.snap.nextTitle).font(.headline).lineLimit(2)
                Text(entry.snap.nextDetail).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                if family == .systemMedium {
                    Text("مهام اليوم: \(entry.snap.todayCount)")
                        .font(.caption).foregroundStyle(accent)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .environment(\.layoutDirection, .rightToLeft)
        }
    }
}

struct CalendarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CalendarWidget", provider: Provider()) { entry in
            CalendarWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("كلندر الشغل")
        .description("أقرب مهمة وعدد مهام اليوم")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }
}

@main
struct CalendarWidgetBundle: WidgetBundle {
    var body: some Widget { CalendarWidget() }
}
