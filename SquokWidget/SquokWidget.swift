//
//  SquokWidget.swift
//  SquokWidget
//
//  Created by Aleksandr Kravtsov on 17.12.2026.
//

import AppKit
import SwiftUI
import WidgetKit

/// A pinned app together with its pre-rendered icon from the App Group container.
struct WidgetApp: Identifiable {
    let bundleID: String
    let name: String
    let icon: NSImage?

    var id: String { bundleID }
}

struct AppsEntry: TimelineEntry {
    let date: Date
    let apps: [WidgetApp]
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> AppsEntry {
        AppsEntry(date: .now, apps: [])
    }

    func snapshot(for configuration: SelectAppsIntent, in context: Context) async -> AppsEntry {
        let entry = makeEntry(for: configuration)
        // The widget gallery shows a fresh, unconfigured widget. Show the apps of a widget the user has
        // already set up; if there is none yet, show built-in apps as an example.
        if context.isPreview && entry.apps.isEmpty {
            if let configured = await Self.configuredEntry() { return configured }
            return AppsEntry(date: .now, apps: Self.sampleApps)
        }
        return entry
    }

    /// Apps of the first widget on the desktop that has any chosen.
    private static func configuredEntry() async -> AppsEntry? {
        guard #available(macOS 15.0, *),
              let widgets = try? await WidgetCenter.shared.currentConfigurations() else { return nil }
        for widget in widgets where widget.kind == SharedStorage.widgetKind {
            guard let intent: SelectAppsIntent = widget.widgetConfigurationIntent() else { continue }
            let entry = Provider().makeEntry(for: intent)
            if !entry.apps.isEmpty { return entry }
        }
        return nil
    }

    /// Built-in macOS apps, present on every Mac, for the gallery preview.
    private static var sampleApps: [WidgetApp] {
        [
            "com.apple.finder", "com.apple.Safari", "com.apple.mail", "com.apple.iCal",
            "com.apple.Notes", "com.apple.Photos", "com.apple.Music", "com.apple.systempreferences",
            "com.apple.MobileSMS", "com.apple.FaceTime", "com.apple.reminders", "com.apple.Maps",
            "com.apple.calculator", "com.apple.TextEdit", "com.apple.Terminal", "com.apple.AppStore"
        ].compactMap { bundleID in
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
            let path = url.resolvingSymlinksInPath().path
            let name = FileManager.default.displayName(atPath: path)
                .replacingOccurrences(of: ".app", with: "", options: [.anchored, .backwards])
            return WidgetApp(
                bundleID: bundleID,
                name: name,
                icon: IconRenderer.pngIcon(forFile: path, size: 128).flatMap(NSImage.init(data:))
            )
        }
    }

    func timeline(for configuration: SelectAppsIntent, in context: Context) async -> Timeline<AppsEntry> {
        // Reloaded when its configuration changes in Edit Widget, and every 15 minutes
        // so apps deleted since then drop out.
        Timeline(entries: [makeEntry(for: configuration)], policy: .after(.now.addingTimeInterval(15 * 60)))
    }


    /// Apps chosen in "Edit Widget".
    fileprivate func makeEntry(for configuration: SelectAppsIntent) -> AppsEntry {
        // Skip apps that have been deleted.
        let apps = (configuration.apps ?? []).filter { FileManager.default.fileExists(atPath: $0.path) }.map { app in
            WidgetApp(
                bundleID: app.id,
                name: app.name,
                icon: IconRenderer.pngIcon(forFile: app.path, size: 128).flatMap(NSImage.init(data:))
            )
        }
        return AppsEntry(date: .now, apps: apps)
    }
}

struct SquokEntryView: View {
    /// Icon of the containing app (Squok.app/Contents/PlugIns/<this>.appex), for the empty state.
    static let hostAppIcon: NSImage? = {
        let appURL = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return IconRenderer.pngIcon(forFile: appURL.path, size: 128).flatMap(NSImage.init(data:))
    }()

    @Environment(\.widgetFamily) private var family
    /// The system's default widget margins (still reported with contentMarginsDisabled).
    @Environment(\.widgetContentMargins) private var margins
    let entry: AppsEntry

