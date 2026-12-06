import SwiftUI

@main
struct CSignApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var logger = AppLogger.shared
    @StateObject private var installer = Installer.shared

    var body: some Scene {
        WindowGroup {
            ZStack {
                if model.onboarded {
                    RootView()
                        .transition(.opacity.combined(with: .scale(scale: 1.02)))
                } else {
                    OnboardingView()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.45), value: model.onboarded)
            .environmentObject(model)
            .environmentObject(logger)
            .environmentObject(installer)
            .environment(\.m3, model.palette)
            .environment(\.m3Style, model.style)
            .onOpenURL { model.handleOpen($0) }
            .tint(model.palette.primary)
            .preferredColorScheme(.dark)
            .onAppear {
                AppLogger.shared.log("CSign запущен (\(Bundle.main.versionString))")
            }
        }
    }
}

extension Bundle {
    var versionString: String {
        let v = infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let b = infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "v\(v) (\(b))"
    }
}
