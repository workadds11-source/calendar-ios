import SwiftUI

// Branding Skill: مصدر واحد للهوية — ألوان/خطوط/زوايا لكل الشاشات والودجت.
enum Brand {
    static let appName = "كلندر الشغل"
    static let accent = Color(red: 0.05, green: 0.58, blue: 0.55)      // teal
    static let deep = Color(red: 0.04, green: 0.31, blue: 0.29)        // deep teal
    static let mint = Color(red: 0.85, green: 0.96, blue: 0.92)
    static let coral = Color(red: 0.96, green: 0.45, blue: 0.35)

    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.06, green: 0.09, blue: 0.12)
                        : Color(red: 0.94, green: 0.97, blue: 0.96)
    }
    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.11, green: 0.15, blue: 0.20) : .white
    }
    static func ink(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? .white : Color(red: 0.07, green: 0.20, blue: 0.19)
    }
    static func muted(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.65) : Color(red: 0.35, green: 0.48, blue: 0.47)
    }

    static let cardRadius: CGFloat = 20
    static let chipRadius: CGFloat = 12
    static let pagePadding: CGFloat = 16
}

// ألوان الحالة الثابتة عند مصعب: أحمر يحتاجه، برتقالي مراجعته، أصفر جارٍ، أخضر تم.
enum Priority: String, Codable, CaseIterable, Identifiable {
    case red, orange, yellow, green
    var id: String { rawValue }
    var label: String {
        switch self {
        case .red: return "مهم — يحتاجك"
        case .orange: return "مراجعتك"
        case .yellow: return "جارٍ"
        case .green: return "تم"
        }
    }
    var shortLabel: String {
        switch self {
        case .red: return "مهم"
        case .orange: return "مراجعتك"
        case .yellow: return "جارٍ"
        case .green: return "تم"
        }
    }
    var emoji: String {
        switch self {
        case .red: return "🔴"
        case .orange: return "🟠"
        case .yellow: return "🟡"
        case .green: return "🟢"
        }
    }
    var color: Color {
        switch self {
        case .red: return Color(red: 0.90, green: 0.22, blue: 0.21)
        case .orange: return Color(red: 0.95, green: 0.50, blue: 0.10)
        case .yellow: return Color(red: 0.90, green: 0.68, blue: 0.05)
        case .green: return Color(red: 0.13, green: 0.70, blue: 0.35)
        }
    }
}