    /// Columns × rows of the icon grid for each size.
    private var layout: (columns: Int, rows: Int) {
        switch family {
        case .systemSmall: (2, 2)
        case .systemMedium: (4, 2)
        default: (4, 4)
        }
    }

    private var showsLabels: Bool { family == .systemLarge }

    var body: some View {
        if entry.apps.isEmpty {
            // Hint shown until apps are chosen.
            VStack(spacing: 12) {
                if let icon = Self.hostAppIcon {
                    if #available(macOS 15.0, *) {
                        Image(nsImage: icon)
                            .resizable()
                            .widgetAccentedRenderingMode(.fullColor)
                            .frame(width: 56, height: 56)
                    } else {
                        Image(nsImage: icon)
                            .resizable()
                            .frame(width: 56, height: 56)
                    }
                } else {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 40, weight: .regular))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("1. Right-click")
                    Text("2. Edit \u{201C}Apps\u{201D}")
                }
                .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(.secondary)
            .padding()
        } else {
            let visible = Array(entry.apps.prefix(layout.columns * layout.rows))
            // Tight spacing so icons get as much room as possible.
            Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                ForEach(0..<layout.rows, id: \.self) { row in
                    GridRow {
                        ForEach(0..<layout.columns, id: \.self) { column in
                            let index = row * layout.columns + column
                            if index < visible.count {
                                AppCell(app: visible[index], showsLabel: showsLabels)
                            } else {
                                Color.clear
                            }
                        }
                    }
                }
            }
            // Half of the system's default content margins (contentMarginsDisabled below).
            .padding(EdgeInsets(
                top: margins.top / 2,
                leading: margins.leading / 2,
                bottom: margins.bottom / 2,
                trailing: margins.trailing / 2
            ))
        }
    }
}

private struct AppCell: View {
    @Environment(\.colorScheme) private var colorScheme
    let app: WidgetApp
    let showsLabel: Bool

    var body: some View {
        if let url = SharedStorage.launchURL(for: app.bundleID) {
            Link(destination: url) {
                VStack(spacing: 4) {
                    icon
                        // Light theme: extra shadow on top of the one built into the icon image.
                        // Dark theme: a shadow is invisible on a dark plate, so use a soft light glow instead.
                        .shadow(
                            color: colorScheme == .dark ? .white.opacity(0.15) : .black.opacity(0.15),
                            radius: 8,
                            x: 0, y: 0
                        )
                    if showsLabel {
                        Text(app.name)
                            .font(.caption2)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .accessibilityLabel(app.name)
        }
    }

    @ViewBuilder
    private var icon: some View {
        if let image = app.icon {
            if #available(macOS 15.0, *) {
                // Keep app icons in color when the system renders the widget as glass (accented mode).
                Image(nsImage: image)
                    .resizable()
                    .widgetAccentedRenderingMode(.fullColor)
                    .aspectRatio(contentMode: .fit)
            } else {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            }
        } else {
            Image(systemName: "app.dashed")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .foregroundStyle(.secondary)
        }
    }
}

struct SquokWidget: Widget {
    let kind: String = SharedStorage.widgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectAppsIntent.self, provider: Provider()) { entry in
            SquokEntryView(entry: entry)
                // Transparent background; macOS draws its own plate underneath in full-color mode.
                .containerBackground(for: .widget) {
                    Color.clear
                }
        }
        // Let the icon grid use the space normally taken by the default margins.
        .contentMarginsDisabled()
        .configurationDisplayName("Apps")
        .description("Launch your favorite applications with one click.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

#Preview(as: .systemMedium) {
    SquokWidget()
} timeline: {
    AppsEntry(date: .now, apps: [
        "/System/Applications/Mail.app",
        "/System/Applications/Notes.app",
        "/System/Applications/Calendar.app",
        "/System/Applications/Music.app",
        "/System/Applications/Photos.app",
        "/System/Applications/Messages.app"
    ].map { path in
        WidgetApp(bundleID: path, name: (path as NSString).lastPathComponent,
                  icon: NSWorkspace.shared.icon(forFile: path))
    })
}
