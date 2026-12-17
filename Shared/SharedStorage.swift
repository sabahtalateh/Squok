//
//  SharedStorage.swift
//  Squok
//

import Foundation

nonisolated enum SharedStorage {
    static let widgetKind = "SquokWidget"
    static let urlScheme = "squok"

    /// `squok://open?bundle=<bundle id>`
    static func launchURL(for bundleID: String) -> URL? {
        var components = URLComponents()
        components.scheme = urlScheme
        components.host = "open"
        components.queryItems = [URLQueryItem(name: "bundle", value: bundleID)]
        return components.url
    }

    /// Extracts the bundle id from a launch URL.
    static func bundleID(fromLaunchURL url: URL) -> String? {
        guard url.scheme == urlScheme, url.host == "open",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return nil
        }
        return components.queryItems?.first(where: { $0.name == "bundle" })?.value
    }
}
