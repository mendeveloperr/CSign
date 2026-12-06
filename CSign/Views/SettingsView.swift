import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var logger: AppLogger
    @Environment(\.m3) private var p
    @Environment(\.m3Style) private var style

    var body: some View {
        M3Screen(title: "Настройки") {
            profileCard

            M3Group(title: "Внешний вид") {
                NavigationLink { AppearanceSettingsView() } label: {
                    M3Row(icon: "paintpalette.fill", title: "Оформление", subtitle: "Цвет акцента: \(model.accent.title)")
                }
            }

            M3Group(title: "Подпись") {
                NavigationLink { EngineSettingsView() } label: {
                    M3Row(icon: "cpu", title: "Проверка движка", subtitle: SigningEngine.engineName)
                }
                M3Divider()
                NavigationLink { CertificatesView() } label: {
                    M3Row(icon: "person.text.rectangle", title: "Сертификаты", subtitle: "\(model.certificates.count) сохранено")
                }
                M3Divider()
                NavigationLink { StorageView() } label: {
                    M3Row(icon: "externaldrive.fill", title: "Подписанные приложения", subtitle: "\(model.signedApps.count) файлов")
                }
            }

            M3Group(title: "Сообщество") {
                TelegramChannelRow()
            }

            M3Group(title: "Система") {
                NavigationLink { LogsView() } label: {
                    M3Row(icon: "doc.text.magnifyingglass", title: "Логи приложения", subtitle: "\(logger.entries.count) записей")
                }
                M3Divider()
                NavigationLink { AboutView() } label: {
                    M3Row(icon: "info.circle.fill", title: "О приложении", subtitle: Bundle.main.versionString)
                }
            }
        }
        .buttonStyle(M3PressStyle())
    }

    private var profileCard: some View {
        NavigationLink { ProfileSettingsView() } label: {
            HStack(spacing: 16) {
                Text(String(model.userName.prefix(1)).uppercased())
                    .font(M3Font.headlineSmall)
                    .foregroundStyle(p.onPrimaryContainer)
                    .frame(width: 60, height: 60)
                    .background(p.primaryContainer, in: m3BadgeShape(style, key: "avatar-cookie", size: 60))
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.userName).font(M3Font.titleLarge).foregroundStyle(p.onSurface)
                    Text("Профиль и приветствие").font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                }
                Spacer()
                M3Chevron()
            }
            .m3Card(.high, radius: 28)
        }
    }
}

// MARK: - Profile

struct ProfileSettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.m3) private var p
    @State private var name = ""
    @State private var confirmReset = false

    var body: some View {
        M3Screen(title: "Профиль") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Имя").font(M3Font.labelLarge).foregroundStyle(p.primary).padding(.horizontal, 4)
                M3TextField(label: "Ваше имя", text: $name, icon: "person")
                    .textInputAutocapitalization(.words)
                Button("Сохранить") {
                    let t = name.trimmingCharacters(in: .whitespaces)
                    guard !t.isEmpty else { return }
                    model.userName = t
                    Haptics.success()
                }
                .m3Button(.filled, fullWidth: true)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || name == model.userName)
            }
            Button("Показать приветствие заново") { confirmReset = true }
                .m3Button(.outlined, fullWidth: true)
        }
        .onAppear { name = model.userName }
        .confirmationDialog("Открыть экран приветствия?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Показать") { model.resetOnboarding() }
            Button("Отмена", role: .cancel) {}
        }
    }
}

// MARK: - Appearance

