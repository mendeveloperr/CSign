import SwiftUI

// MARK: - Cards

enum M3CardLevel {
    case low, standard, high, highest, primary, tertiary
}

struct M3CardModifier: ViewModifier {
    @Environment(\.m3) private var p
    var level: M3CardLevel
    var radius: CGFloat
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    private var background: Color {
        switch level {
        case .low: return p.surfaceContainerLow
        case .standard: return p.surfaceContainer
        case .high: return p.surfaceContainerHigh
        case .highest: return p.surfaceContainerHighest
        case .primary: return p.primaryContainer
        case .tertiary: return p.tertiaryContainer
        }
    }
}

extension View {
    func m3Card(_ level: M3CardLevel = .standard, radius: CGFloat = 24, padding: CGFloat = 16) -> some View {
        modifier(M3CardModifier(level: level, radius: radius, padding: padding))
    }
}

// MARK: - Buttons

enum M3ButtonKind { case filled, tonal, outlined, text }

struct M3ButtonStyle: ButtonStyle {
    @Environment(\.m3) private var p
    @Environment(\.isEnabled) private var isEnabled
    var kind: M3ButtonKind = .filled
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(M3Font.labelLarge)
            .padding(.horizontal, 24)
            .frame(height: 50)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .foregroundStyle(foreground)
            .background(background, in: Capsule())
            .overlay(kind == .outlined ? Capsule().stroke(p.outline, lineWidth: 1) : nil)
            .opacity(isEnabled ? 1 : 0.38)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? 0.06 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch kind {
        case .filled: return p.onPrimary
        case .tonal: return p.onSecondaryContainer
        case .outlined, .text: return p.primary
        }
    }

    private var background: Color {
        switch kind {
        case .filled: return p.primary
        case .tonal: return p.secondaryContainer
        case .outlined, .text: return .clear
        }
    }
}

extension View {
    func m3Button(_ kind: M3ButtonKind = .filled, fullWidth: Bool = false) -> some View {
        buttonStyle(M3ButtonStyle(kind: kind, fullWidth: fullWidth))
    }
}

/// Pressable surface for whole cards / rows.
struct M3PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

// MARK: - Icon badge

struct M3IconBadge: View {
    @Environment(\.m3) private var p
    @Environment(\.m3Style) private var style
    var systemName: String
    var tint: Color?
    var background: Color?
    var size: CGFloat = 40
    var shape: M3ShapeKind?

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * (style.isExpressive ? 0.4 : 0.45), weight: .semibold))
            .foregroundStyle(tint ?? p.onSecondaryContainer)
            .frame(width: size, height: size)
            .background(background ?? p.secondaryContainer, in: badgeShape)
    }

    private var badgeShape: AnyShape {
        if let shape, style.isExpressive { return AnyShape(shape.shape) }
        return m3BadgeShape(style, key: systemName, size: size)
    }
}

// MARK: - List row

struct M3Row<Trailing: View>: View {
    @Environment(\.m3) private var p
    var icon: String
    var title: String
    var subtitle: String?
    var iconTint: Color?
    var iconBackground: Color?
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 14) {
            M3IconBadge(systemName: icon, tint: iconTint, background: iconBackground)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(M3Font.titleMedium)
                    .foregroundStyle(p.onSurface)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(M3Font.bodyMedium)
                        .foregroundStyle(p.onSurfaceVariant)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
    }
}

extension M3Row where Trailing == M3Chevron {
    init(icon: String, title: String, subtitle: String? = nil, iconTint: Color? = nil, iconBackground: Color? = nil) {
        self.init(icon: icon, title: title, subtitle: subtitle, iconTint: iconTint, iconBackground: iconBackground) { M3Chevron() }
    }
}

struct M3Chevron: View {
    @Environment(\.m3) private var p
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(p.outline)
    }
}

/// Grouped container (iOS-like inset group, M3 colours).
struct M3Group<Content: View>: View {
    @Environment(\.m3) private var p
    var title: String?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title)
                    .font(M3Font.labelLarge)
                    .foregroundStyle(p.primary)
                    .padding(.horizontal, 20)
            }
            VStack(spacing: 0) { content() }
                .padding(.vertical, 6)
                .background(p.surfaceContainer, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }
}

struct M3Divider: View {
    @Environment(\.m3) private var p
    var body: some View {
        Rectangle().fill(p.outlineVariant.opacity(0.6)).frame(height: 0.5).padding(.leading, 70)
    }
}

// MARK: - Chip

struct M3Chip: View {
    @Environment(\.m3) private var p
    var text: String
    var icon: String?
    var selected = false
    var tint: Color?

    var body: some View {
        HStack(spacing: 6) {
            if let icon { Image(systemName: icon).font(.system(size: 12, weight: .bold)) }
            Text(text).font(M3Font.labelMedium)
        }
        .padding(.horizontal, 12)
        .frame(height: 30)
        .foregroundStyle(tint ?? (selected ? p.onSecondaryContainer : p.onSurfaceVariant))
        .background(selected ? p.secondaryContainer : Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(selected ? nil : RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(p.outlineVariant, lineWidth: 1))
    }
}

// MARK: - Text field

struct M3TextField: View {
    @Environment(\.m3) private var p
    var label: String
    @Binding var text: String
    var icon: String?
    var secure = false
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 12) {
            if let icon {
                Image(systemName: icon).foregroundStyle(focused ? p.primary : p.onSurfaceVariant)
            }
            Group {
                if secure {
                    SecureField("", text: $text, prompt: Text(label).foregroundColor(p.onSurfaceVariant))
                } else {
                    TextField("", text: $text, prompt: Text(label).foregroundColor(p.onSurfaceVariant))
                }
            }
            .focused($focused)
            .font(M3Font.bodyLarge)
            .foregroundStyle(p.onSurface)
            .tint(p.primary)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(p.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(focused ? p.primary : Color.clear, lineWidth: 2)
        )
        .animation(.easeOut(duration: 0.15), value: focused)
    }
}

// MARK: - Screen scaffold

struct M3Screen<Content: View>: View {
    @Environment(\.m3) private var p
    var title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) { content() }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .background(p.surface.ignoresSafeArea())
        .navigationTitle(title)
        .toolbarBackground(p.surface, for: .navigationBar)
    }
}

// MARK: - Linear progress

struct M3LinearProgress: View {
    @Environment(\.m3) private var p
    var value: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(p.secondaryContainer)
                Capsule().fill(p.primary)
                    .frame(width: max(6, geo.size.width * min(max(value, 0), 1)))
                    .animation(.easeInOut(duration: 0.3), value: value)
            }
        }
        .frame(height: 6)
    }
}
