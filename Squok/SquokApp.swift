//
//  SquokApp.swift
//  Squok
//
//  Created by Aleksandr Kravtsov on 17.12.2026.
//

import AppKit
import SwiftUI
import WidgetKit

/// The app only hosts the widget and launches apps for it; started by hand it shows a short welcome window.
/// `LSUIElement` in Info.plist keeps it out of the Dock.
@main
struct SquokApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

/// Handles `squok://` URLs coming from the widget, then quits.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Started by hand (or from Xcode) rather than by a widget URL: redraw the widgets with
        // the current build and show how to add the widget. Closing the window quits the app.
        let isDefaultLaunch = notification.userInfo?[NSApplication.launchIsDefaultUserInfoKey] as? Bool ?? true
        if isDefaultLaunch {
            WidgetCenter.shared.reloadAllTimelines()
            WelcomeWindow.show()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        let group = DispatchGroup()
        for url in urls {
            group.enter()
            AppLauncher.open(url) { group.leave() }
        }
        group.notify(queue: .main) {
            NSApp.terminate(nil)
        }
    }
}

/// Launches applications requested through `squok://open?bundle=<bundle id>`.
enum AppLauncher {
    static func open(_ url: URL, completion: @escaping () -> Void) {
        guard let bundleID = SharedStorage.bundleID(fromLaunchURL: url),
              let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
            NSSound.beep()
            completion()
            return
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: appURL, configuration: configuration) { _, error in
            if let error {
                print("Failed to open \(bundleID): \(error)")
            }
            DispatchQueue.main.async(execute: completion)
        }
    }
}