struct AppearanceSettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.m3) private var p

    var body: some View {
        M3Screen(title: "Оформление") {
            VStack(alignment: .leading, spacing: 14) {
                Text("Цвет акцента").font(M3Font.labelLarge).foregroundStyle(p.primary).padding(.horizontal, 4)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 16) {
                    ForEach(M3Accent.allCases) { accent in
                        let pal = accent.palette
                        let selected = model.accent == accent
                        Button {
                            Haptics.tap()
                            withAnimation(.easeInOut(duration: 0.3)) { model.accentRaw = accent.rawValue }
                        } label: {
                            VStack(spacing: 8) {
                                ZStack {
                                    // M3 dynamic-colour swatch: primary on top, secondary + tertiary below
                                    Circle().fill(pal.secondaryContainer)
                                    Circle().trim(from: 0.5, to: 1).fill(pal.primary)
                                    Circle().trim(from: 0.25, to: 0.5).fill(pal.tertiary)
                                    if selected {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundStyle(pal.onPrimary)
                                            .frame(width: 26, height: 26)
                                            .background(pal.primary, in: Circle())
                                    }
                                }
                                .frame(width: 52, height: 52)
                                .overlay(Circle().stroke(selected ? p.onSurface : .clear, lineWidth: 2).padding(-4))
                                Text(accent.title).font(M3Font.labelMedium)
                                    .foregroundStyle(selected ? p.onSurface : p.onSurfaceVariant)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(M3PressStyle())
                    }
                }
                .m3Card(.standard)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Фон").font(M3Font.labelLarge).foregroundStyle(p.primary).padding(.horizontal, 4)
                VStack(spacing: 0) {
                    ForEach(Array(M3SurfaceStyle.allCases.enumerated()), id: \.element) { i, s in
                        if i > 0 { M3Divider() }
                        Button {
                            Haptics.tap()
                            withAnimation(.easeInOut(duration: 0.3)) { model.surfaceRaw = s.rawValue }
                        } label: {
                            M3Row(icon: surfaceIcon(s), title: s.title, subtitle: s.subtitle) {
                                Image(systemName: model.surfaceStyle == s ? "largecircle.fill.circle" : "circle")
                                    .font(.system(size: 20))
                                    .foregroundStyle(model.surfaceStyle == s ? p.primary : p.outline)
                            }
                        }
                        .buttonStyle(M3PressStyle())
                    }
                }
                .padding(.vertical, 6)
                .background(p.surfaceContainer, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Форма элементов").font(M3Font.labelLarge).foregroundStyle(p.primary).padding(.horizontal, 4)
                M3SegmentedButton(options: M3ShapeStyle.allCases.map { ($0, $0.title) },
                                  selection: Binding(get: { model.shapeStyle }, set: { model.shapeRaw = $0.rawValue }))
                HStack(spacing: 14) {
                    ForEach(["star.fill", "bolt.fill", "heart.fill", "leaf.fill", "moon.fill"], id: \.self) { icon in
                        M3IconBadge(systemName: icon, tint: p.onPrimaryContainer, background: p.primaryContainer, size: 48)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .m3Card(.standard)

            AppIconPicker()

            M3Group(title: "Поведение") {
                toggleRow("hand.tap.fill", "Тактильный отклик", "Лёгкая вибрация при нажатиях", $model.haptics)
                M3Divider()
                toggleRow("quote.bubble.fill", "Парящие цитаты", "Анимация карточки на главной", $model.floatingQuotes)
            }

            previewCard
        }
    }

    private func surfaceIcon(_ s: M3SurfaceStyle) -> String {
        switch s {
        case .dark: return "moon.fill"
        case .amoled: return "circle.lefthalf.filled"
        case .tinted: return "drop.fill"
        }
    }

    private func toggleRow(_ icon: String, _ title: String, _ subtitle: String, _ binding: Binding<Bool>) -> some View {
        M3Row(icon: icon, title: title, subtitle: subtitle) {
            Toggle("", isOn: binding).toggleStyle(.m3).labelsHidden().fixedSize()
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Предпросмотр").font(M3Font.labelLarge).foregroundStyle(p.primary)
            HStack(spacing: 10) {
                Button("Основная") {}.m3Button(.filled)
                Button("Тональная") {}.m3Button(.tonal)
            }
            HStack(spacing: 8) {
                M3Chip(text: "Чип", icon: "checkmark", selected: true)
                M3Chip(text: "Фильтр")
            }
            M3LinearProgress(value: 0.62)
        }
        .m3Card(.low)
    }
}

// MARK: - App icon picker

struct AppIconPicker: View {
    @Environment(\.m3) private var p
    @State private var current = "AppIcon"
    @State private var errorText: String?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Иконка приложения").font(M3Font.labelLarge).foregroundStyle(p.primary)
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(AppIconOption.all) { option in
                    let selected = current == option.id
                    Button {
                        Haptics.tap()
                        Task {
                            do {
                                try await AppIconManager.set(option)
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { current = option.id }
                            } catch {
                                errorText = error.localizedDescription
                                AppLogger.shared.log("Смена иконки: \(error.localizedDescription)", .error)
                            }
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Image(option.previewAsset)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 60, height: 60)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                                        .stroke(selected ? p.primary : .clear, lineWidth: 2.5)
                                        .padding(-4)
                                )
                                .scaleEffect(selected ? 1 : 0.94)
                            Text(option.title)
                                .font(M3Font.labelMedium)
                                .foregroundStyle(selected ? p.onSurface : p.onSurfaceVariant)
                                .lineLimit(1)
                        }
                    }
                    .buttonStyle(M3PressStyle())
                }
            }
        }
        .m3Card(.standard)
        .onAppear { current = AppIconManager.current }
        .alert("Иконка", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(errorText ?? "") }
    }
}

