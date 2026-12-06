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
    case indigo, sky, teal, forest, lemon, coral, ruby, grape, mono

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lavender: return "Лаванда"
        case .ocean: return "Океан"
        case .mint: return "Мята"
        case .peach: return "Персик"
        case .rose: return "Роза"
        case .indigo: return "Индиго"
        case .sky: return "Небо"
        case .teal: return "Бирюза"
        case .forest: return "Лес"
        case .lemon: return "Лимон"
        case .coral: return "Коралл"
        case .ruby: return "Рубин"
        case .grape: return "Виноград"
        case .mono: return "Графит"
        }
    }

    private static func make(_ primary: UInt32, _ onPrimary: UInt32, _ container: UInt32, _ onContainer: UInt32,
                             _ secContainer: UInt32, _ onSecContainer: UInt32,
                             _ tertiary: UInt32, _ tertContainer: UInt32, _ onTertContainer: UInt32) -> M3Palette {
        M3Palette(primary: Color(hex: primary), onPrimary: Color(hex: onPrimary),
                  primaryContainer: Color(hex: container), onPrimaryContainer: Color(hex: onContainer),
                  secondaryContainer: Color(hex: secContainer), onSecondaryContainer: Color(hex: onSecContainer),
                  tertiary: Color(hex: tertiary), tertiaryContainer: Color(hex: tertContainer),
                  onTertiaryContainer: Color(hex: onTertContainer))
    }

    var palette: M3Palette {
        switch self {
        case .indigo: return Self.make(0xBAC3FF, 0x08218A, 0x2A3B9F, 0xDEE0FF, 0x424659, 0xDFE1F9, 0xE4BAD9, 0x5C3D58, 0xFFD7F5)
        case .sky: return Self.make(0x8CCDFF, 0x00344F, 0x004B70, 0xCAE6FF, 0x374955, 0xD3E5F5, 0xCEC0E8, 0x4C4165, 0xEBDCFF)
        case .teal: return Self.make(0x53DBC9, 0x003731, 0x005048, 0x74F8E5, 0x334B47, 0xCCE8E2, 0xADCAE6, 0x2D4960, 0xCCE5FF)
        case .forest: return Self.make(0x88D982, 0x003A03, 0x1A5317, 0xA3F69C, 0x3A4B37, 0xD5E8CF, 0xA0CFD4, 0x1F4D52, 0xBCEBF0)
        case .lemon: return Self.make(0xD9C846, 0x373100, 0x504700, 0xF6E463, 0x4B4733, 0xE9E2C8, 0xA6D0B5, 0x274E39, 0xC2ECD1)
        case .coral: return Self.make(0xFFB59D, 0x5D1900, 0x7F2B0F, 0xFFDBD0, 0x5D4037, 0xFFDBD0, 0xD8C58D, 0x52461A, 0xF5E1A7)
        case .ruby: return Self.make(0xFFB3B0, 0x680010, 0x8F1A22, 0xFFDAD7, 0x5C3F3D, 0xFFDAD7, 0xE2C28C, 0x594319, 0xFFDEA6)
        case .grape: return Self.make(0xEBB2FF, 0x520071, 0x702A8C, 0xF8D8FF, 0x52405A, 0xF2DCF8, 0xF5B7B6, 0x663B3B, 0xFFDAD9)
        case .mono: return Self.make(0xE3E2E6, 0x2F3033, 0x46474A, 0xE3E2E6, 0x45474A, 0xE1E2E6, 0xC8C6CA, 0x47464A, 0xE4E1E6)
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

// MARK: - Interface styles

/// Surface family: neutral dark, true-black AMOLED, or surfaces tinted by the accent.
enum M3SurfaceStyle: String, CaseIterable, Identifiable {
    case dark, amoled, tinted
    var id: String { rawValue }
    var title: String {
        switch self {
        case .dark: return "Тёмная"
        case .amoled: return "AMOLED"
        case .tinted: return "Тонированная"
        }
    }
    var subtitle: String {
        switch self {
        case .dark: return "Нейтральные серые поверхности"
        case .amoled: return "Чистый чёрный, экономит заряд OLED"
        case .tinted: return "Поверхности с оттенком акцента"
        }
    }
}

/// Shape language for icons, avatars and accents.
enum M3ShapeStyle: String, CaseIterable, Identifiable {
    case expressive, rounded, circle
    var id: String { rawValue }
    var title: String {
        switch self {
        case .expressive: return "Экспрессивные"
        case .rounded: return "Скруглённые"
        case .circle: return "Круглые"
        }
    }
}

struct M3Style: Equatable {
    var shapes: M3ShapeStyle = .expressive
    var isExpressive: Bool { shapes == .expressive }
}

private struct M3StyleKey: EnvironmentKey {
    static let defaultValue = M3Style()
}

extension M3Palette {
    func with(surface style: M3SurfaceStyle) -> M3Palette {
        var p = self
        switch style {
        case .dark:
            break
        case .amoled:
            p.surface = .black
            p.surfaceDim = .black
            p.surfaceContainerLowest = .black
            p.surfaceContainerLow = Color(hex: 0x0E0E10)
            p.surfaceContainer = Color(hex: 0x141416)
            p.surfaceContainerHigh = Color(hex: 0x1C1C1F)
            p.surfaceContainerHighest = Color(hex: 0x26262A)
        case .tinted:
            p.surface = Color.mix(p.surface, primary, 0.05)
            p.surfaceDim = Color.mix(p.surfaceDim, primary, 0.04)
            p.surfaceContainerLowest = Color.mix(p.surfaceContainerLowest, primary, 0.03)
            p.surfaceContainerLow = Color.mix(p.surfaceContainerLow, primary, 0.07)
            p.surfaceContainer = Color.mix(p.surfaceContainer, primary, 0.09)
            p.surfaceContainerHigh = Color.mix(p.surfaceContainerHigh, primary, 0.11)
            p.surfaceContainerHighest = Color.mix(p.surfaceContainerHighest, primary, 0.13)
            p.outlineVariant = Color.mix(p.outlineVariant, primary, 0.15)
        }
        return p
    }
}

extension Color {
    static func mix(_ a: Color, _ b: Color, _ t: CGFloat) -> Color {
        var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        UIColor(a).getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        UIColor(b).getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return Color(.sRGB, red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t,
                     blue: b1 + (b2 - b1) * t, opacity: a1 + (a2 - a1) * t)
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

    var m3Style: M3Style {
        get { self[M3StyleKey.self] }
        set { self[M3StyleKey.self] = newValue }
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
