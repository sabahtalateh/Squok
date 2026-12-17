<p align="center">
  <img src="Squok/Assets.xcassets/AppIcon.appiconset/icon_256x256.png" width="128" alt="Squok icon">
</p>

<h1 align="center">Squok</h1>

<p align="center"><b>Square dock — it is Squok.</b></p>

---

Squok is a macOS desktop widget that works like a small square Dock: pick your apps,
put the widget on the desktop, and click an icon to launch the app.

## Features

- **Small** widget: 2 × 2 apps
- **Medium** widget: 4 × 2 apps
- **Large** widget: 4 × 4 apps, with names
- Apps are chosen in Edit Widget from the apps installed on the Mac.
- Apps that are deleted disappear from the widget.

## Adding the widget

1. Open **Squok** once. It shows a short how-to.
2. Right-click the desktop and choose **Edit Widgets…**
3. Find **Squok** and drag the **Apps** widget onto the desktop.
4. Right-click the widget, choose **Edit "Apps"** and pick your apps.

## Building

Open `Squok.xcodeproj` in Xcode and run the **Squok** scheme. Runs on macOS 14 or later.

The app has no real window of its own: it hosts the widget and launches apps for it
through `squok://open?bundle=<bundle id>` links.
