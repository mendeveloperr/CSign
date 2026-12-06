import SwiftUI

@main
struct CSignApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.08).ignoresSafeArea()
            VStack(spacing: 12) {
                Image(systemName: "signature")
                    .font(.system(size: 48, weight: .medium))
                    .foregroundStyle(Color(red: 0.82, green: 0.74, blue: 1.0))
                Text("CSign")
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(.white)
            }
        }
    }
}
