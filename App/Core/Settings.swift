import SwiftUI

/// Clés des préférences locales (UserDefaults / @AppStorage).
enum SettingsKey {
    static let appearance = "gx.appearance"
    static let accent = "gx.accent"
    static let haptics = "gx.haptics"
    static let voiceReplies = "gx.voiceReplies"
    static let presence = "gx.presence"
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "Auto"
        case .light: return "Clair"
        case .dark: return "Sombre"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum AccentChoice: String, CaseIterable, Identifiable {
    case gesalt, blue, indigo, purple, pink, orange, green, graphite

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .gesalt: return GXBrand.violet
        case .blue: return .blue
        case .indigo: return .indigo
        case .purple: return .purple
        case .pink: return .pink
        case .orange: return .orange
        case .green: return .green
        case .graphite: return .gray
        }
    }

    var label: String {
        switch self {
        case .gesalt: return "Gesalt"
        case .blue: return "Bleu"
        case .indigo: return "Indigo"
        case .purple: return "Violet"
        case .pink: return "Rose"
        case .orange: return "Orange"
        case .green: return "Vert"
        case .graphite: return "Graphite"
        }
    }
}
