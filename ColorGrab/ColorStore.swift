//
//  ColorStore.swift
//  ColorGrab
//

import AppKit
import Observation
import SwiftUI

/// A picked color, stored as an uppercase `#RRGGBB` sRGB hex string.
struct PickedColor: Identifiable, Hashable {
    let hex: String

    var id: String { hex }
    var nsColor: NSColor { NSColor(hex: hex) ?? .black }
    var color: Color { Color(nsColor: nsColor) }

    var srgb: SRGBColor {
        let c = nsColor
        return SRGBColor(r: c.redComponent, g: c.greenComponent, b: c.blueComponent)
    }

    /// The color written in the given notation, e.g. `rgb(58, 123, 213)`.
    func formatted(_ format: ColorFormat) -> String {
        format.string(for: srgb)
    }
}

/// Keeps the most recently picked colors (newest first), persisted in UserDefaults.
@Observable
final class ColorStore {
    static let capacity = 10
    private static let defaultsKey = "recentColorHexes"

    private(set) var colors: [PickedColor] = []
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.stringArray(forKey: Self.defaultsKey) ?? []
        colors = saved
            .filter { NSColor(hex: $0) != nil }
            .prefix(Self.capacity)
            .map(PickedColor.init)
    }

    /// Adds a color to the top of the list. Re-picking an existing color moves it to the top.
    @discardableResult
    func add(_ color: NSColor) -> PickedColor? {
        guard let hex = color.hexString else { return nil }
        let picked = PickedColor(hex: hex)
        colors.removeAll { $0.hex == hex }
        colors.insert(picked, at: 0)
        if colors.count > Self.capacity {
            colors.removeLast(colors.count - Self.capacity)
        }
        save()
        return picked
    }

    func remove(_ color: PickedColor) {
        colors.removeAll { $0 == color }
        save()
    }

    func clear() {
        colors.removeAll()
        save()
    }

    private func save() {
        defaults.set(colors.map(\.hex), forKey: Self.defaultsKey)
    }
}

extension NSColor {
    /// The color as `#RRGGBB` in sRGB, or nil if it can't be converted.
    var hexString: String? {
        guard let srgb = usingColorSpace(.sRGB) else { return nil }
        func byte(_ component: CGFloat) -> Int {
            Int((min(max(component, 0), 1) * 255).rounded())
        }
        return String(
            format: "#%02X%02X%02X",
            byte(srgb.redComponent), byte(srgb.greenComponent), byte(srgb.blueComponent)
        )
    }

    /// Parses `#RRGGBB` / `RRGGBB` into an sRGB color.
    convenience init?(hex: String) {
        var digits = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if digits.hasPrefix("#") { digits.removeFirst() }
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        self.init(
            srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }
}

enum Clipboard {
    static func copy(_ string: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(string, forType: .string)
    }
}
