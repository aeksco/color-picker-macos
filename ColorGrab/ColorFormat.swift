//
//  ColorFormat.swift
//  ColorGrab
//

import Foundation

/// Output notations for a picked color. Hex is the canonical stored form; the rest are derived from it.
enum ColorFormat: String, CaseIterable, Identifiable {
    case hex, rgb, hsl, hsb, lab, lch, oklab, oklch

    static let `default`: ColorFormat = .hex

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .hex: "Hex"
        case .rgb: "RGB"
        case .hsl: "HSL"
        case .hsb: "HSB"
        case .lab: "Lab"
        case .lch: "LCH"
        case .oklab: "OKLab"
        case .oklch: "OKLCH"
        }
    }

    /// Formats an sRGB color given its components in 0...1.
    func string(for color: SRGBColor) -> String {
        switch self {
        case .hex:
            return String(format: "#%02X%02X%02X", color.red8, color.green8, color.blue8)
        case .rgb:
            return "rgb(\(color.red8), \(color.green8), \(color.blue8))"
        case .hsl:
            let (h, s, l) = color.hsl
            return "hsl(\(num(h, 0)), \(num(s * 100, 0))%, \(num(l * 100, 0))%)"
        case .hsb:
            let (h, s, b) = color.hsb
            return "hsb(\(num(h, 0)), \(num(s * 100, 0))%, \(num(b * 100, 0))%)"
        case .lab:
            let (l, a, b) = color.lab
            return "lab(\(num(l, 1)) \(num(a, 1)) \(num(b, 1)))"
        case .lch:
            let (l, c, h) = color.lch
            return "lch(\(num(l, 1)) \(num(c, 1)) \(num(h, 1)))"
        case .oklab:
            let (l, a, b) = color.oklab
            return "oklab(\(num(l, 3)) \(num(a, 3)) \(num(b, 3)))"
        case .oklch:
            let (l, c, h) = color.oklch
            return "oklch(\(num(l, 3)) \(num(c, 3)) \(num(h, 1)))"
        }
    }

    /// Fixed-decimal formatting that never prints "-0".
    private func num(_ value: Double, _ decimals: Int) -> String {
        let scale = pow(10.0, Double(decimals))
        var rounded = (value * scale).rounded() / scale
        if rounded == 0 { rounded = 0 }   // normalizes -0.0
        return String(format: "%.\(decimals)f", rounded)
    }
}

/// An sRGB color with components in 0...1, plus conversions to the other spaces.
struct SRGBColor: Hashable {
    var r: Double
    var g: Double
    var b: Double

    var red8: Int { Self.byte(r) }
    var green8: Int { Self.byte(g) }
    var blue8: Int { Self.byte(b) }

    private static func byte(_ v: Double) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }

    // MARK: HSL / HSB

    /// Hue in degrees (0..<360), saturation and lightness in 0...1.
    var hsl: (h: Double, s: Double, l: Double) {
        let maxC = max(r, g, b), minC = min(r, g, b), delta = maxC - minC
        let l = (maxC + minC) / 2
        let s = delta == 0 ? 0 : delta / (1 - abs(2 * l - 1))
        return (hue, s, l)
    }

    /// Hue in degrees (0..<360), saturation and brightness in 0...1.
    var hsb: (h: Double, s: Double, b: Double) {
        let maxC = max(r, g, b), minC = min(r, g, b), delta = maxC - minC
        let s = maxC == 0 ? 0 : delta / maxC
        return (hue, s, maxC)
    }

    private var hue: Double {
        let maxC = max(r, g, b), minC = min(r, g, b), delta = maxC - minC
        guard delta > 0 else { return 0 }
        var h: Double
        if maxC == r {
            h = 60 * ((g - b) / delta).truncatingRemainder(dividingBy: 6)
        } else if maxC == g {
            h = 60 * ((b - r) / delta + 2)
        } else {
            h = 60 * ((r - g) / delta + 4)
        }
        if h < 0 { h += 360 }
        return h
    }

    // MARK: Linear light / XYZ

    private static func linearize(_ c: Double) -> Double {
        c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }

    private var linear: (r: Double, g: Double, b: Double) {
        (Self.linearize(r), Self.linearize(g), Self.linearize(b))
    }

    /// CIE XYZ relative to D65 (the sRGB white point).
    private var xyzD65: (x: Double, y: Double, z: Double) {
        let (lr, lg, lb) = linear
        return (
            0.4123907993 * lr + 0.3575843394 * lg + 0.1804807884 * lb,
            0.2126390059 * lr + 0.7151686788 * lg + 0.0721923154 * lb,
            0.0193308187 * lr + 0.1191947798 * lg + 0.9505321522 * lb
        )
    }

    /// CIE XYZ relative to D50 (Bradford-adapted), which is what CSS `lab()` / `lch()` use.
    private var xyzD50: (x: Double, y: Double, z: Double) {
        let (x, y, z) = xyzD65
        return (
             1.0479298208405488 * x + 0.022946793341019088 * y - 0.05019222954313557 * z,
             0.029627815688159344 * x + 0.990434484573249 * y - 0.01707382502938514 * z,
            -0.009243058152591178 * x + 0.015055144896577895 * y + 0.7518742899580008 * z
        )
    }

    // MARK: CIELAB / LCH

    /// CIELAB (D50). L in 0...100.
    var lab: (l: Double, a: Double, b: Double) {
        let (x, y, z) = xyzD50
        let white = (x: 0.3457 / 0.3585, y: 1.0, z: (1.0 - 0.3457 - 0.3585) / 0.3585)
        let epsilon = 216.0 / 24389.0, kappa = 24389.0 / 27.0
        func f(_ t: Double) -> Double { t > epsilon ? cbrt(t) : (kappa * t + 16) / 116 }
        let fx = f(x / white.x), fy = f(y / white.y), fz = f(z / white.z)
        return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))
    }

    var lch: (l: Double, c: Double, h: Double) {
        let (l, a, b) = lab
        return (l, Self.chroma(a, b), Self.hueDegrees(a, b, minChroma: 0.02))
    }

    // MARK: OKLab / OKLCH

    /// OKLab. L in 0...1.
    var oklab: (l: Double, a: Double, b: Double) {
        let (lr, lg, lb) = linear
        let l = cbrt(0.4122214708 * lr + 0.5363325363 * lg + 0.0514459929 * lb)
        let m = cbrt(0.2119034982 * lr + 0.6806995451 * lg + 0.1073969566 * lb)
        let s = cbrt(0.0883024619 * lr + 0.2817188376 * lg + 0.6299787005 * lb)
        return (
            0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        )
    }

    var oklch: (l: Double, c: Double, h: Double) {
        let (l, a, b) = oklab
        return (l, Self.chroma(a, b), Self.hueDegrees(a, b, minChroma: 0.0002))
    }

    // MARK: Helpers

    private static func chroma(_ a: Double, _ b: Double) -> Double { (a * a + b * b).squareRoot() }

    /// Hue angle in 0..<360; near-achromatic colors report 0 rather than numerical noise.
    private static func hueDegrees(_ a: Double, _ b: Double, minChroma: Double) -> Double {
        guard chroma(a, b) >= minChroma else { return 0 }
        var h = atan2(b, a) * 180 / .pi
        if h < 0 { h += 360 }
        return h
    }
}