// MARK: - Engine

struct EngineSettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var installer: Installer
    @Environment(\.m3) private var p

    enum Status { case idle, running, ok, fail }
    struct Check: Identifiable {
        let id: String
        let title: String
        let detail: String
        var status: Status = .idle
    }

    @State private var checks: [Check] = [
        Check(id: "zsign", title: "Движок zsign", detail: "Библиотека подписи встроена в приложение"),
        Check(id: "zip", title: "Упаковка ZIP", detail: "Распаковка и сборка IPA"),
        Check(id: "server", title: "Локальный сервер", detail: "Раздача IPA системному установщику"),
        Check(id: "manifest", title: "Сервис манифеста", detail: "HTTPS-адрес для itms-services"),
        Check(id: "cert", title: "Активный сертификат", detail: "Пароль и профиль на месте")
    ]
    @State private var running = false

    var body: some View {
        M3Screen(title: "Движок") {
            HStack(spacing: 14) {
                M3IconBadge(systemName: "cpu", tint: p.onPrimaryContainer, background: p.primaryContainer, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(SigningEngine.engineName).font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                    Text("Подпись на устройстве · установка через itms-services")
                        .font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                }
            }
            .m3Card(.high)

            M3Group(title: "Диагностика") {
                ForEach(Array(checks.enumerated()), id: \.element.id) { i, check in
                    if i > 0 { M3Divider() }
                    M3Row(icon: icon(check.status), title: check.title, subtitle: check.detail,
                          iconTint: tint(check.status), iconBackground: tint(check.status).opacity(0.15)) {
                        if check.status == .running { ProgressView().tint(p.primary) }
                    }
                }
            }

            Button(action: runChecks) {
                Label(running ? "Проверяю…" : "Запустить проверку", systemImage: "stethoscope")
            }
            .m3Button(.filled, fullWidth: true)
            .disabled(running)

            M3Group(title: "Установка") {
                M3Row(icon: "bolt.fill", title: "Ставить сразу после подписи", subtitle: "Без лишнего нажатия") {
                    Toggle("", isOn: $model.autoInstall).toggleStyle(.m3).labelsHidden().fixedSize()
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Сервис манифеста").font(M3Font.labelLarge).foregroundStyle(p.primary).padding(.horizontal, 4)
                M3TextField(label: Installer.defaultManifestService, text: $model.manifestService, icon: "link")
                Text("iOS принимает манифест установки только по HTTPS. Сервис получает Bundle ID, имя и версию приложения и возвращает plist, а сам IPA iPhone скачивает с локального сервера CSign.")
                    .font(M3Font.bodyMedium)
                    .foregroundStyle(p.onSurfaceVariant)
                    .padding(.horizontal, 4)
                Button("Сбросить по умолчанию") { model.manifestService = Installer.defaultManifestService }
                    .m3Button(.text)
            }
        }
    }

    private func icon(_ s: Status) -> String {
        switch s {
        case .idle: return "circle.dashed"
        case .running: return "hourglass"
        case .ok: return "checkmark"
        case .fail: return "xmark"
        }
    }

    private func tint(_ s: Status) -> Color {
        switch s {
        case .idle, .running: return p.onSurfaceVariant
        case .ok: return p.success
        case .fail: return p.error
        }
    }

    private func set(_ id: String, _ status: Status) {
        if let i = checks.firstIndex(where: { $0.id == id }) {
            withAnimation(.easeInOut(duration: 0.2)) { checks[i].status = status }
        }
    }

    private func runChecks() {
        running = true
        Haptics.tap()
        for i in checks.indices { checks[i].status = .running }
        AppLogger.shared.log("Проверка движка запущена")
        Task {
            set("zsign", SigningEngine.linkTest() ? .ok : .fail)
            let zipOK = await Task.detached { SigningEngine.zipTest() }.value
            set("zip", zipOK ? .ok : .fail)
            let serverOK = await installer.serverSelfTest()
            set("server", serverOK ? .ok : .fail)
            let manifestOK = await installer.manifestServiceReachable(model.manifestService)
            set("manifest", manifestOK ? .ok : .fail)

            var certOK = false
            if let cert = model.selectedCertificate, !cert.isExpired,
               let data = try? Data(contentsOf: cert.p12URL) {
                certOK = (try? SigningIdentity(p12: data, password: cert.password)) != nil
            }
            set("cert", certOK ? .ok : .fail)

            let failed = checks.filter { $0.status == .fail }.map(\.title)
            AppLogger.shared.log(failed.isEmpty ? "Проверка движка: всё в порядке" : "Проверка движка: ошибки — \(failed.joined(separator: ", "))",
                                 failed.isEmpty ? .success : .warning)
            failed.isEmpty ? Haptics.success() : Haptics.error()
            running = false
        }
    }
}

