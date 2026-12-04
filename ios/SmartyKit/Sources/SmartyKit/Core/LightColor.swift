import Foundation

/// A colour in CIE 1931 xy space, the format the Hue API uses.
public struct LightColor: Codable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    /// Values are clamped to 0...1.
    public init(x: Double, y: Double) {
        self.x = min(max(x, 0), 1)
        self.y = min(max(y, 0), 1)
    }

    /// D65 white point.
    public static let white = LightColor(x: 0.3127, y: 0.3290)
}

/// The triangle of xy colours a bulb can reproduce.
public struct ColorGamut: Codable, Hashable, Sendable {
    public var red: LightColor
    public var green: LightColor
    public var blue: LightColor

    public init(red: LightColor, green: LightColor, blue: LightColor) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Hue gamut A (older LivingColors, Bloom, Iris).
    public static let gamutA = ColorGamut(
        red: LightColor(x: 0.704, y: 0.296),
        green: LightColor(x: 0.2151, y: 0.7106),
        blue: LightColor(x: 0.138, y: 0.08)
    )
    /// Hue gamut B (first-generation colour bulbs).
    public static let gamutB = ColorGamut(
        red: LightColor(x: 0.675, y: 0.322),
        green: LightColor(x: 0.409, y: 0.518),
        blue: LightColor(x: 0.167, y: 0.04)
    )
    /// Hue gamut C (current colour bulbs and light strips).
    public static let gamutC = ColorGamut(
        red: LightColor(x: 0.6915, y: 0.3083),
        green: LightColor(x: 0.17, y: 0.7),
        blue: LightColor(x: 0.1532, y: 0.0475)
    )

    /// Whether the colour lies inside (or on the edge of) the triangle.
    public func contains(_ point: LightColor) -> Bool {
        func cross(_ a: LightColor, _ b: LightColor, _ p: LightColor) -> Double {
            (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
        }
        let d1 = cross(red, green, point)
        let d2 = cross(green, blue, point)
        let d3 = cross(blue, red, point)
        let hasNegative = d1 < 0 || d2 < 0 || d3 < 0
        let hasPositive = d1 > 0 || d2 > 0 || d3 > 0
        return !(hasNegative && hasPositive)
    }

    /// Returns the colour itself if reproducible, otherwise the nearest point
    /// on the gamut's edge.
    public func clamped(_ point: LightColor) -> LightColor {
        guard !contains(point) else { return point }
        let candidates = [
            Self.closestPoint(on: red, green, to: point),
            Self.closestPoint(on: green, blue, to: point),
            Self.closestPoint(on: blue, red, to: point),
        ]
        return candidates.min { lhs, rhs in
            Self.distanceSquared(lhs, point) < Self.distanceSquared(rhs, point)
        } ?? point
    }

    private static func closestPoint(on a: LightColor, _ b: LightColor, to p: LightColor) -> LightColor {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let lengthSquared = dx * dx + dy * dy
        guard lengthSquared > 0 else { return a }
        let t = min(max(((p.x - a.x) * dx + (p.y - a.y) * dy) / lengthSquared, 0), 1)
        return LightColor(x: a.x + t * dx, y: a.y + t * dy)
    }

    private static func distanceSquared(_ a: LightColor, _ b: LightColor) -> Double {
        (a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)
    }
}

/// An sRGB colour with components in 0...1, used by colour pickers.
public struct RGBColor: Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = min(max(red, 0), 1)
        self.green = min(max(green, 0), 1)
        self.blue = min(max(blue, 0), 1)
    }
}

/// Converts between sRGB (what the colour picker gives) and CIE xy (what the
/// bridge expects), using the standard sRGB/D65 matrices.
public enum ColorConversion {
    public static func xy(from rgb: RGBColor) -> LightColor {
        let r = linearize(rgb.red)
        let g = linearize(rgb.green)
        let b = linearize(rgb.blue)

        let x = r * 0.4124 + g * 0.3576 + b * 0.1805
        let y = r * 0.2126 + g * 0.7152 + b * 0.0722
        let z = r * 0.0193 + g * 0.1192 + b * 0.9505
        let sum = x + y + z
        guard sum > 0 else { return .white }
        return LightColor(x: x / sum, y: y / sum)
    }

    /// The brightest sRGB colour with the given chromaticity. Brightness is
    /// controlled separately, so this is what a swatch should show.
    public static func rgb(from color: LightColor) -> RGBColor {
        guard color.y > 0 else { return RGBColor(red: 0, green: 0, blue: 0) }
        let luminance = 1.0
        let x = luminance / color.y * color.x
        let z = luminance / color.y * (1 - color.x - color.y)

        var r = max(x * 3.2406 - luminance * 1.5372 - z * 0.4986, 0)
        var g = max(-x * 0.9689 + luminance * 1.8758 + z * 0.0415, 0)
        var b = max(x * 0.0557 - luminance * 0.2040 + z * 1.0570, 0)

        let maximum = max(r, g, b)
        if maximum > 1 {
            r /= maximum
            g /= maximum
            b /= maximum
        }
        return RGBColor(red: delinearize(r), green: delinearize(g), blue: delinearize(b))
    }

    private static func linearize(_ value: Double) -> Double {
        value > 0.04045 ? pow((value + 0.055) / 1.055, 2.4) : value / 12.92
    }

    private static func delinearize(_ value: Double) -> Double {
        value <= 0.0031308 ? 12.92 * value : 1.055 * pow(value, 1 / 2.4) - 0.055
    }
}
