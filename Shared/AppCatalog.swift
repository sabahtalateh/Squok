//
//  AppCatalog.swift
//  Shared between Squok and SquokWidget
//

import AppKit
import Foundation

/// An application found on disk.
nonisolated struct InstalledApp: Hashable, Identifiable, Sendable {
    let bundleID: String
    let name: String
    let path: String

    var id: String { bundleID }
}

/// Finds installed applications in the standard locations.
nonisolated enum AppScanner {
    static func scan() -> [InstalledApp] {
        // The sandbox redirects NSHomeDirectory() into the container, so use the real home folder.
        let realHome = getpwuid(getuid()).flatMap { String(validatingCString: $0.pointee.pw_dir) }
            ?? NSHomeDirectory()

        let roots = [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            URL(fileURLWithPath: "/System/Applications", isDirectory: true),
            URL(fileURLWithPath: realHome, isDirectory: true).appendingPathComponent("Applications", isDirectory: true)
        ]

        var appsByID: [String: InstalledApp] = [:]
        for root in roots {
            // Resolve symlinks (e.g. Safari) so icons come from the real app, without the alias arrow.
            for url in appBundles(in: root, depth: 2).map({ $0.resolvingSymlinksInPath() }) {
                guard let bundleID = bundleIdentifier(of: url),
                      appsByID[bundleID] == nil else { continue }
                let name = FileManager.default.displayName(atPath: url.path)
                    .replacingOccurrences(of: ".app", with: "", options: [.anchored, .backwards])
                appsByID[bundleID] = InstalledApp(bundleID: bundleID, name: name, path: url.path)
            }
        }

        // Some different apps share a display name (e.g. "Siri" and "Siri AI" both show as "Siri");
        // fall back to the bundle's file name for those.
        let nameCounts = Dictionary(grouping: appsByID.values, by: \.name).mapValues(\.count)
        for (id, app) in appsByID where nameCounts[app.name, default: 0] > 1 {
            let fileName = URL(fileURLWithPath: app.path).deletingPathExtension().lastPathComponent
            appsByID[id] = InstalledApp(bundleID: app.bundleID, name: fileName, path: app.path)
        }

        return appsByID.values.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    /// Reads the bundle ID, following symlinks and falling back to Info.plist when `Bundle` can't open it.
    private static func bundleIdentifier(of url: URL) -> String? {
        let resolved = url.resolvingSymlinksInPath()
        if let id = Bundle(url: resolved)?.bundleIdentifier { return id }
        let plist = resolved.appendingPathComponent("Contents/Info.plist")
        return NSDictionary(contentsOf: plist)?["CFBundleIdentifier"] as? String
    }

    /// Returns `.app` bundles in `directory`, descending into plain folders (e.g. "Utilities") up to `depth` levels.
    private static func appBundles(in directory: URL, depth: Int) -> [URL] {
        guard depth > 0,
              let contents = try? FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [.isDirectoryKey],
                // Not .skipsHiddenFiles: macOS flags the Safari link in /Applications as hidden.
                options: []
              ) else {
            return []
        }

        var result: [URL] = []
        for url in contents where !url.lastPathComponent.hasPrefix(".") {
            if url.pathExtension == "app" {
                result.append(url)
            } else if (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                result.append(contentsOf: appBundles(in: url, depth: depth - 1))
            }
        }
        return result
    }
}

nonisolated enum IconRenderer {
    /// Renders the app icon into a bitmap of exactly `size`×`size` pixels and encodes it as PNG.
    static func pngIcon(forFile path: String, size: Int) -> Data? {
        let icon = NSWorkspace.shared.icon(forFile: path)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: size,
            pixelsHigh: size,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }

        rep.size = NSSize(width: size, height: size)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        icon.draw(in: NSRect(x: 0, y: 0, width: size, height: size),
                  from: .zero, operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()

        return rep.representation(using: .png, properties: [:])
    }
}
