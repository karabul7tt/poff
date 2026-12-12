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

struct FocusSchedule: Codable, Equatable {
    var isEnabled: Bool
    var startHour: Int
    var startMinute: Int

    var formattedTime: String {
        String(format: "%02d:%02d", startHour, startMinute)
    }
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
            description: "Sosyal medya ve video uygulamalarını kilitler",
            previewAppNames: ["Instagram", "TikTok", "X", "YouTube"],
            schedule: FocusSchedule(isEnabled: false, startHour: 9, startMinute: 0)
        ),
        FocusMode(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            name: "Uyku Modu",
            symbolName: "moon.stars.fill",
            description: "Gece yatakta kaydırmayı bitirir, aramalar açık kalır",
            previewAppNames: ["Instagram", "TikTok", "X", "YouTube", "Reddit", "Safari"],
            schedule: FocusSchedule(isEnabled: false, startHour: 23, startMinute: 30)
        ),
        FocusMode(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            name: "Sosyal Detoks",
            symbolName: "leaf.fill",
            description: "Sadece dikkat dağıtan sosyal akışları susturur",
            previewAppNames: ["Instagram", "TikTok", "X"]
        )
    ]

    static let catalogPreviewApps: [String] = [
        "Instagram", "TikTok", "X", "YouTube", "Reddit",
        "Safari", "Trendyol", "Netflix", "Twitch", "Discord"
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
