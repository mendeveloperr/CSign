import SwiftUI

// MARK: - Material 3 dark tokens

struct M3Palette: Equatable {
    var primary: Color
    var onPrimary: Color
    var primaryContainer: Color
    var onPrimaryContainer: Color
    var secondaryContainer: Color
    var onSecondaryContainer: Color
    var tertiary: Color
    var tertiaryContainer: Color
    var onTertiaryContainer: Color

    // Neutral surfaces (shared by all accents)
    var surface = Color(hex: 0x131316)
    var surfaceDim = Color(hex: 0x0E0E11)
    var surfaceContainerLowest = Color(hex: 0x0B0B0E)
    var surfaceContainerLow = Color(hex: 0x1B1B1F)
    var surfaceContainer = Color(hex: 0x1F1F23)
    var surfaceContainerHigh = Color(hex: 0x29292E)
    var surfaceContainerHighest = Color(hex: 0x343439)
    var onSurface = Color(hex: 0xE5E1E9)
    var onSurfaceVariant = Color(hex: 0xC7C5D0)
    var outline = Color(hex: 0x918F9A)
    var outlineVariant = Color(hex: 0x46464F)
    var error = Color(hex: 0xFFB4AB)
    var errorContainer = Color(hex: 0x93000A)
    var success = Color(hex: 0x8BD8A0)
}

enum M3Accent: String, CaseIterable, Identifiable {
    case lavender, ocean, mint, peach, rose

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lavender: return "Лаванда"
        case .ocean: return "Океан"
        case .mint: return "Мята"
        case .peach: return "Персик"
        case .rose: return "Роза"
        }
    }

    var palette: M3Palette {
        switch self {
        case .lavender:
            return M3Palette(primary: Color(hex: 0xCFBCFF), onPrimary: Color(hex: 0x381E72),
                             primaryContainer: Color(hex: 0x4F378A), onPrimaryContainer: Color(hex: 0xE9DDFF),
                             secondaryContainer: Color(hex: 0x4A4458), onSecondaryContainer: Color(hex: 0xE8DEF8),
                             tertiary: Color(hex: 0xEFB8C8), tertiaryContainer: Color(hex: 0x633B48),
                             onTertiaryContainer: Color(hex: 0xFFD8E4))
        case .ocean:
            return M3Palette(primary: Color(hex: 0xA4C9FF), onPrimary: Color(hex: 0x00315D),
                             primaryContainer: Color(hex: 0x004883), onPrimaryContainer: Color(hex: 0xD4E3FF),
                             secondaryContainer: Color(hex: 0x3B4858), onSecondaryContainer: Color(hex: 0xD7E3F8),
                             tertiary: Color(hex: 0xD7BDE4), tertiaryContainer: Color(hex: 0x533F5F),
                             onTertiaryContainer: Color(hex: 0xF3DAFF))
        case .mint:
            return M3Palette(primary: Color(hex: 0x7EDBB6), onPrimary: Color(hex: 0x003827),
                             primaryContainer: Color(hex: 0x00513A), onPrimaryContainer: Color(hex: 0x9AF7D1),
                             secondaryContainer: Color(hex: 0x344B41), onSecondaryContainer: Color(hex: 0xCEE9DB),
                             tertiary: Color(hex: 0xA6CCE0), tertiaryContainer: Color(hex: 0x254B5C),
                             onTertiaryContainer: Color(hex: 0xC2E8FD))
        case .peach:
            return M3Palette(primary: Color(hex: 0xFFB68F), onPrimary: Color(hex: 0x552100),
                             primaryContainer: Color(hex: 0x783200), onPrimaryContainer: Color(hex: 0xFFDBCA),
                             secondaryContainer: Color(hex: 0x5D4032), onSecondaryContainer: Color(hex: 0xFFDBCA),
                             tertiary: Color(hex: 0xD3C78E), tertiaryContainer: Color(hex: 0x4F4719),
                             onTertiaryContainer: Color(hex: 0xF0E3A7))
        case .rose:
            return M3Palette(primary: Color(hex: 0xFFB1C5), onPrimary: Color(hex: 0x5E1130),
                             primaryContainer: Color(hex: 0x7B2946), onPrimaryContainer: Color(hex: 0xFFD9E1),
                             secondaryContainer: Color(hex: 0x5B3F46), onSecondaryContainer: Color(hex: 0xFFD9E1),
                             tertiary: Color(hex: 0xF0BC95), tertiaryContainer: Color(hex: 0x5F4026),
                             onTertiaryContainer: Color(hex: 0xFFDCC4))
        }
    }
}

private struct M3PaletteKey: EnvironmentKey {
    static let defaultValue = M3Accent.lavender.palette
}

extension EnvironmentValues {
    var m3: M3Palette {
        get { self[M3PaletteKey.self] }
        set { self[M3PaletteKey.self] = newValue }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

// MARK: - Type scale (M3 roles, SF Rounded for a slightly iOS feel)

enum M3Font {
    static let displaySmall = Font.system(size: 34, weight: .semibold, design: .rounded)
    static let headlineMedium = Font.system(size: 28, weight: .semibold, design: .rounded)
    static let headlineSmall = Font.system(size: 24, weight: .semibold, design: .rounded)
    static let titleLarge = Font.system(size: 22, weight: .semibold, design: .rounded)
    static let titleMedium = Font.system(size: 16, weight: .semibold, design: .rounded)
    static let bodyLarge = Font.system(size: 16, weight: .regular)
    static let bodyMedium = Font.system(size: 14, weight: .regular)
    static let labelLarge = Font.system(size: 14, weight: .semibold, design: .rounded)
    static let labelMedium = Font.system(size: 12, weight: .semibold, design: .rounded)
}

// MARK: - Haptics

enum Haptics {
    static var enabled: Bool { UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true }

    static func tap() {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func success() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}
