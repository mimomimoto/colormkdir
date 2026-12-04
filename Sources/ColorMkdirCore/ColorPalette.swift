import Foundation

/// Named colors: the built-in macOS system palette merged with the user's `colors.json`.
public struct ColorPalette: Sendable {
    public static let builtin: [String: String] = [
        "r": "#ff3b30", "red": "#ff3b30",
        "o": "#ff9500", "orange": "#ff9500",
        "y": "#ffcc00", "yellow": "#ffcc00",
        "g": "#34c759", "green": "#34c759",
        "b": "#007aff", "blue": "#007aff",
        "p": "#af52de", "purple": "#af52de",
        "pink": "#ff2d55",
        "gray": "#8e8e93", "grey": "#8e8e93",
    ]

    public private(set) var colors: [String: String]

    public init(colors: [String: String] = ColorPalette.builtin) {
        self.colors = colors
    }

    /// `$XDG_CONFIG_HOME/colormkdir/colors.json`, or `~/.config/colormkdir/colors.json`.
    public static func configURL(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        home: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> URL {
        let base: URL
        if let xdg = environment["XDG_CONFIG_HOME"], !xdg.isEmpty {
            base = URL(fileURLWithPath: xdg, isDirectory: true)
        } else {
            base = home.appendingPathComponent(".config", isDirectory: true)
        }
        return base.appendingPathComponent("colormkdir/colors.json")
    }

    /// Built-in colors overridden and extended by the JSON object at `url`, if the file exists.
    public static func load(from url: URL = configURL()) throws -> ColorPalette {
        var palette = ColorPalette()
        guard FileManager.default.fileExists(atPath: url.path) else { return palette }
        let data = try Data(contentsOf: url)
        guard let user = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
            throw ColorMkdirError("invalid color list: \(url.path) (expected {\"name\": \"#rrggbb\", ...})")
        }
        palette.colors.merge(user) { _, new in new }
        return palette
    }

    /// Resolves a color name from the palette, or a literal hex code.
    public func resolve(_ spec: String) throws -> RGBColor {
        if let code = colors[spec] {
            guard let color = RGBColor(hex: code) else {
                throw ColorMkdirError("invalid color code for '\(spec)': \(code)")
            }
            return color
        }
        if let color = RGBColor(hex: spec) { return color }
        throw ColorMkdirError("unknown color '\(spec)' (run 'colormkdir -l' to list colors)")
    }
}
