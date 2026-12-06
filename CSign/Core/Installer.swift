import Foundation
import Network
import UIKit

/// Minimal HTTP server on 127.0.0.1 that streams the signed IPA to iOS installd.
final class LocalFileServer {
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "csign.server")
    private var files: [String: URL] = [:]
    private(set) var port: UInt16 = 0

    func start(serving files: [String: URL]) async throws -> UInt16 {
        stop()
        self.files = files
        let params = NWParameters.tcp
        params.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        params.allowLocalEndpointReuse = true
        let listener = try NWListener(using: params)
        self.listener = listener
        listener.newConnectionHandler = { [weak self] conn in self?.handle(conn) }

        return try await withCheckedThrowingContinuation { cont in
            var resumed = false
            listener.stateUpdateHandler = { [weak self] state in
                guard !resumed else { return }
                switch state {
                case .ready:
                    resumed = true
                    let port = listener.port?.rawValue ?? 0
                    self?.port = port
                    cont.resume(returning: port)
                case .failed(let error):
                    resumed = true
                    cont.resume(throwing: error)
                default: break
                }
            }
            listener.start(queue: queue)
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handle(_ conn: NWConnection) {
        conn.start(queue: queue)
        receiveRequest(conn, buffer: Data())
    }

    private func receiveRequest(_ conn: NWConnection, buffer: Data) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 16 * 1024) { [weak self] data, _, done, error in
            guard let self else { return }
            var buf = buffer
            if let data { buf.append(data) }
            if let end = buf.range(of: Data("\r\n\r\n".utf8)) {
                let head = String(decoding: buf[..<end.lowerBound], as: UTF8.self)
                self.respond(conn, head: head)
            } else if done || error != nil || buf.count > 64 * 1024 {
                conn.cancel()
            } else {
                self.receiveRequest(conn, buffer: buf)
            }
        }
    }

    private func respond(_ conn: NWConnection, head: String) {
        let first = head.split(separator: "\r\n").first ?? ""
        let parts = first.split(separator: " ")
        let method = parts.first.map(String.init) ?? "GET"
        let path = parts.count > 1 ? String(parts[1]).components(separatedBy: "?")[0] : "/"

        guard let file = files[path],
              let handle = try? FileHandle(forReadingFrom: file) else {
            let body = "Not found"
            let resp = "HTTP/1.1 404 Not Found\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n\(body)"
            conn.send(content: Data(resp.utf8), completion: .contentProcessed { _ in conn.cancel() })
            return
        }
        let size = (try? FileManager.default.attributesOfItem(atPath: file.path)[.size] as? Int) ?? 0
        let type = file.pathExtension == "plist" ? "text/xml" : "application/octet-stream"
        let header = "HTTP/1.1 200 OK\r\nContent-Type: \(type)\r\nContent-Length: \(size)\r\nConnection: close\r\n\r\n"
        logEvent("Сервер: \(method) \(path) (\(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)))")
        conn.send(content: Data(header.utf8), completion: .contentProcessed { [weak self] error in
            guard error == nil, method != "HEAD" else { try? handle.close(); conn.cancel(); return }
            self?.sendChunks(conn, handle)
        })
    }

    private func sendChunks(_ conn: NWConnection, _ handle: FileHandle) {
        let chunk = handle.readData(ofLength: 512 * 1024)
        if chunk.isEmpty {
            try? handle.close()
            conn.send(content: nil, isComplete: true, completion: .contentProcessed { _ in conn.cancel() })
            return
        }
        conn.send(content: chunk, completion: .contentProcessed { [weak self] error in
            if error != nil { try? handle.close(); conn.cancel(); return }
            self?.sendChunks(conn, handle)
        })
    }
}

/// Installs a signed IPA through itms-services (manifest from a HTTPS generator, IPA from the local server).
@MainActor
final class Installer: ObservableObject {
    static let shared = Installer()
    static let defaultManifestService = "https://api.palera.in/genPlist"

    @Published var isInstalling = false
    private let server = LocalFileServer()
    private var backgroundTask: UIBackgroundTaskIdentifier = .invalid

    func install(ipa: URL, name: String, bundleID: String, version: String, manifestService: String) async throws {
        isInstalling = true
        defer { isInstalling = false }

        let port = try await server.start(serving: ["/app.ipa": ipa])
        let fetchURL = "http://127.0.0.1:\(port)/app.ipa"
        logEvent("Локальный сервер запущен на порту \(port)")

        var comps = URLComponents(string: manifestService.isEmpty ? Self.defaultManifestService : manifestService)
        comps?.queryItems = [URLQueryItem(name: "bundleid", value: bundleID),
                             URLQueryItem(name: "name", value: name),
                             URLQueryItem(name: "version", value: version),
                             URLQueryItem(name: "fetchurl", value: fetchURL)]
        // `+` must be escaped too, otherwise generators read it as a space
        let escapedQuery = comps?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        comps?.percentEncodedQuery = escapedQuery
        guard let manifest = comps?.url?.absoluteString,
              let encoded = manifest.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
              let itms = URL(string: "itms-services://?action=download-manifest&url=\(encoded)") else {
            throw SignError.message("Не удалось собрать ссылку установки")
        }

        keepAlive()
        logEvent("Открываю itms-services для \(bundleID)")
        let opened = await UIApplication.shared.open(itms)
        if !opened { throw SignError.message("iOS отклонила ссылку установки") }
        Haptics.success()
    }

    /// Keeps the server alive while iOS downloads the IPA after the app goes to background.
    private func keepAlive() {
        if backgroundTask != .invalid { UIApplication.shared.endBackgroundTask(backgroundTask) }
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "csign.install") { [weak self] in
            guard let self else { return }
            UIApplication.shared.endBackgroundTask(self.backgroundTask)
            self.backgroundTask = .invalid
        }
        // Stop the server after a generous window.
        DispatchQueue.main.asyncAfter(deadline: .now() + 600) { [weak self] in
            self?.server.stop()
        }
    }

    // MARK: Diagnostics

    func serverSelfTest() async -> Bool {
        let probe = Storage.work.appendingPathComponent("probe.txt")
        try? Data("csign-ok".utf8).write(to: probe)
        let test = LocalFileServer()
        defer { test.stop() }
        guard let port = try? await test.start(serving: ["/probe.txt": probe]),
              let url = URL(string: "http://127.0.0.1:\(port)/probe.txt"),
              let (data, _) = try? await URLSession.shared.data(from: url) else { return false }
        return String(decoding: data, as: UTF8.self) == "csign-ok"
    }

    func manifestServiceReachable(_ service: String) async -> Bool {
        guard let url = URL(string: service.isEmpty ? Self.defaultManifestService : service) else { return false }
        var req = URLRequest(url: url, timeoutInterval: 8)
        req.httpMethod = "GET"
        guard let (_, resp) = try? await URLSession.shared.data(for: req) else { return false }
        return (resp as? HTTPURLResponse).map { $0.statusCode < 500 } ?? false
    }
}
