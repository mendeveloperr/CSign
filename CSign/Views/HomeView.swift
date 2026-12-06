import SwiftUI

enum Quotes {
    static let all: [String] = [
        "Подпись — это паспорт приложения. Без неё iOS просто не пустит его на порог.",
        "Хороший сертификат как ключ от дома: храните его бережно и не раздавайте кому попало.",
        "Каждый IPA ждёт своей подписи, чтобы ожить на домашнем экране.",
        "Bundle ID — имя приложения для системы. Пусть оно будет уникальным.",
        "Профиль подготовки говорит iOS: «этому приложению можно доверять».",
        "Сначала проверь срок сертификата, потом подписывай. Сэкономишь вечер.",
        "Свои приложения на своём iPhone. Без компьютера и кабелей.",
        "Энтайтлменты решают, что приложению можно: пуши, iCloud, связка ключей.",
        "Подписал, нажал «Установить», готово. Так и должно быть.",
        "Меньше шагов, больше приложений.",
        "Логи — лучший друг, когда что-то пошло не так.",
        "Обновил приложение? Подпиши тем же сертификатом, и данные останутся."
    ]
}

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var installer: Installer
    @Environment(\.m3) private var p
    @State private var now = Date()

    var body: some View {
        M3Screen(title: "") {
            header
            FloatingQuoteCard()
            quickActions
            certificateStatus
            recent
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { now = Date() }
    }

    // MARK: Header

    private var greeting: String {
        switch Calendar.current.component(.hour, from: now) {
        case 5..<12: return "Доброе утро"
        case 12..<18: return "Добрый день"
        case 18..<23: return "Добрый вечер"
        default: return "Доброй ночи"
        }
    }

    private var greetingIcon: String {
        switch Calendar.current.component(.hour, from: now) {
        case 5..<12: return "sunrise.fill"
        case 12..<18: return "sun.max.fill"
        case 18..<23: return "sunset.fill"
        default: return "moon.stars.fill"
        }
    }

    private var header: some View {
        ZStack(alignment: .topTrailing) {
            M3ShapeCluster()
                .opacity(0.55)
                .offset(x: 40, y: -10)
            headerText
        }
    }

    private var headerText: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: greetingIcon)
                    .foregroundStyle(p.tertiary)
                Text(greeting.uppercased())
                    .font(M3Font.labelMedium)
                    .tracking(1.2)
                    .foregroundStyle(p.onSurfaceVariant)
            }
            Text("\(greeting),\n\(model.userName)")
                .font(M3Font.displaySmall)
                .foregroundStyle(p.onSurface)
                .fixedSize(horizontal: false, vertical: true)
            Text("Что сегодня установим?")
                .font(M3Font.titleLarge)
                .foregroundStyle(p.primary)
        }
        .padding(.top, 24)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Quick actions

    private var quickActions: some View {
        HStack(spacing: 12) {
            Button {
                Haptics.tap()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { model.tab = .sign }
            } label: {
                VStack(alignment: .leading, spacing: 18) {
                    M3IconBadge(systemName: "plus", tint: p.primaryContainer, background: p.onPrimaryContainer, size: 44, shape: .cookie9)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Подписать").font(M3Font.titleMedium)
                        Text("Выбрать IPA").font(M3Font.bodyMedium).opacity(0.8)
                    }
                    .foregroundStyle(p.onPrimaryContainer)
                }
                .m3Card(.primary, radius: 28, padding: 18)
            }
            .buttonStyle(M3PressStyle())

            Button {
                Haptics.tap()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { model.tab = .settings }
            } label: {
                VStack(alignment: .leading, spacing: 18) {
                    M3IconBadge(systemName: "person.text.rectangle", size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Сертификаты").font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                        Text("\(model.certificates.count) шт.").font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                    }
                }
                .m3Card(.high, radius: 28, padding: 18)
            }
            .buttonStyle(M3PressStyle())
        }
    }

    // MARK: Certificate status

    @ViewBuilder
    private var certificateStatus: some View {
        if let cert = model.selectedCertificate {
            HStack(spacing: 14) {
                M3IconBadge(systemName: cert.isExpired ? "exclamationmark.shield.fill" : "checkmark.shield.fill",
                            tint: cert.isExpired ? p.error : p.success,
                            background: (cert.isExpired ? p.error : p.success).opacity(0.15))
                VStack(alignment: .leading, spacing: 2) {
                    Text(cert.name).font(M3Font.titleMedium).foregroundStyle(p.onSurface).lineLimit(1)
                    Text(cert.isExpired ? "Срок истёк" : "Активен ещё \(cert.daysLeft) дн.")
                        .font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                }
                Spacer()
                M3Chip(text: cert.isEnterprise ? "Enterprise" : "Developer", selected: true)
            }
            .m3Card(.low)
        } else {
            HStack(spacing: 14) {
                M3IconBadge(systemName: "key.fill", tint: p.onTertiaryContainer, background: p.tertiaryContainer)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Нет сертификата").font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                    Text("Добавьте .p12 и профиль во вкладке «Подпись»")
                        .font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                }
            }
            .m3Card(.low)
        }
    }

    // MARK: Recent

    @ViewBuilder
    private var recent: some View {
        if !model.signedApps.isEmpty {
            M3Group(title: "Недавно подписанные") {
                ForEach(Array(model.signedApps.prefix(5).enumerated()), id: \.element.id) { index, app in
                    if index > 0 { M3Divider() }
                    SignedAppRow(app: app)
                }
            }
        }
    }
}

