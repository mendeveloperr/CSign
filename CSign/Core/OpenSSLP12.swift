import Foundation
import OpenSSL

/// .p12 parser on top of OpenSSL 3. Handles modern AES/PBKDF2 containers and,
/// when the legacy provider is available, old RC2/3DES ones.
enum OpenSSLP12 {
    enum Failure: Error {
        case wrongPassword
        case other(String)
    }

    struct Result {
        var certificateDER: Data
        var privateKeyPEM: Data
        var commonName: String
    }

    private static let providers: Void = {
        _ = OSSL_PROVIDER_load(nil, "default")
        _ = OSSL_PROVIDER_load(nil, "legacy")
    }()

    static func parse(_ data: Data, password: String) throws -> Result {
        _ = providers
        ERR_clear_error()

        let p12: OpaquePointer? = data.withUnsafeBytes { raw -> OpaquePointer? in
            var ptr: UnsafePointer<UInt8>? = raw.bindMemory(to: UInt8.self).baseAddress
            return d2i_PKCS12(nil, &ptr, raw.count)
        }
        guard let p12 else { throw Failure.other("файл повреждён или это не .p12 (\(lastError()))") }
        defer { PKCS12_free(p12) }

        // Empty passwords are stored either as "" or as NULL depending on the tool that made the file.
        let macOK: Bool = PKCS12_mac_present(p12) == 0
            || password.withCString { PKCS12_verify_mac(p12, $0, -1) == 1 }
            || (password.isEmpty && PKCS12_verify_mac(p12, nil, 0) == 1)
        if !macOK { throw Failure.wrongPassword }

        var pkey: OpaquePointer?
        var cert: OpaquePointer?
        var ok = password.withCString { PKCS12_parse(p12, $0, &pkey, &cert, nil) } == 1
        if !ok && password.isEmpty {
            ERR_clear_error()
            ok = PKCS12_parse(p12, nil, &pkey, &cert, nil) == 1
        }
        guard ok, let pkey, let cert else {
            throw Failure.other("не удалось расшифровать (\(lastError()))")
        }
        defer {
            EVP_PKEY_free(pkey)
            X509_free(cert)
        }

        // Certificate → DER
        let derLen = i2d_X509(cert, nil)
        guard derLen > 0 else { throw Failure.other("не удалось прочитать сертификат") }
        var der = Data(count: Int(derLen))
        der.withUnsafeMutableBytes { raw in
            var out: UnsafeMutablePointer<UInt8>? = raw.bindMemory(to: UInt8.self).baseAddress
            _ = i2d_X509(cert, &out)
        }

        // Private key → PEM (PKCS#8)
        guard let bio = BIO_new(BIO_s_mem()) else { throw Failure.other("нет памяти") }
        defer { BIO_free(bio) }
        guard PEM_write_bio_PrivateKey(bio, pkey, nil, nil, 0, nil, nil) == 1 else {
            throw Failure.other("не удалось экспортировать ключ (\(lastError()))")
        }
        let pending = Int(BIO_ctrl_pending(bio))
        var pem = Data(count: pending)
        let read = pem.withUnsafeMutableBytes { raw in
            BIO_read(bio, raw.baseAddress, Int32(pending))
        }
        guard read > 0 else { throw Failure.other("не удалось экспортировать ключ") }
        pem.count = Int(read)

        // Common name
        var name = "Сертификат"
        if let subject = X509_get_subject_name(cert) {
            var buf = [CChar](repeating: 0, count: 256)
            if X509_NAME_get_text_by_NID(subject, NID_commonName, &buf, Int32(buf.count)) > 0 {
                name = String(cString: buf)
            }
        }
        return Result(certificateDER: der, privateKeyPEM: pem, commonName: name)
    }

    private static func lastError() -> String {
        let code = ERR_get_error()
        guard code != 0 else { return "нет подробностей" }
        var buf = [CChar](repeating: 0, count: 256)
        ERR_error_string_n(code, &buf, buf.count)
        return String(cString: buf)
    }
}
