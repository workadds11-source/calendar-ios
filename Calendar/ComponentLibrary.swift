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

struct TaskCard: View {
    @Environment(\.colorScheme) private var scheme
    let task: TaskItem
    let onApprove: () -> Void
    let onEdit: () -> Void
    let onDone: () -> Void
    let onPostpone: () -> Void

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
        }
        .padding(14)
        .background(Brand.surface(scheme),
                    in: RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous)
                .stroke(task.priority.color.opacity(0.25), lineWidth: 1)
        )
        .opacity(task.done ? 0.65 : 1)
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
