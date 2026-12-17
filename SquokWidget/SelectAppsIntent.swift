//
//  SelectAppsIntent.swift
//  SquokWidget
//

import AppIntents
import WidgetKit

/// An installed application that can be picked in the widget's "Edit Widget" panel.
struct LaunchableApp: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Application"
    static let defaultQuery = LaunchableAppQuery()

    /// Bundle identifier.
    let id: String
    let name: String
    let path: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            image: IconRenderer.pngIcon(forFile: path, size: 64).map { .init(data: $0, isTemplate: false) }
        )
    }

    init(_ app: InstalledApp) {
        id = app.bundleID
        name = app.name
        path = app.path
    }
}

/// Supplies the list of installed applications to the widget configuration UI.
struct LaunchableAppQuery: EntityStringQuery {
    func entities(for identifiers: [LaunchableApp.ID]) async throws -> [LaunchableApp] {
        let apps = Dictionary(AppScanner.scan().map { ($0.bundleID, $0) }, uniquingKeysWith: { first, _ in first })
        // Keep the order of `identifiers`: it's the order the user arranged.
        return identifiers.compactMap { apps[$0].map(LaunchableApp.init) }
    }

    func entities(matching string: String) async throws -> [LaunchableApp] {
        AppScanner.scan()
            .filter { $0.name.localizedCaseInsensitiveContains(string) }
            .map(LaunchableApp.init)
    }

    func suggestedEntities() async throws -> [LaunchableApp] {
        AppScanner.scan().map(LaunchableApp.init)
    }
}

/// Widget configuration: right-click the widget → Edit Widget → pick apps.
struct SelectAppsIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Choose Apps"
    static let description = IntentDescription("Pick the applications to show in the widget.")

    /// Up to as many apps as the grid holds (2×2, 4×2, 4×4); a plain number here would mean "exactly", which hides the delete button.
    @Parameter(title: "Apps", size: [
        .systemSmall: IntentCollectionSize(min: 0, max: 4),
        .systemMedium: IntentCollectionSize(min: 0, max: 8),
        .systemLarge: IntentCollectionSize(min: 0, max: 16)
    ])
    var apps: [LaunchableApp]?
}
