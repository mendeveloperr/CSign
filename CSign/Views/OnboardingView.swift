import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.m3) private var p
    @State private var page = 0
    @State private var name = ""
    @State private var appear = false

    var body: some View {
        ZStack {
            p.surface.ignoresSafeArea()
            backgroundGlow

            VStack(spacing: 0) {
                TabView(selection: $page) {
                    welcome.tag(0)
                    features.tag(1)
                    nameStep.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                footer
            }
        }
        .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.8)) { appear = true } }
    }

    // MARK: Pages

    private var welcome: some View {
        VStack(spacing: 28) {
            Spacer()
            ZStack {
                M3ShapeKind.cookie12.shape
                    .fill(p.primaryContainer)
                    .frame(width: 168, height: 168)
                    .rotationEffect(.degrees(appear ? 30 : -40))
                M3ShapeKind.cookie9.shape
                    .fill(p.primary)
                    .frame(width: 136, height: 136)
                    .rotationEffect(.degrees(appear ? -12 : 20))
                M3ShapeKind.clover.shape
                    .fill(p.tertiary)
                    .frame(width: 40, height: 40)
                    .offset(x: 70, y: -64)
                    .rotationEffect(.degrees(appear ? 0 : -90))
                M3ShapeKind.sunny.shape
                    .fill(p.secondaryContainer)
                    .frame(width: 30, height: 30)
                    .offset(x: -76, y: 60)
                Image(systemName: "signature")
                    .font(.system(size: 56, weight: .semibold))
                    .foregroundStyle(p.onPrimary)
            }
            .scaleEffect(appear ? 1 : 0.6)
            .opacity(appear ? 1 : 0)

            VStack(spacing: 12) {
                Text("Добро пожаловать\nв CSign")
                    .font(M3Font.displaySmall)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(p.onSurface)
                Text("Подписывайте и устанавливайте IPA прямо на iPhone, без компьютера.")
                    .font(M3Font.bodyLarge)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(p.onSurfaceVariant)
                    .padding(.horizontal, 32)
            }
            .offset(y: appear ? 0 : 20)
            .opacity(appear ? 1 : 0)
            Spacer()
            Spacer()
        }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            Text("Что умеет CSign")
                .font(M3Font.headlineMedium)
                .foregroundStyle(p.onSurface)
                .padding(.horizontal, 8)

            VStack(spacing: 12) {
                feature("signature", "Подпись на устройстве",
                        "Движок zsign переподписывает IPA вашим сертификатом прямо на iPhone.")
                feature("arrow.down.app", "Установка в одно касание",
                        "После подписи приложение ставится на домашний экран через системный установщик.")
                feature("person.text.rectangle", "Свои сертификаты",
                        "Храните несколько .p12 и профилей. Пароли лежат в Связке ключей.")
                feature("slider.horizontal.3", "Тонкая настройка",
                        "Меняйте имя, Bundle ID и версию приложения перед подписью.")
            }
            Spacer()
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private func feature(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            M3IconBadge(systemName: icon, tint: p.onPrimaryContainer, background: p.primaryContainer, size: 44)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                Text(text).font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
            }
        }
        .m3Card(.standard, radius: 22)
    }

    private var nameStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            M3IconBadge(systemName: "hand.wave.fill", tint: p.onTertiaryContainer, background: p.tertiaryContainer, size: 72, shape: .flower)
            Text("Как к вам обращаться?")
                .font(M3Font.headlineMedium)
                .foregroundStyle(p.onSurface)
            Text("CSign будет приветствовать вас по имени. Его можно поменять в настройках.")
                .font(M3Font.bodyLarge)
                .foregroundStyle(p.onSurfaceVariant)
            M3TextField(label: "Ваше имя", text: $name, icon: "person")
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .onSubmit(finish)
            Spacer()
            Spacer()
        }
        .padding(.horizontal, 24)
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: 20) {
            HStack(spacing: 8) {
                ForEach(0..<3) { i in
                    Capsule()
                        .fill(i == page ? p.primary : p.outlineVariant)
                        .frame(width: i == page ? 24 : 8, height: 8)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: page)

            HStack {
                if page > 0 {
                    Button("Назад") { Haptics.tap(); page -= 1 }
                        .m3Button(.text)
                }
                Spacer()
                Button(page == 2 ? "Начать" : "Далее") {
                    Haptics.tap()
                    if page < 2 { page += 1 } else { finish() }
                }
                .m3Button(.filled)
                .disabled(page == 2 && name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
    }

    private var backgroundGlow: some View {
        Circle()
            .fill(p.primary.opacity(0.18))
            .frame(width: 380, height: 380)
            .blur(radius: 120)
            .offset(x: page == 1 ? 120 : -100, y: page == 2 ? 260 : -260)
            .animation(.easeInOut(duration: 0.8), value: page)
            .allowsHitTesting(false)
    }

    private func finish() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        Haptics.success()
        model.userName = trimmed
        model.onboarded = true
        AppLogger.shared.log("Онбординг завершён", .success)
    }
}
