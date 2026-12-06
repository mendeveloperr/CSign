import UIKit

struct AppIconOption: Identifiable, Hashable {
    let id: String          // asset name; "AppIcon" = primary
    let title: String

    var alternateName: String? { id == "AppIcon" ? nil : id }
    var previewAsset: String { "Preview\(id)" }

    static let all: [AppIconOption] = [
        .init(id: "AppIcon", title: "Лаванда"),
        .init(id: "IconOcean", title: "Океан"),
        .init(id: "IconMint", title: "Мята"),
        .init(id: "IconPeach", title: "Персик"),
        .init(id: "IconRose", title: "Роза"),
        .init(id: "IconAmoled", title: "AMOLED"),
        .init(id: "IconLight", title: "Светлая")
    ]
}

enum AppIconManager {
    private static let key = "selectedAppIcon"

    /// The icon actually on the home screen. On re-signed apps `alternateIconName` can come back nil
    /// after relaunch even though the alternate icon stays applied, so the saved choice wins.
    @MainActor static var current: String {
        if let system = UIApplication.shared.alternateIconName { return system }
        if let saved = UserDefaults.standard.string(forKey: key),
           AppIconOption.all.contains(where: { $0.id == saved }) { return saved }
        return "AppIcon"
    }

    @MainActor static func set(_ option: AppIconOption) async throws {
        guard UIApplication.shared.supportsAlternateIcons else {
            throw SignError.message("Смена иконки недоступна на этом устройстве")
        }
        try await UIApplication.shared.setAlternateIconName(option.alternateName)
        UserDefaults.standard.set(option.id, forKey: key)
        AppLogger.shared.log("Иконка приложения: \(option.title)", .success)
    }
}
