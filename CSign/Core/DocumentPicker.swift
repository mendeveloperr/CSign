import UIKit
import UniformTypeIdentifiers

/// UIKit document picker presented from the top-most controller.
/// Works reliably from sheets (SwiftUI .fileImporter breaks when nested) and copies files into the sandbox.
final class DocumentPicker: NSObject, UIDocumentPickerDelegate {
    static let shared = DocumentPicker()
    private var completion: (([URL]) -> Void)?

    func pick(types: [UTType] = [.item], multiple: Bool = false, completion: @escaping ([URL]) -> Void) {
        guard let top = Self.topController() else {
            logEvent("Не удалось открыть выбор файлов: нет активного окна", .error)
            return
        }
        self.completion = completion
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.delegate = self
        picker.allowsMultipleSelection = multiple
        picker.overrideUserInterfaceStyle = .dark
        picker.shouldShowFileExtensions = true
        top.present(picker, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        let handler = completion
        completion = nil
        // asCopy files live in tmp/Inbox: move them into our work folder right away
        let local = urls.compactMap { try? importPickedFile($0) }
        handler?(local)
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        completion = nil
    }

    static func topController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }
}

enum ImportKind {
    case ipa, p12, provision, unknown

    init(_ url: URL) {
        switch url.pathExtension.lowercased() {
        case "ipa", "tipa": self = .ipa
        case "p12", "pfx": self = .p12
        case "mobileprovision", "provisionprofile": self = .provision
        default: self = .unknown
        }
    }
}

/// Copies a picked or opened file into our sandbox (handles security-scoped URLs).
func importPickedFile(_ url: URL, into folder: URL = Storage.work) throws -> URL {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    let dest = folder.appendingPathComponent(url.lastPathComponent)
    if dest.standardizedFileURL == url.standardizedFileURL { return dest }
    try? FileManager.default.removeItem(at: dest)
    var coordError: NSError?
    var copyError: Error?
    NSFileCoordinator().coordinate(readingItemAt: url, options: .withoutChanges, error: &coordError) { readURL in
        do { try FileManager.default.copyItem(at: readURL, to: dest) } catch { copyError = error }
    }
    if let error = copyError ?? coordError { throw error }
    return dest
}
