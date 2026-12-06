import SwiftUI

struct Certificate: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var teamName: String
    var teamID: String
    var profileName: String
    var expiration: Date
    var added = Date()
    var isEnterprise: Bool

    var folder: URL { Storage.certificates.appendingPathComponent(id.uuidString, isDirectory: true) }
    var p12URL: URL { folder.appendingPathComponent("certificate.p12") }
    var provisionURL: URL { folder.appendingPathComponent("profile.mobileprovision") }
    var password: String { Keychain.get(id.uuidString) ?? "" }
    var isExpired: Bool { expiration < Date() }

    var daysLeft: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: expiration).day ?? 0)
    }
}

struct SignedApp: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var bundleID: String
    var version: String
    var fileName: String
    var certificateName: String
    var date = Date()

    var url: URL { Storage.signed.appendingPathComponent(fileName) }
}

@MainActor
final class AppModel: ObservableObject {
    @AppStorage("userName") var userName = ""
    @AppStorage("onboarded") var onboarded = false
    @AppStorage("accent") var accentRaw = M3Accent.lavender.rawValue
    @AppStorage("haptics") var haptics = true
    @AppStorage("floatingQuotes") var floatingQuotes = true
    @AppStorage("selectedCertificate") var selectedCertificateID = ""
    @AppStorage("manifestService") var manifestService = Installer.defaultManifestService
    @AppStorage("autoInstall") var autoInstall = false

    @AppStorage("surfaceStyle") var surfaceRaw = M3SurfaceStyle.dark.rawValue
    @AppStorage("shapeStyle") var shapeRaw = M3ShapeStyle.expressive.rawValue

    @Published var certificates: [Certificate] = []
    @Published var signedApps: [SignedApp] = []
    @Published var tab: AppTab = .home

    /// Files opened into CSign from other apps ("Открыть в CSign").
    @Published var pendingIPA: URL?
    @Published var pendingCertificateFiles: [URL] = []

    var surfaceStyle: M3SurfaceStyle { M3SurfaceStyle(rawValue: surfaceRaw) ?? .dark }
    var shapeStyle: M3ShapeStyle { M3ShapeStyle(rawValue: shapeRaw) ?? .expressive }
    var style: M3Style { M3Style(shapes: shapeStyle) }

    func handleOpen(_ url: URL) {
        guard url.isFileURL else { return }
        do {
            let local = try importPickedFile(url)
            AppLogger.shared.log("Открыт файл из другого приложения: \(local.lastPathComponent)")
            switch ImportKind(local) {
            case .ipa:
                pendingIPA = local
                tab = .sign
            case .p12, .provision:
                pendingCertificateFiles.append(local)
                tab = .sign
            case .unknown:
                AppLogger.shared.log("Неизвестный тип файла: \(local.lastPathComponent)", .warning)
            }
        } catch {
            AppLogger.shared.log("Не удалось открыть \(url.lastPathComponent): \(error.localizedDescription)", .error)
        }
    }

    private let certsIndex = Storage.documents.appendingPathComponent("certificates.json")
    private let signedIndex = Storage.documents.appendingPathComponent("signed.json")

    var accent: M3Accent { M3Accent(rawValue: accentRaw) ?? .lavender }
    var palette: M3Palette { accent.palette.with(surface: surfaceStyle) }

    var selectedCertificate: Certificate? {
        certificates.first { $0.id.uuidString == selectedCertificateID } ?? certificates.first { !$0.isExpired }
    }

    init() {
        certificates = load(certsIndex) ?? []
        signedApps = load(signedIndex) ?? []
    }

    // MARK: Certificates

    func importCertificate(p12: URL, provision: URL, password: String) throws -> Certificate {
        let p12Data = try Data(contentsOf: p12)
        let identity = try SigningIdentity(p12: p12Data, password: password)
        let profile = try Provision(url: provision)

        if !profile.developerCertificates.isEmpty,
           !profile.developerCertificates.contains(identity.certificateDER) {
            throw SignError.message("Профиль .mobileprovision не относится к этому сертификату")
        }

        var cert = Certificate(name: identity.commonName, teamName: profile.teamName, teamID: profile.teamID,
                               profileName: profile.name, expiration: profile.expiration,
                               isEnterprise: profile.isEnterprise)
        cert.added = Date()
        try FileManager.default.createDirectory(at: cert.folder, withIntermediateDirectories: true)
        try p12Data.write(to: cert.p12URL)
        try Data(contentsOf: provision).write(to: cert.provisionURL)
        Keychain.set(password, for: cert.id.uuidString)

        certificates.append(cert)
        if selectedCertificateID.isEmpty { selectedCertificateID = cert.id.uuidString }
        save(certificates, to: certsIndex)
        AppLogger.shared.log("Сертификат добавлен: \(cert.name) (\(cert.teamName))", .success)
        return cert
    }

    func deleteCertificate(_ cert: Certificate) {
        try? FileManager.default.removeItem(at: cert.folder)
        Keychain.delete(cert.id.uuidString)
        certificates.removeAll { $0.id == cert.id }
        if selectedCertificateID == cert.id.uuidString { selectedCertificateID = certificates.first?.id.uuidString ?? "" }
        save(certificates, to: certsIndex)
        AppLogger.shared.log("Сертификат удалён: \(cert.name)", .warning)
    }

    // MARK: Signed apps

    func addSigned(_ app: SignedApp) {
        signedApps.insert(app, at: 0)
        save(signedApps, to: signedIndex)
    }

    func deleteSigned(_ app: SignedApp) {
        try? FileManager.default.removeItem(at: app.url)
        signedApps.removeAll { $0.id == app.id }
        save(signedApps, to: signedIndex)
    }

    func clearSigned() {
        for app in signedApps { try? FileManager.default.removeItem(at: app.url) }
        signedApps.removeAll()
        save(signedApps, to: signedIndex)
        try? FileManager.default.removeItem(at: Storage.work)
        AppLogger.shared.log("Хранилище подписанных приложений очищено", .warning)
    }

    func resetOnboarding() {
        onboarded = false
    }

    // MARK: Persistence

    private func load<T: Decodable>(_ url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T, to url: URL) {
        if let data = try? JSONEncoder().encode(value) { try? data.write(to: url, options: .atomic) }
    }
}

enum AppTab: String, CaseIterable {
    case home, sign, settings

    var title: String {
        switch self {
        case .home: return "Главная"
        case .sign: return "Подпись"
        case .settings: return "Настройки"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .sign: return "signature"
        case .settings: return "gearshape"
        }
    }

    var iconSelected: String {
        switch self {
        case .home: return "house.fill"
        case .sign: return "signature"
        case .settings: return "gearshape.fill"
        }
    }
}
