import SwiftUI

// MARK: - Material 3 Expressive shape library

/// Polar "blob" shape: r(θ) = R · (1 + a · cos(nθ)).
/// Covers the M3 cookie / clover / flower / sunny family, and morphs between lobe counts.
struct M3PolarShape: Shape {
    var lobes: Double
    var amplitude: Double
    var rotation: Double = 0          // degrees
    var morphTo: Double? = nil        // second lobe count to blend into
    var morph: Double = 0             // 0…1

    var animatableData: AnimatablePair<AnimatablePair<Double, Double>, Double> {
        get { AnimatablePair(AnimatablePair(amplitude, rotation), morph) }
        set {
            amplitude = newValue.first.first
            rotation = newValue.first.second
            morph = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let maxR = min(rect.width, rect.height) / 2
        let base = maxR / (1 + abs(amplitude))
        let rot = rotation * .pi / 180
        let steps = 240
        var path = Path()
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            var wave = cos(lobes * t)
            if let n2 = morphTo { wave = wave * (1 - morph) + cos(n2 * t) * morph }
            let r = base * (1 + amplitude * wave)
            let p = CGPoint(x: c.x + CGFloat(r * cos(t + rot)), y: c.y + CGFloat(r * sin(t + rot)))
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }
}

enum M3ShapeKind: String, CaseIterable, Identifiable {
    case cookie4, cookie6, cookie9, cookie12, clover, flower, sunny, burst, circle

    var id: String { rawValue }

    var shape: M3PolarShape {
        switch self {
        case .cookie4: return M3PolarShape(lobes: 4, amplitude: 0.08, rotation: 45)
        case .cookie6: return M3PolarShape(lobes: 6, amplitude: 0.07, rotation: 30)
        case .cookie9: return M3PolarShape(lobes: 9, amplitude: 0.055, rotation: -90)
        case .cookie12: return M3PolarShape(lobes: 12, amplitude: 0.045)
        case .clover: return M3PolarShape(lobes: 4, amplitude: 0.2, rotation: 45)
        case .flower: return M3PolarShape(lobes: 6, amplitude: 0.14, rotation: -90)
        case .sunny: return M3PolarShape(lobes: 8, amplitude: 0.08)
        case .burst: return M3PolarShape(lobes: 12, amplitude: 0.1)
        case .circle: return M3PolarShape(lobes: 1, amplitude: 0)
        }
    }

    /// Stable pseudo-random shape for a given key (icon name etc).
    static func forKey(_ key: String) -> M3ShapeKind {
        let pool: [M3ShapeKind] = [.cookie9, .cookie6, .clover, .flower, .sunny, .cookie4, .cookie12]
        let sum = key.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return pool[sum % pool.count]
    }
}

/// Shape used for badges/avatars according to the chosen shape language.
func m3BadgeShape(_ style: M3Style, key: String, size: CGFloat) -> AnyShape {
    switch style.shapes {
    case .expressive: return AnyShape(M3ShapeKind.forKey(key).shape)
    case .rounded: return AnyShape(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    case .circle: return AnyShape(Circle())
    }
}

// MARK: - Loading indicator (M3 Expressive)

/// Morphing, rotating shape loader — the M3 Expressive loading indicator.
struct M3LoadingIndicator: View {
    @Environment(\.m3) private var p
    var size: CGFloat = 48
    var contained = false
    private let sequence: [Double] = [9, 4, 6, 12, 5]

    var body: some View {
        TimelineView(.animation) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let phase = t / 0.85
            let index = Int(phase) % sequence.count
            let f = phase - floor(phase)
            let eased = f < 0.5 ? 2 * f * f : 1 - pow(-2 * f + 2, 2) / 2
            M3PolarShape(lobes: sequence[index],
                         amplitude: 0.12,
                         rotation: t * 140,
                         morphTo: sequence[(index + 1) % sequence.count],
                         morph: eased)
                .fill(contained ? p.onPrimaryContainer : p.primary)
                .frame(width: size * 0.62, height: size * 0.62)
                .frame(width: size, height: size)
                .background(contained ? p.primaryContainer : .clear, in: Circle())
        }
    }
}

// MARK: - Decorative shape cluster

struct M3ShapeCluster: View {
    @Environment(\.m3) private var p
    @State private var spin = false

    var body: some View {
        ZStack {
            M3ShapeKind.cookie12.shape
                .fill(p.primaryContainer.opacity(0.9))
                .frame(width: 120, height: 120)
                .rotationEffect(.degrees(spin ? 360 : 0))
                .offset(x: 34, y: -18)
            M3ShapeKind.clover.shape
                .fill(p.tertiaryContainer)
                .frame(width: 70, height: 70)
                .rotationEffect(.degrees(spin ? -360 : 0))
                .offset(x: -30, y: 30)
            M3ShapeKind.sunny.shape
                .fill(p.secondaryContainer)
                .frame(width: 44, height: 44)
                .rotationEffect(.degrees(spin ? 360 : 0))
                .offset(x: -44, y: -40)
        }
        .frame(width: 170, height: 150)
        .onAppear {
            withAnimation(.linear(duration: 40).repeatForever(autoreverses: false)) { spin = true }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Switch

/// M3 switch: 52×32 track, thumb grows when on and shows a check icon.
struct M3SwitchStyle: ToggleStyle {
    @Environment(\.m3) private var p

    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer(minLength: 0)
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule()
                    .fill(configuration.isOn ? p.primary : p.surfaceContainerHighest)
                    .overlay(Capsule().stroke(configuration.isOn ? .clear : p.outline, lineWidth: 2))
                Circle()
                    .fill(configuration.isOn ? p.onPrimary : p.outline)
                    .frame(width: configuration.isOn ? 24 : 16, height: configuration.isOn ? 24 : 16)
                    .overlay(
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(p.primary)
                            .opacity(configuration.isOn ? 1 : 0)
                    )
                    .padding(.horizontal, configuration.isOn ? 4 : 8)
            }
            .frame(width: 52, height: 32)
            .contentShape(Capsule())
            .onTapGesture {
                Haptics.tap()
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { configuration.isOn.toggle() }
            }
        }
    }
}

extension ToggleStyle where Self == M3SwitchStyle {
    static var m3: M3SwitchStyle { M3SwitchStyle() }
}

// MARK: - Segmented button

struct M3SegmentedButton<Value: Hashable>: View {
    @Environment(\.m3) private var p
    var options: [(Value, String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { i, item in
                let selected = item.0 == selection
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selection = item.0 }
                } label: {
                    HStack(spacing: 6) {
                        if selected { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)) }
                        Text(item.1).font(M3Font.labelLarge).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .foregroundStyle(selected ? p.onSecondaryContainer : p.onSurface)
                    .background(selected ? p.secondaryContainer : .clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if i < options.count - 1 {
                    Rectangle().fill(p.outline).frame(width: 1)
                }
            }
        }
        .clipShape(Capsule())
        .overlay(Capsule().stroke(p.outline, lineWidth: 1))
    }
}

// MARK: - Extended FAB

struct M3ExtendedFAB: View {
    @Environment(\.m3) private var p
    var icon: String
    var title: String
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap(); action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold))
                Text(title).font(M3Font.labelLarge)
            }
            .foregroundStyle(p.onPrimaryContainer)
            .padding(.horizontal, 20)
            .frame(height: 56)
            .background(p.primaryContainer, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
        }
        .buttonStyle(M3PressStyle())
    }
}
