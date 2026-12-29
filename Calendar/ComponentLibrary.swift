import SwiftUI

// Library Skill: مكونات جاهزة تُركَّب في الشاشات — التنسيق هنا فقط،
// والألوان من Brand.swift فقط.
struct ThumbnailTile: View {
    let icon: String
    let priority: Priority
    var size: CGFloat = 52
    var body: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(priority.color.opacity(0.16))
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: icon)
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(priority.color)
            )
            .accessibilityHidden(true)
    }
}

struct PriorityBadge: View {
    let priority: Priority
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(priority.color).frame(width: 8, height: 8)
            Text(priority.shortLabel).font(.caption.weight(.semibold))
        }
        .foregroundStyle(priority.color)
        .padding(.horizontal, 9).padding(.vertical, 4)
        .background(priority.color.opacity(0.12), in: Capsule())
    }
}

struct ActionChip: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(color)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: Brand.chipRadius, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// مسار الرجوع لكايلا — بدون أسرار أو توكنات في التطبيق:
// الزر يفتح إيميلًا جاهزًا إلى بريد كايلا (mykila@muse.ai) بنص المهمة،
// ومصعب يضغط «إرسال» بنفسه. زر المشاركة يمرّر النص نفسه لأي تطبيق
// (واتساب/ميوز/إيميل). لا إرسال تلقائي ولا مزامنة ثنائية.
extension TaskItem {
    var kaylaMessage: String {
        var lines = ["كايلا، مهمة من كلندر الشغل:",
                     "العنوان: \(title)",
                     "الوقت: \(Fmt.full(date))",
                     "اللون: \(priority.emoji) \(priority.label)"]
        if !detail.isEmpty { lines.append("التفاصيل: \(detail)") }
        if !project.isEmpty { lines.append("المشروع: \(project)") }
        if done { lines.append("الحالة: تم") }
        else if approved { lines.append("الحالة: معتمدة") }
        lines.append("ضيفيها عندك وحدّثي الكلندر.")
        return lines.joined(separator: "\n")
    }
    var kaylaMailURL: URL? {
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = "mykila@muse.ai"
        c.queryItems = [URLQueryItem(name: "subject", value: "مهمة كلندر: \(title)"),
                        URLQueryItem(name: "body", value: kaylaMessage)]
        return c.url
    }
}

struct SendToKaylaButton: View {
    @Environment(\.openURL) private var openURL
    let task: TaskItem
    var body: some View {
        HStack(spacing: 8) {
            ActionChip(title: "أرسل لكايلا", icon: "paperplane.fill", color: Brand.accent) {
                if let url = task.kaylaMailURL { openURL(url) }
            }
            ShareLink(item: task.kaylaMessage) {
                Label("مشاركة", systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Brand.deep)
                    .background(Brand.mint.opacity(0.55),
                                in: RoundedRectangle(cornerRadius: Brand.chipRadius, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }
}

struct TaskCard: View {
    @Environment(\.colorScheme) private var scheme
    let task: TaskItem
    let onApprove: () -> Void
    let onEdit: () -> Void
    let onDone: () -> Void
    let onPostpone: () -> Void
    var onReopen: () -> Void = {}
    var onDelete: () -> Void = {}
    var onPostponeHours: (Int) -> Void = { _ in }

    private var isOverdue: Bool { !task.done && task.date < Date() }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ThumbnailTile(icon: task.icon, priority: task.priority)
                VStack(alignment: .leading, spacing: 3) {
                    Text(task.title)
                        .font(.headline)
                        .foregroundStyle(Brand.ink(scheme))
                        .strikethrough(task.done)
                    Text("\(Fmt.dayTitle(task.date)) — \(Fmt.time(task.date))")
                        .font(.subheadline)
                        .foregroundStyle(Brand.muted(scheme))
                    Label(Fmt.relative(task.date), systemImage: isOverdue ? "exclamationmark.circle.fill" : "clock")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isOverdue ? Priority.red.color : Brand.accent)
                    if !task.detail.isEmpty {
                        Text(task.detail)
                            .font(.subheadline)
                            .foregroundStyle(Brand.muted(scheme))
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
                PriorityBadge(priority: task.priority)
            }
            if !task.done {
                HStack(spacing: 8) {
                    ActionChip(title: task.approved ? "معتمدة" : "اعتماد",
                               icon: "checkmark.seal.fill", color: Brand.accent, action: onApprove)
                    ActionChip(title: "تعديل", icon: "pencil", color: Brand.muted(scheme), action: onEdit)
                    ActionChip(title: "تم", icon: "checkmark.circle.fill",
                               color: Priority.green.color, action: onDone)
                    ActionChip(title: "تأجيل", icon: "clock.arrow.circlepath",
                               color: Priority.orange.color, action: onPostpone)
                }
            }
            if task.done {
                ActionChip(title: "تراجع — رجّعها مفتوحة", icon: "arrow.uturn.backward",
                           color: Brand.muted(scheme), action: onReopen)
            }
            SendToKaylaButton(task: task)
        }
        .contextMenu {
            Button { onDone() } label: { Label("تم", systemImage: "checkmark.circle") }
            Menu {
                Button("بعد ساعة") { onPostponeHours(1) }
                Button("بكرة") { onPostponeHours(24) }
                Button("بعد أسبوع") { onPostponeHours(24 * 7) }
            } label: { Label("تأجيل", systemImage: "clock.arrow.circlepath") }
            Button(role: .destructive) { onDelete() } label: {
                Label("حذف من جوالي", systemImage: "trash")
            }
        }
        .padding(14)
        .background(Brand.surface(scheme),
                    in: RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous)
                .stroke(task.priority.color.opacity(0.25), lineWidth: 1)
        )
        .shadow(color: Brand.deep.opacity(scheme == .dark ? 0.25 : 0.08), radius: 10, y: 4)
        .opacity(task.done ? 0.65 : 1)
        .accessibilityElement(children: .contain)
    }
}

struct StatTile: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    let value: String
    let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline).foregroundStyle(Brand.muted(scheme))
            Text(value).font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Brand.surface(scheme),
                    in: RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous))
    }
}

