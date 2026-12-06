import Foundation
import ZIPFoundation
import Zupersign
import SignerSupport

struct SignOptions {
    var customName = ""
    var customBundleID = ""
    var customVersion = ""
    var removeExtensions = false
}

struct AppInfo {
    var name: String
    var bundleID: String
    var version: String
}

/// On-device signer: unzip IPA → patch Info.plist → embed profile → zsign → zip.
enum SigningEngine {
    static let engineName = "zsign (Zupersign)"

    typealias Progress = @Sendable (Double, String) -> Void

    static func sign(ipa: URL, certificate: Certificate, options: SignOptions,
                     progress: @escaping Progress) async throws -> (URL, AppInfo) {
        try await Task.detached(priority: .userInitiated) {
            try signSync(ipa: ipa, certificate: certificate, options: options, progress: progress)
        }.value
    }

    private static func signSync(ipa: URL, certificate: Certificate, options: SignOptions,
                                 progress: Progress) throws -> (URL, AppInfo) {
        let fm = FileManager.default
        let job = Storage.work.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: job, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: job) }

        // 1. Credentials
        progress(0.05, "Проверка сертификата")
        let identity = try SigningIdentity(p12: Data(contentsOf: certificate.p12URL), password: certificate.password)
        let profile = try Provision(url: certificate.provisionURL)
        if profile.isExpired { throw SignError.message("Срок действия профиля истёк") }
        logEvent("Сертификат: \(identity.commonName), профиль: \(profile.name)")

        // 2. Unzip
        progress(0.15, "Распаковка IPA")
        try fm.unzipItem(at: ipa, to: job)
        let payload = job.appendingPathComponent("Payload", isDirectory: true)
        guard let appURL = try fm.contentsOfDirectory(at: payload, includingPropertiesForKeys: nil)
            .first(where: { $0.pathExtension == "app" }) else {
            throw SignError.message("В IPA нет папки Payload/*.app")
        }

        // 3. Patch Info.plist
        progress(0.35, "Подготовка приложения")
        let infoURL = appURL.appendingPathComponent("Info.plist")
        guard var info = NSDictionary(contentsOf: infoURL) as? [String: Any] else {
            throw SignError.message("Не удалось прочитать Info.plist")
        }
        let originalID = info["CFBundleIdentifier"] as? String ?? ""
        let newID = options.customBundleID.trimmingCharacters(in: .whitespaces).isEmpty ? originalID : options.customBundleID
        if !options.customName.isEmpty { info["CFBundleDisplayName"] = options.customName }
        if !options.customVersion.isEmpty { info["CFBundleShortVersionString"] = options.customVersion }
        info["CFBundleIdentifier"] = newID
        try write(info, to: infoURL)

        let appInfo = AppInfo(
            name: info["CFBundleDisplayName"] as? String ?? info["CFBundleName"] as? String ?? appURL.deletingPathExtension().lastPathComponent,
            bundleID: newID,
            version: info["CFBundleShortVersionString"] as? String ?? "1.0")
        logEvent("Приложение: \(appInfo.name) \(appInfo.version) [\(newID)]")

        // Nested bundles: extensions / watch apps
        for dir in ["PlugIns", "Extensions", "Watch"] {
            let folder = appURL.appendingPathComponent(dir, isDirectory: true)
            guard fm.fileExists(atPath: folder.path) else { continue }
            if dir == "Watch" || options.removeExtensions {
                try? fm.removeItem(at: folder)
                continue
            }
            for nested in (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [] {
                let nInfoURL = nested.appendingPathComponent("Info.plist")
                guard var nInfo = NSDictionary(contentsOf: nInfoURL) as? [String: Any],
                      let nID = nInfo["CFBundleIdentifier"] as? String else { continue }
                if newID != originalID, nID.hasPrefix(originalID) {
                    nInfo["CFBundleIdentifier"] = newID + nID.dropFirst(originalID.count)
                    try write(nInfo, to: nInfoURL)
                }
                try? fm.removeItem(at: nested.appendingPathComponent("embedded.mobileprovision"))
                try fm.copyItem(at: certificate.provisionURL, to: nested.appendingPathComponent("embedded.mobileprovision"))
            }
        }

        let embedded = appURL.appendingPathComponent("embedded.mobileprovision")
        try? fm.removeItem(at: embedded)
        try fm.copyItem(at: certificate.provisionURL, to: embedded)

        // 4. Sign
        progress(0.5, "Подпись (\(engineName))")
        let ents = try PropertyListSerialization.data(fromPropertyList: profile.entitlements(for: newID),
                                                      format: .xml, options: 0)
        try runZsign(appPath: appURL.path, cert: identity.certificateDER, key: identity.privateKeyPEM, entitlements: ents)
        logEvent("zsign: подпись завершена", .success)

        // 5. Zip
        progress(0.8, "Упаковка IPA")
        let safeName = appInfo.name.replacingOccurrences(of: "/", with: "-")
        let fileName = "\(safeName)-\(appInfo.version)-\(Int(Date().timeIntervalSince1970)).ipa"
        let out = Storage.signed.appendingPathComponent(fileName)
        try? fm.removeItem(at: out)
        try fm.zipItem(at: payload, to: out, shouldKeepParent: true, compressionMethod: .deflate)

        progress(1, "Готово")
        return (out, appInfo)
    }

    private static func write(_ dict: [String: Any], to url: URL) throws {
        let data = try PropertyListSerialization.data(fromPropertyList: dict, format: .binary, options: 0)
        try data.write(to: url, options: .atomic)
    }

    /// Thin wrapper over the zsign C API.
    static func runZsign(appPath: String, cert: Data, key: Data, entitlements: Data) throws {
        var exception: UnsafeMutablePointer<CChar>? = nil
        let result: Int32 = cert.withUnsafeBytes { certBuf in
            key.withUnsafeBytes { keyBuf in
                entitlements.withUnsafeBytes { entBuf in
                    appPath.withCString { pathPtr in
                        var ent = entitlements_data_t(bundle_path: pathPtr, data: entBuf.baseAddress!, len: entitlements.count)
                        return zsign_sign(pathPtr,
                                          certBuf.baseAddress!, cert.count,
                                          keyBuf.baseAddress!, key.count,
                                          &ent, 1,
                                          { _, _ in },
                                          UnsafeRawPointer(pathPtr),
                                          &exception)
                    }
                }
            }
        }
        if result != 0 {
            var message = "zsign вернул ошибку \(result)"
            if let exception {
                message = String(cString: exception)
                free(exception)
            }
            throw SignError.message(message)
        }
    }

    /// Engine self-test: zsign symbols are linked into the binary.
    static func linkTest() -> Bool {
        let sign: Any = zsign_sign
        let analyze: Any = zsign_analyze
        return [sign, analyze].count == 2
    }

    /// ZIP round-trip in a temp folder.
    static func zipTest() -> Bool {
        let fm = FileManager.default
        let root = Storage.work.appendingPathComponent("ziptest-\(UUID().uuidString)", isDirectory: true)
        defer { try? fm.removeItem(at: root) }
        do {
            let src = root.appendingPathComponent("Payload", isDirectory: true)
            try fm.createDirectory(at: src, withIntermediateDirectories: true)
            try Data("csign".utf8).write(to: src.appendingPathComponent("test.txt"))
            let zip = root.appendingPathComponent("t.ipa")
            try fm.zipItem(at: src, to: zip, shouldKeepParent: true, compressionMethod: .deflate)
            let out = root.appendingPathComponent("out", isDirectory: true)
            try fm.unzipItem(at: zip, to: out)
            return (try? String(contentsOf: out.appendingPathComponent("Payload/test.txt"))) == "csign"
        } catch {
            return false
        }
    }

    /// Reads basic info from an unsigned IPA without signing it.
    static func peek(ipa: URL) -> AppInfo? {
        guard let archive = try? Archive(url: ipa, accessMode: .read, pathEncoding: nil) else { return nil }
        guard let entry = archive.first(where: {
            let parts = $0.path.split(separator: "/")
            return parts.count == 3 && parts[0] == "Payload" && parts[1].hasSuffix(".app") && parts[2] == "Info.plist"
        }) else { return nil }
        var data = Data()
        _ = try? archive.extract(entry) { data.append($0) }
        guard let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return nil }
        return AppInfo(name: info["CFBundleDisplayName"] as? String ?? info["CFBundleName"] as? String ?? "Приложение",
                       bundleID: info["CFBundleIdentifier"] as? String ?? "—",
                       version: info["CFBundleShortVersionString"] as? String ?? "—")
    }
}
