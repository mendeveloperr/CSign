import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let ipa = UTType(filenameExtension: "ipa") ?? .data
    static let mobileProvision = UTType(filenameExtension: "mobileprovision") ?? .data
    static let p12File = UTType(filenameExtension: "p12") ?? .pkcs12
}

/// Copies a picked (security-scoped) file into our sandbox.
func importPickedFile(_ url: URL, into folder: URL = Storage.work) throws -> URL {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    let dest = folder.appendingPathComponent(url.lastPathComponent)
    try? FileManager.default.removeItem(at: dest)
    try FileManager.default.copyItem(at: url, to: dest)
    return dest
}

struct SignView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var installer: Installer
    @Environment(\.m3) private var p

    @State private var ipaURL: URL?
    @State private var ipaInfo: AppInfo?
    @State private var showImporter = false
    @State private var showCertSheet = false
    @State private var showOptions = false
    @State private var options = SignOptions()

    @State private var isSigning = false
    @State private var progress: Double = 0
    @State private var stage = ""
    @State private var result: SignedApp?
    @State private var errorText: String?

    var body: some View {
        M3Screen(title: "Подпись") {
            explainer
            ipaStep
            certificateStep
            optionsStep
            actionArea
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.ipa]) { res in
            switch res {
            case .success(let url): pickIPA(url)
            case .failure(let error): errorText = error.localizedDescription
            }
        }
        .sheet(isPresented: $showCertSheet) {
            CertificateImportSheet()
                .environmentObject(model)
                .environment(\.m3, p)
        }
        .alert("Ошибка", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(errorText ?? "") }
    }

    // MARK: Explainer

    private var explainer: some View {
        HStack(alignment: .top, spacing: 14) {
            M3IconBadge(systemName: "info", tint: p.onPrimaryContainer, background: p.primaryContainer)
            VStack(alignment: .leading, spacing: 6) {
                Text("Зачем нужна подпись").font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                Text("iOS запускает только приложения, подписанные доверенным сертификатом. CSign переподписывает IPA вашим сертификатом (.p12) и профилем (.mobileprovision), после чего приложение можно установить на iPhone.")
                    .font(M3Font.bodyMedium)
                    .foregroundStyle(p.onSurfaceVariant)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .m3Card(.low)
    }

    // MARK: Step 1 — IPA

    private var ipaStep: some View {
        stepCard(number: 1, title: "Приложение", hint: "Файл .ipa, который нужно подписать") {
            if let ipaURL {
                HStack(spacing: 14) {
                    M3IconBadge(systemName: "app.fill", tint: p.onPrimary, background: p.primary, size: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ipaInfo?.name ?? ipaURL.deletingPathExtension().lastPathComponent)
                            .font(M3Font.titleMedium).foregroundStyle(p.onSurface).lineLimit(1)
                        Text([ipaInfo.map { "\($0.version) · \($0.bundleID)" }, Storage.sizeString(ipaURL)]
                            .compactMap { $0 }.joined(separator: " · "))
                            .font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant).lineLimit(2)
                    }
                    Spacer()
                    Button { showImporter = true } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(p.onSurfaceVariant)
                            .frame(width: 40, height: 40)
                            .background(p.surfaceContainerHighest, in: Circle())
                    }
                    .buttonStyle(M3PressStyle())
                }
            } else {
                Button {
                    Haptics.tap(); showImporter = true
                } label: {
                    VStack(spacing: 10) {
                        Image(systemName: "square.and.arrow.down.on.square")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(p.primary)
                        Text("Выбрать IPA").font(M3Font.labelLarge).foregroundStyle(p.onSurface)
                        Text("Из «Файлов», iCloud или загрузок").font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 26)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(p.outline.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [7, 6]))
                    )
                }
                .buttonStyle(M3PressStyle())
            }
        }
    }

    // MARK: Step 2 — certificate

    private var certificateStep: some View {
        stepCard(number: 2, title: "Сертификат", hint: ".p12 с паролем и профиль .mobileprovision") {
            VStack(spacing: 10) {
                if model.certificates.isEmpty {
                    Text("Сертификатов пока нет")
                        .font(M3Font.bodyMedium)
                        .foregroundStyle(p.onSurfaceVariant)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(model.certificates) { cert in
                                let selected = model.selectedCertificate?.id == cert.id
                                Button {
                                    Haptics.tap()
                                    model.selectedCertificateID = cert.id.uuidString
                                } label: {
                                    M3Chip(text: cert.name, icon: selected ? "checkmark" : (cert.isExpired ? "exclamationmark.triangle" : nil),
                                           selected: selected, tint: cert.isExpired && !selected ? p.error : nil)
                                }
                                .buttonStyle(M3PressStyle())
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                }
                Button {
                    Haptics.tap(); showCertSheet = true
                } label: {
                    Label("Добавить сертификат", systemImage: "plus")
                }
                .m3Button(.tonal, fullWidth: true)
            }
        }
    }

    // MARK: Step 3 — options

    private var optionsStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                Haptics.tap()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { showOptions.toggle() }
            } label: {
                HStack {
                    M3IconBadge(systemName: "slider.horizontal.3", size: 36)
                    Text("Параметры").font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(p.onSurfaceVariant)
                        .rotationEffect(.degrees(showOptions ? 180 : 0))
                }
            }
            .buttonStyle(.plain)

            if showOptions {
                VStack(spacing: 10) {
                    M3TextField(label: "Имя (\(ipaInfo?.name ?? "без изменений"))", text: $options.customName, icon: "textformat")
                    M3TextField(label: "Bundle ID (\(ipaInfo?.bundleID ?? "без изменений"))", text: $options.customBundleID, icon: "number")
                    M3TextField(label: "Версия (\(ipaInfo?.version ?? "без изменений"))", text: $options.customVersion, icon: "tag")
                    Toggle(isOn: $options.removeExtensions) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Удалить расширения").font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                            Text("Виджеты и PlugIns. Помогает, если профиль не wildcard")
                                .font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                        }
                    }
                    .tint(p.primary)
                    .padding(.horizontal, 4)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .m3Card(.standard)
    }

    // MARK: Action

    @ViewBuilder
    private var actionArea: some View {
        if isSigning {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    ProgressView().tint(p.primary)
                    Text(stage).font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                    Spacer()
                    Text("\(Int(progress * 100))%").font(M3Font.labelLarge).foregroundStyle(p.primary)
                }
                M3LinearProgress(value: progress)
            }
            .m3Card(.high)
        } else if let result {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    M3IconBadge(systemName: "checkmark", tint: p.onPrimary, background: p.success, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Подписано").font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                        Text("\(result.name) \(result.version)").font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                    }
                }
                HStack(spacing: 10) {
                    Button { install(result) } label: {
                        Label(installer.isInstalling ? "Запуск…" : "Установить", systemImage: "arrow.down.app")
                    }
                    .m3Button(.filled, fullWidth: true)
                    .disabled(installer.isInstalling)
                    ShareLink(item: result.url) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .m3Button(.tonal)
                }
                Button("Подписать другое") {
                    withAnimation { self.result = nil; ipaURL = nil; ipaInfo = nil; options = SignOptions() }
                }
                .m3Button(.text, fullWidth: true)
            }
            .m3Card(.high)
        } else {
            Button(action: sign) {
                Label("Подписать", systemImage: "signature")
            }
            .m3Button(.filled, fullWidth: true)
            .disabled(ipaURL == nil || model.selectedCertificate == nil)
        }
    }

    // MARK: Helpers

    private func stepCard<Content: View>(number: Int, title: String, hint: String,
                                         @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text("\(number)")
                    .font(M3Font.labelLarge)
                    .foregroundStyle(p.onPrimary)
                    .frame(width: 28, height: 28)
                    .background(p.primary, in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(M3Font.titleMedium).foregroundStyle(p.onSurface)
                    Text(hint).font(M3Font.bodyMedium).foregroundStyle(p.onSurfaceVariant)
                }
            }
            content()
        }
        .m3Card(.standard)
    }

    private func pickIPA(_ url: URL) {
        do {
            let local = try importPickedFile(url)
            ipaURL = local
            ipaInfo = SigningEngine.peek(ipa: local)
            result = nil
            AppLogger.shared.log("Выбран IPA: \(local.lastPathComponent) (\(Storage.sizeString(local)))")
        } catch {
            errorText = "Не удалось открыть файл: \(error.localizedDescription)"
        }
    }

    private func sign() {
        guard let ipaURL, let cert = model.selectedCertificate else { return }
        Haptics.tap()
        withAnimation { isSigning = true; progress = 0; stage = "Подготовка" }
        AppLogger.shared.log("Подпись: \(ipaURL.lastPathComponent) сертификатом \(cert.name)")
        let opts = options
        Task {
            do {
                let (out, info) = try await SigningEngine.sign(ipa: ipaURL, certificate: cert, options: opts) { value, text in
                    Task { @MainActor in
                        withAnimation { progress = value; stage = text }
                    }
                }
                let app = SignedApp(name: info.name, bundleID: info.bundleID, version: info.version,
                                    fileName: out.lastPathComponent, certificateName: cert.name)
                model.addSigned(app)
                AppLogger.shared.log("Готово: \(out.lastPathComponent) (\(Storage.sizeString(out)))", .success)
                Haptics.success()
                withAnimation { isSigning = false; result = app }
                if model.autoInstall { install(app) }
            } catch {
                AppLogger.shared.log("Ошибка подписи: \(error.localizedDescription)", .error)
                Haptics.error()
                withAnimation { isSigning = false }
                errorText = error.localizedDescription
            }
        }
    }

    private func install(_ app: SignedApp) {
        Haptics.tap()
        Task {
            do {
                try await installer.install(ipa: app.url, name: app.name, bundleID: app.bundleID,
                                            version: app.version, manifestService: model.manifestService)
            } catch {
                AppLogger.shared.log("Установка: \(error.localizedDescription)", .error)
                errorText = error.localizedDescription
            }
        }
    }
}