struct SignedAppRow: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var installer: Installer
    @Environment(\.m3) private var p
    var app: SignedApp
    @State private var error: String?

    var body: some View {
        M3Row(icon: "app.badge.checkmark", title: app.name,
              subtitle: "\(app.version) · \(app.date.formatted(date: .abbreviated, time: .shortened))") {
            HStack(spacing: 8) {
                ShareLink(item: app.url) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(p.onSurfaceVariant)
                        .frame(width: 36, height: 36)
                }
                Button("Установить") {
                    Haptics.tap()
                    Task {
                        do {
                            try await installer.install(ipa: app.url, name: app.name, bundleID: app.bundleID,
                                                        version: app.version, manifestService: model.manifestService)
                        } catch {
                            self.error = error.localizedDescription
                            AppLogger.shared.log("Установка: \(error.localizedDescription)", .error)
                        }
                    }
                }
                .font(M3Font.labelLarge)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .foregroundStyle(p.onSecondaryContainer)
                .background(p.secondaryContainer, in: Capsule())
                .buttonStyle(M3PressStyle())
            }
        }
        .alert("Ошибка установки", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(error ?? "") }
    }
}

/// Quote card that gently floats and rotates through app-related quotes.
struct FloatingQuoteCard: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.m3) private var p
    @State private var index = Int.random(in: 0..<Quotes.all.count)
    @State private var floating = false
    private let timer = Timer.publish(every: 9, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "quote.opening")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(p.tertiary)
                Spacer()
                HStack(spacing: 5) {
                    ForEach([M3ShapeKind.clover, .sunny, .flower], id: \.self) { kind in
                        kind.shape.fill(p.tertiary.opacity(0.55)).frame(width: 12, height: 12)
                    }
                }
            }
            Text(Quotes.all[index])
                .font(.system(size: 18, weight: .medium, design: .rounded))
                .foregroundStyle(p.onTertiaryContainer)
                .fixedSize(horizontal: false, vertical: true)
                .id(index)
                .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity),
                                        removal: .move(edge: .top).combined(with: .opacity)))
        }
        .m3Card(.tertiary, radius: 28, padding: 20)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .offset(y: model.floatingQuotes && floating ? -6 : 4)
        .rotationEffect(.degrees(model.floatingQuotes && floating ? -0.6 : 0.6))
        .shadow(color: p.tertiary.opacity(0.18), radius: floating ? 22 : 12, y: floating ? 14 : 6)
        .onAppear {
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) { floating = true }
        }
        .onReceive(timer) { _ in next() }
        .onTapGesture { Haptics.tap(); next() }
    }

    private func next() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) {
            var n = Int.random(in: 0..<Quotes.all.count)
            if n == index { n = (n + 1) % Quotes.all.count }
            index = n
        }
    }
}
