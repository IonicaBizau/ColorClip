import AppKit

/// Output formats the picked color can be copied in.
enum ColorFormat: String, CaseIterable, Identifiable {
    case hex = "HEX"
    case rgb = "RGB"
    case rgba = "RGBA"
    case hsl = "HSL"
    case hsb = "HSB"
    case swiftUI = "Swift"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .hex: return "HEX"
        case .rgb: return "RGB"
        case .rgba: return "RGBA"
        case .hsl: return "HSL"
        case .hsb: return "HSB"
        case .swiftUI: return "SwiftUI"
        }
    }

    /// Renders a color into this format's string representation.
    func string(from color: NSColor) -> String {
        let c = color.usingColorSpace(.sRGB) ?? color
        let r = c.redComponent, g = c.greenComponent, b = c.blueComponent

        switch self {
        case .hex:
            return HexUtils.hexString(from: c)
        case .rgb:
            return String(format: "rgb(%d, %d, %d)", i(r), i(g), i(b))
        case .rgba:
            return String(format: "rgba(%d, %d, %d, 1)", i(r), i(g), i(b))
        case .hsl:
            let (h, s, l) = ColorFormat.hslComponents(r: r, g: g, b: b)
            return String(format: "hsl(%d, %d%%, %d%%)",
                          Int((h * 360).rounded()),
                          Int((s * 100).rounded()),
                          Int((l * 100).rounded()))
        case .hsb:
            var h: CGFloat = 0, s: CGFloat = 0, br: CGFloat = 0, a: CGFloat = 0
            c.getHue(&h, saturation: &s, brightness: &br, alpha: &a)
            return String(format: "hsb(%d, %d%%, %d%%)",
                          Int((h * 360).rounded()),
                          Int((s * 100).rounded()),
                          Int((br * 100).rounded()))
        case .swiftUI:
            return String(format: "Color(red: %.3f, green: %.3f, blue: %.3f)", r, g, b)
        }
    }

    private func i(_ v: CGFloat) -> Int { Int((v * 255).rounded()) }

    private static func hslComponents(r: CGFloat, g: CGFloat, b: CGFloat)
        -> (CGFloat, CGFloat, CGFloat)
    {
        let maxV = max(r, g, b), minV = min(r, g, b)
        let l = (maxV + minV) / 2
        let d = maxV - minV
        guard d > 0 else { return (0, 0, l) }
        let s = l > 0.5 ? d / (2 - maxV - minV) : d / (maxV + minV)
        var h: CGFloat
        switch maxV {
        case r: h = (g - b) / d + (g < b ? 6 : 0)
        case g: h = (b - r) / d + 2
        default: h = (r - g) / d + 4
        }
        h /= 6
        return (h, s, l)
    }
}
