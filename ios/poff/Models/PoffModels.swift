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
        case .black: return Color(red: 0.11, green: 0.115, blue: 0.13)
        case .white: return Color(red: 0.97, green: 0.97, blue: 0.96)
        case .red:   return Color(red: 0.78, green: 0.18, blue: 0.21)
        case .pink:  return Color(red: 0.92, green: 0.57, blue: 0.69)
        case .green: return Color(red: 0.16, green: 0.44, blue: 0.30)
        case .navy:  return Color(red: 0.11, green: 0.19, blue: 0.35)
        }
    }

    var edgeColor: Color {
        switch self {
        case .black: return Color(red: 0.24, green: 0.25, blue: 0.29)
        case .white: return Color(red: 0.83, green: 0.84, blue: 0.86)
        case .red:   return Color(red: 0.60, green: 0.12, blue: 0.15)
        case .pink:  return Color(red: 0.80, green: 0.43, blue: 0.56)
        case .green: return Color(red: 0.11, green: 0.32, blue: 0.21)
        case .navy:  return Color(red: 0.08, green: 0.14, blue: 0.26)
        }
    }

    var isLightSurface: Bool {
        self == .white || self == .pink
    }

    // MARK: - Tam Uygulama Tema Paleti (Seçilen poff rengine göre tüm ekranlar değişir)

    var preferredColorScheme: ColorScheme {
        switch self {
        case .white, .pink:
            return .light
        case .black, .red, .green, .navy:
            return .dark
        }
    }

    var canvasBackground: Color {
        switch self {
        case .black: return Color(red: 0.035, green: 0.038, blue: 0.045)
        case .white: return Color(red: 0.955, green: 0.960, blue: 0.970)
        case .red:   return Color(red: 0.095, green: 0.030, blue: 0.038)
        case .pink:  return Color(red: 0.990, green: 0.945, blue: 0.962)
        case .green: return Color(red: 0.028, green: 0.082, blue: 0.055)
        case .navy:  return Color(red: 0.030, green: 0.058, blue: 0.122)
        }
    }

    var cardBackground: Color {
        switch self {
        case .black: return Color(red: 0.085, green: 0.090, blue: 0.105)
        case .white: return Color.white
        case .red:   return Color(red: 0.155, green: 0.052, blue: 0.064)
        case .pink:  return Color.white
        case .green: return Color(red: 0.058, green: 0.140, blue: 0.098)
        case .navy:  return Color(red: 0.062, green: 0.108, blue: 0.205)
        }
    }

    var chipBackground: Color {
        switch self {
        case .black: return Color(red: 0.135, green: 0.145, blue: 0.170)
        case .white: return Color(red: 0.925, green: 0.933, blue: 0.948)
        case .red:   return Color(red: 0.225, green: 0.078, blue: 0.094)
        case .pink:  return Color(red: 0.975, green: 0.892, blue: 0.925)
        case .green: return Color(red: 0.095, green: 0.205, blue: 0.148)
        case .navy:  return Color(red: 0.102, green: 0.168, blue: 0.305)
        }
    }

    var cardBorder: Color {
        switch self {
        case .black: return Color.white.opacity(0.08)
        case .white: return Color.black.opacity(0.07)
        case .red:   return Color(red: 0.95, green: 0.32, blue: 0.36).opacity(0.20)
        case .pink:  return Color(red: 0.85, green: 0.36, blue: 0.54).opacity(0.18)
        case .green: return Color(red: 0.24, green: 0.78, blue: 0.48).opacity(0.20)
        case .navy:  return Color(red: 0.32, green: 0.56, blue: 0.98).opacity(0.22)
        }
    }

    var accentColor: Color {
        switch self {
        case .black: return Color(red: 0.145, green: 0.388, blue: 0.922)
        case .white: return Color(red: 0.100, green: 0.110, blue: 0.135)
        case .red:   return Color(red: 0.890, green: 0.220, blue: 0.250)
        case .pink:  return Color(red: 0.840, green: 0.325, blue: 0.515)
        case .green: return Color(red: 0.165, green: 0.655, blue: 0.395)
        case .navy:  return Color(red: 0.245, green: 0.515, blue: 0.980)
        }
    }

    var accentForeground: Color {
        .white
    }

    var auraColor: Color {
        switch self {
        case .black: return Color(red: 0.145, green: 0.388, blue: 0.922).opacity(0.16)
        case .white: return Color.black.opacity(0.05)
        case .red:   return Color(red: 0.890, green: 0.220, blue: 0.250).opacity(0.24)
        case .pink:  return Color(red: 0.880, green: 0.420, blue: 0.600).opacity(0.20)
        case .green: return Color(red: 0.165, green: 0.655, blue: 0.395).opacity(0.22)
        case .navy:  return Color(red: 0.245, green: 0.515, blue: 0.980).opacity(0.24)
        }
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
    var schedule: FocusSchedule?

    init(
        id: UUID = UUID(),
        name: String,
        symbolName: String,
        description: String,
        schedule: FocusSchedule? = nil
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.description = description
        self.schedule = schedule
    }

    static let defaults: [FocusMode] = [
        FocusMode(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            name: "Ders & Çalışma",
            symbolName: "laptopcomputer",
            description: "Çalışırken seçtiğin uygulamaları kilitler",
            schedule: FocusSchedule(isEnabled: false, startHour: 9, startMinute: 0, endHour: 17, endMinute: 0, weekdays: [1, 2, 3, 4, 5])
        ),
        FocusMode(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            name: "Uyku Modu",
            symbolName: "moon.stars.fill",
            description: "Gece seçtiğin uygulamaları kapatır",
            schedule: FocusSchedule(isEnabled: false, startHour: 23, startMinute: 0, endHour: 7, endMinute: 30, weekdays: [1, 2, 3, 4, 5, 6, 7])
        ),
        FocusMode(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            name: "Serbest Odak",
            symbolName: "leaf.fill",
            description: "Kendi seçtiğin uygulamalara özel kilit"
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
        case .simulator: return "Simülatör"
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