struct EmptyState: View {
    @Environment(\.colorScheme) private var scheme
    let icon: String
    let title: String
    let subtitle: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 40)).foregroundStyle(Brand.accent)
            Text(title).font(.headline).foregroundStyle(Brand.ink(scheme))
            Text(subtitle).font(.subheadline).foregroundStyle(Brand.muted(scheme))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}

struct LegendRow: View {
    var body: some View {
        HStack(spacing: 14) {
            ForEach(Priority.allCases) { PriorityBadge(priority: $0) }
            Spacer(minLength: 0)
        }
    }
}


struct SectionHeader: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    var count: Int? = nil
    var body: some View {
        HStack(spacing: 8) {
            Text(title).font(.title3.bold()).foregroundStyle(Brand.ink(scheme))
            if let count {
                Text("\(count)").font(.caption.weight(.bold))
                    .padding(.horizontal, 8).padding(.vertical, 2)
                    .foregroundStyle(.white).background(Brand.accent, in: Capsule())
            }
            Spacer()
        }
        .padding(.top, 6)
    }
}

struct ProgressRing: View {
    let fraction: Double
    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.25), lineWidth: 8)
            Circle().trim(from: 0, to: max(0.02, min(1, fraction)))
                .stroke(.white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(fraction * 100))٪").font(.subheadline.weight(.bold)).foregroundStyle(.white)
        }
        .frame(width: 72, height: 72)
        .animation(.easeInOut, value: fraction)
    }
}

// بطاقة البطل في تبويب اليوم: تحية + أقرب مهمة + تقدم اليوم.
struct HeroCard: View {
    let next: TaskItem?
    let doneToday: Int
    let totalToday: Int
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(Fmt.greeting()).font(.title2.bold()).foregroundStyle(.white)
                if let next {
                    Text("اللي جاي: \(next.title)").font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.92)).lineLimit(2)
                    Text("\(Fmt.dayTitle(next.date)) — \(Fmt.time(next.date)) · \(Fmt.relative(next.date))")
                        .font(.caption).foregroundStyle(.white.opacity(0.8))
                } else {
                    Text("ما في مهام جاية — يومك فاضي").font(.subheadline)
                        .foregroundStyle(.white.opacity(0.92))
                }
            }
            Spacer(minLength: 0)
            ProgressRing(fraction: totalToday == 0 ? 1 : Double(doneToday) / Double(totalToday))
        }
        .padding(18)
        .background(
            LinearGradient(colors: [Brand.deep, Brand.accent],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Brand.deep.opacity(0.3), radius: 14, y: 6)
    }
}
