import AppKit
import SwiftUI

/// Small window shown when the app is opened by hand: explains how to add the widget.
enum WelcomeWindow {
    private static var window: NSWindow?

    static func show() {
        let window = NSWindow(
            contentRect: .zero,
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: WelcomeView { window.close() })
        window.center()
        self.window = window

        // LSUIElement keeps widget-URL launches out of the Dock; show the Dock icon while this window is open.
        // Closing the window quits the app, which removes the icon again.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

private struct WelcomeView: View {
    let close: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)

            Text("Add the Squok widget")
                .font(.title2.weight(.semibold))

            VStack(alignment: .leading, spacing: 10) {
                step(1, "Right-click the desktop and choose **Edit Widgets…**")
                step(2, "Find **Squok** in the list and drag the **Apps** widget onto the desktop.")
                step(3, "Right-click the widget and choose **Edit “Apps”** to pick your apps.")
            }

            Button("Got It", action: close)
                .keyboardShortcut(.defaultAction)
                .controlSize(.large)
        }
        .padding(32)
        .frame(width: 400)
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(number)")
                .font(.callout.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