// MARK: - Certificate import

struct CertificateImportSheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.m3) private var p
    @Environment(\.dismiss) private var dismiss

    private enum Target { case p12, provision }
    @State private var target: Target = .p12
    @State private var showImporter = false
    @State private var p12URL: URL?
    @State private var provisionURL: URL?
    @State private var password = ""
    @State private var errorText: String?
    @State private var busy = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Нужны два файла от одного аккаунта разработчика: сертификат .p12 (с паролем) и профиль .mobileprovision. Пароль сохраняется в Связке ключей iPhone.")
                        .font(M3Font.bodyMedium)
                        .foregroundStyle(p.onSurfaceVariant)
                        .padding(.horizontal, 4)

                    M3Group {
                        pickRow(icon: "key.fill", title: "Сертификат .p12", url: p12URL) { target = .p12; showImporter = true }
                        M3Divider()
                        pickRow(icon: "doc.badge.gearshape", title: "Профиль .mobileprovision", url: provisionURL) {
                            target = .provision; showImporter = true
                        }
                    }

                    M3TextField(label: "Пароль от .p12", text: $password, icon: "lock", secure: true)

                    if let errorText {
                        Label(errorText, systemImage: "exclamationmark.triangle.fill")
                            .font(M3Font.bodyMedium)
                            .foregroundStyle(p.error)
                            .padding(.horizontal, 4)
                    }

                    Button(action: save) {
                        if busy { ProgressView().tint(p.onPrimary) } else { Text("Сохранить") }
                    }
                    .m3Button(.filled, fullWidth: true)
                    .disabled(p12URL == nil || provisionURL == nil || busy)
                }
                .padding(16)
            }
            .background(p.surfaceContainerLow.ignoresSafeArea())
            .navigationTitle("Новый сертификат")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: target == .p12 ? [.p12File, .pkcs12] : [.mobileProvision]) { res in
                guard case .success(let url) = res else { return }
                do {
                    let local = try importPickedFile(url)
                    if target == .p12 { p12URL = local } else { provisionURL = local }
                    errorText = nil
                } catch {
                    errorText = error.localizedDescription
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func pickRow(icon: String, title: String, url: URL?, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap(); action()
        } label: {
            M3Row(icon: url == nil ? icon : "checkmark", title: title, subtitle: url?.lastPathComponent ?? "Не выбран",
                  iconTint: url == nil ? nil : p.onPrimary, iconBackground: url == nil ? nil : p.primary)
        }
        .buttonStyle(M3PressStyle())
    }

    private func save() {
        guard let p12URL, let provisionURL else { return }
        busy = true
        defer { busy = false }
        do {
            _ = try model.importCertificate(p12: p12URL, provision: provisionURL, password: password)
            Haptics.success()
            dismiss()
        } catch {
            Haptics.error()
            errorText = error.localizedDescription
            AppLogger.shared.log("Импорт сертификата: \(error.localizedDescription)", .error)
        }
    }
}
