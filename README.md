<p align="center">
  <img src="Squok/Assets.xcassets/AppIcon.appiconset/icon_256x256.png" width="128" alt="Squok icon">
</p>

<h1 align="center">Squok</h1>

<p align="center"><b>Square dock — it is Squok.</b> Quack.</p>

---

Squok is a tiny macOS desktop widget that works like a little square Dock: pick your
favorite apps, put them on the desktop, click an icon to launch it. That's it. The duck
insisted on being in the icon, and nobody had the heart to say no.

## What it does

- 🟥 **Small** widget: 2 × 2 apps
- 🟦 **Medium** widget: 4 × 2 apps
- 🟩 **Large** widget: 4 × 4 apps, with names
- 🦆 Click an icon and the app opens. Deleted an app? It quietly waddles out of the widget.

## Getting your duck in a row

1. Open **Squok** once. It shows a short how-to and leaves.
2. Right-click the desktop and choose **Edit Widgets…**
3. Find **Squok** and drag the **Apps** widget onto the desktop.
4. Right-click the widget, choose **Edit "Apps"** and pick your apps.

## Building

Open `Squok.xcodeproj` in Xcode and run the **Squok** scheme. Runs on macOS 14 or later.

The app has no real window of its own: it hosts the widget and launches apps for it
through `squok://open?bundle=<bundle id>` links.

## The icon

The icon is drawn in code, no design tools involved:

```bash
swiftc -O Design/make_icon.swift -o /tmp/make_icon && /tmp/make_icon icon_1024.png
```