// MARK: - Certificates

struct CertificatesView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.m3) private var p
    @State private var showImport = false
    @State private var toDelete: Certificate?

    var body: some View {
        M3Screen(title: "Сертификаты") {
            if model.certificates.isEmpty {
                VStack(spacing: 12) {
                    M3IconBadge(systemName: "key.fill", tint: p.onTertiaryContainer, background: p.tertiaryContainer, size: 64)
                    Text("Сертификатов пока нет").font(M3Font.titleLarge).foregroundStyle(p.onSurface)
                    Text("Добавьте .p12 и профиль, чтобы подписывать приложения")
                        .font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            }

            ForEach(model.certificates) { cert in
                let selected = model.selectedCertificate?.id == cert.id
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        M3IconBadge(systemName: cert.isExpired ? "exclamationmark.shield.fill" : "checkmark.shield.fill",
                                    tint: cert.isExpired ? p.error : (selected ? p.onPrimary : p.success),
                                    background: cert.isExpired ? p.error.opacity(0.15) : (selected ? p.primary : p.success.opacity(0.15)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(cert.name).font(M3Font.titleMedium).foregroundStyle(p.onSurface).lineLimit(2)
                            Text("\(cert.teamName) · \(cert.teamID)").font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                        }
                        Spacer()
                    }
                    HStack(spacing: 8) {
                        M3Chip(text: cert.isExpired ? "Истёк" : "\(cert.daysLeft) дн.", icon: "calendar",
                               tint: cert.isExpired ? p.error : nil)
                        M3Chip(text: cert.isEnterprise ? "Enterprise" : "Developer")
                        if selected { M3Chip(text: "Активный", icon: "checkmark", selected: true) }
                    }
                    Text("Профиль: \(cert.profileName)\nДо \(cert.expiration.formatted(date: .long, time: .omitted))")
                        .font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                    HStack(spacing: 10) {
                        if !selected {
                            Button("Сделать активным") {
                                Haptics.tap()
                                model.selectedCertificateID = cert.id.uuidString
                            }
                            .m3Button(.tonal)
                        }
                        Spacer()
                        Button(role: .destructive) { toDelete = cert } label: {
                            Image(systemName: "trash").foregroundStyle(p.error)
                        }
                        .m3Button(.text)
                    }
                }
                .m3Card(selected ? .high : .standard)
            }

            Button { showImport = true } label: {
                Label("Добавить сертификат", systemImage: "plus")
            }
            .m3Button(.filled, fullWidth: true)
        }
        .sheet(isPresented: $showImport) {
            CertificateImportSheet().environmentObject(model).environment(\.m3, p)
        }
        .confirmationDialog("Удалить сертификат?", isPresented: Binding(get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }),
                            titleVisibility: .visible, presenting: toDelete) { cert in
            Button("Удалить «\(cert.name)»", role: .destructive) { model.deleteCertificate(cert) }
            Button("Отмена", role: .cancel) {}
        } message: { _ in
            Text("Файлы .p12, профиль и сохранённый пароль будут удалены с устройства.")
        }
    }
}

// MARK: - Storage

