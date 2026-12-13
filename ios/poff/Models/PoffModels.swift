import Foundation
import SwiftUI

enum PoffColorway: String, CaseIterable, Codable, Identifiable {
    case black
    case white
    case red
    case pink
    case green
    case navy

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .black: return "Siyah"
        case .white: return "Beyaz"
        case .red:   return "Kırmızı"
        case .pink:  return "Pembe"
        case .green: return "Yeşil"
        case .navy:  return "Lacivert"
        }
    }

    var bodyColor: Color {
        switch self {
        case .black: return Color(red: 0.10, green: 0.105, blue: 0.12)
        case .white: return Color(red: 0.95, green: 0.95, blue: 0.94)
        case .red:   return Color(red: 0.79, green: 0.20, blue: 0.22)
        case .pink:  return Color(red: 0.91, green: 0.58, blue: 0.69)
        case .green: return Color(red: 0.18, green: 0.44, blue: 0.31)
        case .navy:  return Color(red: 0.11, green: 0.18, blue: 0.31)
        }
    }

    var edgeColor: Color {
        switch self {
        case .black: return Color(red: 0.22, green: 0.23, blue: 0.26)
        case .white: return Color(red: 0.82, green: 0.82, blue: 0.80)
        case .red:   return Color(red: 0.62, green: 0.14, blue: 0.16)
        case .pink:  return Color(red: 0.80, green: 0.45, blue: 0.58)
        case .green: return Color(red: 0.13, green: 0.33, blue: 0.23)
        case .navy:  return Color(red: 0.08, green: 0.13, blue: 0.23)
        }
    }

    var isLightSurface: Bool {
        self == .white || self == .pink
    }
}

enum PoffTheme: String, CaseIterable, Codable, Identifiable {
    case dark
    case light
    case system

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dark:   return "Koyu"
        case .light:  return "Açık"
        case .system: return "Sistem"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .dark:   return .dark
        case .light:  return .light
        case .system: return nil
        }
    }
}

struct AppPresetItem: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let tint: Color

    init(_ name: String, symbol: String, tint: Color) {
        self.id = name
        self.name = name
        self.symbol = symbol
        self.tint = tint
    }
}

struct AppPresetCategory: Identifiable {
    let id: String
    let title: String
    let icon: String
    let apps: [AppPresetItem]

    static let all: [AppPresetCategory] = [
        AppPresetCategory(
            id: "social",
            title: "Sosyal Medya",
            icon: "bubble.left.and.bubble.right.fill",
            apps: [
                AppPresetItem("Instagram", symbol: "camera.fill", tint: .pink),
                AppPresetItem("TikTok", symbol: "music.note", tint: .teal),
                AppPresetItem("X", symbol: "at", tint: .primary),
                AppPresetItem("Snapchat", symbol: "bolt.fill", tint: .yellow),
                AppPresetItem("Reddit", symbol: "text.bubble.fill", tint: .orange)
            ]
        ),
        AppPresetCategory(
            id: "video",
            title: "Video & Yayın",
            icon: "play.rectangle.fill",
            apps: [
                AppPresetItem("YouTube", symbol: "play.fill", tint: .red),
                AppPresetItem("Netflix", symbol: "film.fill", tint: .red),
                AppPresetItem("Twitch", symbol: "video.fill", tint: .purple),
                AppPresetItem("Kick", symbol: "tv.fill", tint: .green)
            ]
        ),
        AppPresetCategory(
            id: "other",
            title: "Oyun, Alışveriş & Web",
            icon: "bag.fill",
            apps: [
                AppPresetItem("Safari", symbol: "safari.fill", tint: .blue),
                AppPresetItem("Trendyol", symbol: "bag.fill", tint: .orange),
                AppPresetItem("Discord", symbol: "headphones", tint: .indigo),
                AppPresetItem("Oyunlar", symbol: "gamecontroller.fill", tint: .mint)
            ]
        )
    ]

    static func item(named name: String) -> AppPresetItem {
        for cat in all {
            if let found = cat.apps.first(where: { $0.name == name }) {
                return found
            }
        }
        return AppPresetItem(name, symbol: "app.fill", tint: .blue)
    }
}

struct FocusSchedule: Codable, Equatable {
    var isEnabled: Bool
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    /// 1 = Pzt ... 7 = Paz
    var weekdays: [Int]

    init(
        isEnabled: Bool = false,
        startHour: Int = 22,
        startMinute: Int = 30,
        endHour: Int = 7,
        endMinute: Int = 30,
        weekdays: [Int] = [1, 2, 3, 4, 5]
    ) {
        self.isEnabled = isEnabled
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.weekdays = weekdays
    }

    var formattedRange: String {
        String(format: "%02d:%02d – %02d:%02d", startHour, startMinute, endHour, endMinute)
    }

    static let weekdayLabels: [(Int, String)] = [
        (1, "Pt"), (2, "Sa"), (3, "Ça"), (4, "Pe"), (5, "Cu"), (6, "Ct"), (7, "Pz")
    ]
}

struct FocusMode: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var symbolName: String
    var description: String
    var previewAppNames: [String]
    var schedule: FocusSchedule?

    init(
        id: UUID = UUID(),
        name: String,
        symbolName: String,
        description: String,
        previewAppNames: [String] = [],
        schedule: FocusSchedule? = nil
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.description = description
        self.previewAppNames = previewAppNames
        self.schedule = schedule
    }

    static let defaults: [FocusMode] = [
        FocusMode(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            name: "Ders & Çalışma",
            symbolName: "laptopcomputer",
            description: "Sosyal medya ve video akışlarını susturur",
            previewAppNames: ["Instagram", "TikTok", "X", "YouTube"],
            schedule: FocusSchedule(isEnabled: false, startHour: 9, startMinute: 0, endHour: 17, endMinute: 0, weekdays: [1, 2, 3, 4, 5])
        ),
        FocusMode(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            name: "Uyku Modu",
            symbolName: "moon.stars.fill",
            description: "Gece yatakta kaydırmayı bitirir, aramalar açık kalır",
            previewAppNames: ["Instagram", "TikTok", "X", "YouTube", "Reddit", "Safari"],
            schedule: FocusSchedule(isEnabled: false, startHour: 23, startMinute: 0, endHour: 7, endMinute: 30, weekdays: [1, 2, 3, 4, 5, 6, 7])
        ),
        FocusMode(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            name: "Sosyal Detoks",
            symbolName: "leaf.fill",
            description: "Sadece dikkat dağıtan sosyal medyayı kapatır",
            previewAppNames: ["Instagram", "TikTok", "X"]
        )
    ]
}

enum UnlockMethod: String, Codable {
    case nfc
    case emergency
    case simulator

    var label: String {
        switch self {
        case .nfc:       return "poff NFC"
        case .emergency: return "Acil Kilit Açma"
        case .simulator: return "Direkt Dokunuş"
        }
    }
}

struct FocusSession: Identifiable, Codable, Equatable {
    let id: UUID
    let modeName: String
    let startedAt: Date
    let endedAt: Date
    let unlockedVia: UnlockMethod

    var durationSeconds: TimeInterval {
        max(0, endedAt.timeIntervalSince(startedAt))
    }

    var durationMinutes: Int {
        Int(durationSeconds / 60)
    }
}

struct PairedPoff: Codable, Equatable {
    let serialNumber: String
    var nickname: String
    var colorway: PoffColorway
    let pairedAt: Date
}
