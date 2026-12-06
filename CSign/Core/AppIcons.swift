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
    @MainActor static var current: String { UIApplication.shared.alternateIconName ?? "AppIcon" }

    @MainActor static func set(_ option: AppIconOption) async throws {
        guard UIApplication.shared.supportsAlternateIcons else {
            throw SignError.message("Смена иконки недоступна на этом устройстве")
        }
        try await UIApplication.shared.setAlternateIconName(option.alternateName)
        AppLogger.shared.log("Иконка приложения: \(option.title)", .success)
    }
}
