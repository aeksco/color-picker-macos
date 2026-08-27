<p align="center">
  <img src="ColorGrab/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" alt="ColorGrab icon">
</p>

# ColorGrab

A tiny macOS menu bar color picker. Click the eyedropper in the menu bar, pick any color on screen, and get its code in the notation you want — with your last ten picks kept one click away.

## Features

- **Lives in the menu bar** — no Dock icon, no windows. Click the eyedropper icon to open the panel.
- **Pick a Color** uses the system magnifier loupe (`NSColorSampler`), so it works over any app. Press `Esc` to cancel.
- **Your notation** — a Format dropdown in the panel switches between Hex (default), RGB, HSL, HSB, Lab, LCH, OKLab, and OKLCH. Rows and the clipboard use whichever you choose; a freshly picked color is copied automatically.
- **Recent colors** — the last 10 picks, newest first, each with a swatch. Click a row to copy its value; right-click to remove it. Re-picking an existing color moves it to the top.
- **Persistent** — history survives relaunches (stored in `UserDefaults`).

## Requirements

- macOS 26.2 or later
- Xcode 26.3 or later (to build)

## Building

```sh
make release   # Release build → ./ColorGrab.app
make icon      # regenerate the app icon PNGs from Scripts/generate-icon.swift
make clean     # remove build/ and ColorGrab.app
```

`make release` runs `xcodebuild` with derived data in `./build/` and copies the product to `./ColorGrab.app`. Drag that bundle into `/Applications` (or just `open ColorGrab.app`) to use it.

You can also open `ColorGrab.xcodeproj` in Xcode and hit Run.

The app is ad-hoc signed ("Sign to Run Locally"), which is fine for personal use on the machine that built it. Set a development team in the target's Signing settings if you want to distribute it.

## Usage

1. Click the eyedropper icon in the menu bar.
2. Click **Pick a Color**. The panel closes and the loupe appears.
3. Click anywhere on screen. The color (in the selected format) is copied to your clipboard and added to the top of the list.
4. Open the panel again to see your recent colors; click any row to copy it.

## Project layout

| Path | What it is |
|---|---|
| `ColorGrab/ColorGrabApp.swift` | App entry point — a `MenuBarExtra` scene (window style) |
| `ColorGrab/PickerMenuView.swift` | The panel UI: pick button, recent-color rows, footer |
| `ColorGrab/ColorStore.swift` | Observable color history + `UserDefaults` persistence + hex conversion |
| `ColorGrab/ColorFormat.swift` | The format menu's options and the sRGB → HSL/HSB/Lab/LCH/OKLab/OKLCH math |
| `ColorGrab/Eyedropper.swift` | Thin wrapper around `NSColorSampler` |
| `ColorGrab/WindowAccessor.swift` | Grabs the panel's `NSWindow` so it can be dismissed before the loupe appears |
| `Scripts/generate-icon.swift` | Draws the app icon with CoreGraphics and writes the full `AppIcon.appiconset` |
| `Makefile` | `release`, `icon`, and `clean` targets |