struct StorageView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.m3) private var p
    @State private var confirmClear = false

    var body: some View {
        M3Screen(title: "Хранилище") {
            HStack(spacing: 14) {
                M3IconBadge(systemName: "externaldrive.fill", size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(ByteCountFormatter.string(fromByteCount: Storage.directorySize(Storage.signed), countStyle: .file))
                        .font(M3Font.titleLarge).foregroundStyle(p.onSurface)
                    Text("Занято подписанными IPA").font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                }
            }
            .m3Card(.high)

            if !model.signedApps.isEmpty {
                M3Group(title: "Файлы") {
                    ForEach(Array(model.signedApps.enumerated()), id: \.element.id) { i, app in
                        if i > 0 { M3Divider() }
                        SignedAppRow(app: app)
                            .contextMenu {
                                Button(role: .destructive) { model.deleteSigned(app) } label: {
                                    Label("Удалить", systemImage: "trash")
                                }
                            }
                    }
                }
                Button("Очистить всё") { confirmClear = true }
                    .m3Button(.outlined, fullWidth: true)
            }
        }
        .confirmationDialog("Удалить все подписанные IPA?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Удалить все", role: .destructive) { model.clearSigned() }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Файлы удалятся с устройства. Установленные приложения останутся.")
        }
    }
}

// MARK: - Logs

struct LogsView: View {
    @EnvironmentObject private var logger: AppLogger
    @Environment(\.m3) private var p
    @State private var filter: LogEntry.Level?

    private var filtered: [LogEntry] {
        logger.entries.reversed().filter { filter == nil || $0.level == filter }
    }

    var body: some View {
        M3Screen(title: "Логи") {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    filterChip(nil, "Все")
                    filterChip(.info, "Инфо")
                    filterChip(.success, "Успех")
                    filterChip(.warning, "Внимание")
                    filterChip(.error, "Ошибки")
                }
            }
            .scrollIndicators(.hidden)

            if filtered.isEmpty {
                Text("Записей нет")
                    .font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                    .frame(maxWidth: .infinity).padding(.vertical, 40)
            } else {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(filtered) { entry in
                        HStack(alignment: .top, spacing: 10) {
                            Circle().fill(color(entry.level)).frame(width: 8, height: 8).padding(.top, 6)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.message)
                                    .font(.system(size: 13, design: .monospaced))
                                    .foregroundStyle(p.onSurface)
                                    .textSelection(.enabled)
                                Text(entry.date.formatted(date: .abbreviated, time: .standard))
                                    .font(M3Font.labelMedium).foregroundStyle(p.outline)
                            }
                        }
                        .m3Card(.low, radius: 16, padding: 12)
                    }
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                ShareLink(item: logger.plainText) { Image(systemName: "square.and.arrow.up") }
                Button { Haptics.tap(); logger.clear() } label: { Image(systemName: "trash") }
            }
        }
    }

    private func filterChip(_ level: LogEntry.Level?, _ title: String) -> some View {
        Button {
            Haptics.tap()
            withAnimation(.easeInOut(duration: 0.2)) { filter = level }
        } label: {
            M3Chip(text: title, icon: filter == level ? "checkmark" : nil, selected: filter == level)
        }
        .buttonStyle(M3PressStyle())
    }

    private func color(_ level: LogEntry.Level) -> Color {
        switch level {
        case .info: return p.onSurfaceVariant
        case .success: return p.success
        case .warning: return p.tertiary
        case .error: return p.error
        }
    }
}

// MARK: - Telegram

enum Links {
    static let telegram = URL(string: "https://t.me/CropDeveloper")!
}

struct TelegramChannelRow: View {
    @Environment(\.m3) private var p
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            Haptics.tap()
            openURL(Links.telegram)
        } label: {
            M3Row(icon: "paperplane.fill", title: "Telegram-канал CropDev",
                  subtitle: "Новости, обновления и новые билды",
                  iconTint: .white, iconBackground: Color(hex: 0x2AABEE)) {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(p.outline)
            }
        }
        .buttonStyle(M3PressStyle())
    }
}

// MARK: - About

struct AboutView: View {
    @Environment(\.m3) private var p

    var body: some View {
        M3Screen(title: "О приложении") {
            VStack(spacing: 12) {
                Image(systemName: "signature")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(p.onPrimary)
                    .frame(width: 88, height: 88)
                    .background(p.primary, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                Text("CSign").font(M3Font.headlineMedium).foregroundStyle(p.onSurface)
                Text(Bundle.main.versionString).font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)

            M3Group(title: "Автор") {
                TelegramChannelRow()
            }

            M3Group(title: "Компоненты") {
                M3Row(icon: "cpu", title: "zsign", subtitle: "Движок подписи · MIT") { EmptyView() }
                M3Divider()
                M3Row(icon: "doc.zipper", title: "ZIPFoundation", subtitle: "Работа с IPA · MIT") { EmptyView() }
                M3Divider()
                M3Row(icon: "lock.shield", title: "OpenSSL", subtitle: "Криптография · Apache 2.0") { EmptyView() }
            }
        }
    }
}
