import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.m3) private var p

    var body: some View {
        ZStack(alignment: .bottom) {
            p.surface.ignoresSafeArea()

            Group {
                switch model.tab {
                case .home: NavigationStack { HomeView() }
                case .sign: NavigationStack { SignView() }
                case .settings: NavigationStack { SettingsView() }
                }
            }
            .transition(.opacity)

            M3NavigationBar(selection: $model.tab)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

/// Material 3 navigation bar with the pill indicator, floating like an iOS tab bar.
struct M3NavigationBar: View {
    @Environment(\.m3) private var p
    @Binding var selection: AppTab
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Button {
                    guard selection != tab else { return }
                    Haptics.tap()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.78)) { selection = tab }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if selection == tab {
                                Capsule()
                                    .fill(p.secondaryContainer)
                                    .matchedGeometryEffect(id: "pill", in: ns)
                            }
                            Image(systemName: selection == tab ? tab.iconSelected : tab.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(selection == tab ? p.onSecondaryContainer : p.onSurfaceVariant)
                        }
                        .frame(width: 64, height: 32)

                        Text(tab.title)
                            .font(M3Font.labelMedium)
                            .foregroundStyle(selection == tab ? p.onSurface : p.onSurfaceVariant)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 8)
        .background {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(p.surfaceContainer.opacity(0.82))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(p.outlineVariant.opacity(0.5), lineWidth: 0.5)
                )
                .shadow(color: .black.opacity(0.35), radius: 20, y: 8)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }
}
