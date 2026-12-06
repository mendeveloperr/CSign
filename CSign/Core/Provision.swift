import Foundation
import Security

/// Parsed .mobileprovision (the plist embedded inside the CMS envelope).
struct Provision {
    var name: String
    var teamName: String
    var teamID: String
    var appIDName: String
    var applicationIdentifier: String
    var expiration: Date
    var creation: Date
    var entitlements: [String: Any]
    var deviceCount: Int
    var isEnterprise: Bool
    var developerCertificates: [Data]

    var isExpired: Bool { expiration < Date() }

    init(url: URL) throws {
        try self.init(data: Data(contentsOf: url))
    }

    init(data: Data) throws {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex) else {
            throw SignError.message("Файл профиля повреждён: не найден plist")
        }
        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        guard let dict = try PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any] else {
            throw SignError.message("Не удалось прочитать профиль")
        }
        name = dict["Name"] as? String ?? "Профиль"
        teamName = dict["TeamName"] as? String ?? "—"
        teamID = (dict["TeamIdentifier"] as? [String])?.first ?? ""
        appIDName = dict["AppIDName"] as? String ?? ""
        entitlements = dict["Entitlements"] as? [String: Any] ?? [:]
        applicationIdentifier = entitlements["application-identifier"] as? String ?? ""
        expiration = dict["ExpirationDate"] as? Date ?? .distantPast
        creation = dict["CreationDate"] as? Date ?? .distantPast
        deviceCount = (dict["ProvisionedDevices"] as? [String])?.count ?? 0
        isEnterprise = dict["ProvisionsAllDevices"] as? Bool ?? false
        developerCertificates = dict["DeveloperCertificates"] as? [Data] ?? []
    }

    /// Entitlements adapted to a concrete bundle id (resolves wildcard app ids).
    func entitlements(for bundleID: String) -> [String: Any] {
        var ents = entitlements
        if applicationIdentifier.hasSuffix("*"), !teamID.isEmpty {
            ents["application-identifier"] = "\(teamID).\(bundleID)"
        }
        if let groups = ents["keychain-access-groups"] as? [String] {
            ents["keychain-access-groups"] = groups.map { $0.hasSuffix("*") ? "\(teamID).\(bundleID)" : $0 }
        }
        return ents
    }
}

/// Identity extracted from a .p12 with the iOS Security framework (handles legacy p12 encryption).
struct SigningIdentity {
    var certificateDER: Data
    var privateKeyPEM: Data
    var commonName: String

    private init(der: Data, pem: Data, name: String) {
        certificateDER = der
        privateKeyPEM = pem
        commonName = name
    }

    init(p12: Data, password: String) throws {
        do {
            self = try SigningIdentity(securityP12: p12, password: password)
            logEvent("p12 открыт через Security.framework")
            return
        } catch {
            // Modern p12 (AES-256 / PBKDF2 / SHA-256 MAC, e.g. made by OpenSSL 3) is rejected by
            // SecPKCS12Import with errSecDecode (-26275). OpenSSL reads both formats.
            logEvent("Security.framework: \(error.localizedDescription). Пробую OpenSSL", .warning)
        }
        do {
            let parsed = try OpenSSLP12.parse(p12, password: password)
            self = SigningIdentity(der: parsed.certificateDER, pem: parsed.privateKeyPEM, name: parsed.commonName)
            logEvent("p12 открыт через OpenSSL")
        } catch OpenSSLP12.Failure.wrongPassword {
            throw SignError.message("Неверный пароль от сертификата")
        } catch OpenSSLP12.Failure.other(let text) {
            throw SignError.message("Не удалось открыть .p12: \(text)")
        }
    }

    private init(securityP12 p12: Data, password: String) throws {
        let options = [kSecImportExportPassphrase as String: password] as CFDictionary
        var items: CFArray?
        let status = SecPKCS12Import(p12 as CFData, options, &items)
        switch status {
        case errSecSuccess: break
        case errSecAuthFailed: throw SignError.message("неверный пароль (\(status))")
        case errSecDecode: throw SignError.message("формат .p12 не поддерживается (\(status))")
        default: throw SignError.message("код \(status)")
        }
        guard let first = (items as? [[String: Any]])?.first,
              let idRef = first[kSecImportItemIdentity as String] else {
            throw SignError.message("В .p12 нет подписывающей пары ключей")
        }
        let identity = idRef as! SecIdentity

        var cert: SecCertificate?
        var key: SecKey?
        guard SecIdentityCopyCertificate(identity, &cert) == errSecSuccess, let cert else {
            throw SignError.message("Не удалось достать сертификат из .p12")
        }
        guard SecIdentityCopyPrivateKey(identity, &key) == errSecSuccess, let key else {
            throw SignError.message("Не удалось достать приватный ключ из .p12")
        }
        var error: Unmanaged<CFError>?
        guard let keyData = SecKeyCopyExternalRepresentation(key, &error) as Data? else {
            throw SignError.message("Приватный ключ нельзя экспортировать: \(error?.takeRetainedValue().localizedDescription ?? "?")")
        }
        certificateDER = SecCertificateCopyData(cert) as Data
        commonName = SecCertificateCopySubjectSummary(cert) as String? ?? "Сертификат"

        let base64 = keyData.base64EncodedString(options: [.lineLength64Characters, .endLineWithLineFeed])
        privateKeyPEM = Data("-----BEGIN RSA PRIVATE KEY-----\n\(base64)\n-----END RSA PRIVATE KEY-----\n".utf8)
    }
}

enum SignError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self { case .message(let m): return m }
    }
}
