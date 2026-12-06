import Foundation

struct LogEntry: Identifiable, Codable, Hashable {
    enum Level: String, Codable { case info, success, warning, error }
    var id = UUID()
    var date = Date()
    var level: Level
    var message: String
}

@MainActor
final class AppLogger: ObservableObject {
    static let shared = AppLogger()

    @Published private(set) var entries: [LogEntry] = []
    private let fileURL = Storage.documents.appendingPathComponent("logs.json")
    private let limit = 500

    private init() {
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([LogEntry].self, from: data) {
            entries = saved
        }
    }

    func log(_ message: String, _ level: LogEntry.Level = .info) {
        entries.append(LogEntry(level: level, message: message))
        if entries.count > limit { entries.removeFirst(entries.count - limit) }
        persist()
    }

    func clear() {
        entries.removeAll()
        persist()
    }

    var plainText: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return entries.map { "[\(f.string(from: $0.date))] [\($0.level.rawValue.uppercased())] \($0.message)" }
            .joined(separator: "\n")
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}

/// Thread-safe logging entry point usable from background work.
func logEvent(_ message: String, _ level: LogEntry.Level = .info) {
    Task { @MainActor in AppLogger.shared.log(message, level) }
}

enum Storage {
    static let documents: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    static func dir(_ name: String) -> URL {
        let url = documents.appendingPathComponent(name, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static var certificates: URL { dir("Certificates") }
    static var signed: URL { dir("Signed") }
    static var work: URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("CSignWork", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func sizeString(_ url: URL) -> String {
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    static func directorySize(_ url: URL) -> Int64 {
        guard let e = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        var total: Int64 = 0
        for case let f as URL in e {
            total += Int64((try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
        return total
    }
}
