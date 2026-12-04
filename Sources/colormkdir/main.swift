import AppKit
import Foundation

let version = "1.0.0"

// MARK: - Output helpers

var stderr = FileHandle.standardError

func printErr(_ message: String) {
    stderr.write(Data(("colormkdir: " + message + "\n").utf8))
}

func fail(_ message: String, code: Int32 = 1) -> Never {
    printErr(message)
    exit(code)
}

let usage = """
USAGE:
    colormkdir [-p] -m <color> <directory>...   Make directories with a colored icon
    colormkdir -c <color> <directory>...        Change the color of existing directories
    colormkdir -r <directory>...                Reset directories to the default icon
    colormkdir -l                               List available colors
    colormkdir -h | --help                      Show this help
    colormkdir --version                        Show version

OPTIONS:
    -p, --parents     With -m, create intermediate directories and do not fail
                      if the directory already exists

COLOR:
    A color name from the color list (see -l), or a hex code such as "#ff8800".

COLOR LIST:
    Built-in colors can be overridden or extended in
    $XDG_CONFIG_HOME/colormkdir/colors.json (default: ~/.config/colormkdir/colors.json):
        { "pink": "#ff69b4", "r": "#e53935" }
"""

// MARK: - Colors

let builtinColors: [String: String] = [
    "r": "#ff3b30", "red": "#ff3b30",
    "o": "#ff9500", "orange": "#ff9500",
    "y": "#ffcc00", "yellow": "#ffcc00",
    "g": "#34c759", "green": "#34c759",
    "b": "#007aff", "blue": "#007aff",
    "p": "#af52de", "purple": "#af52de",
    "pink": "#ff2d55",
    "gray": "#8e8e93", "grey": "#8e8e93",
]

var configURL: URL {
    let env = ProcessInfo.processInfo.environment
    let base: URL
    if let xdg = env["XDG_CONFIG_HOME"], !xdg.isEmpty {
        base = URL(fileURLWithPath: xdg)
    } else {
        base = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config")
    }
    return base.appendingPathComponent("colormkdir/colors.json")
}

func loadColors() -> [String: String] {
    var colors = builtinColors
    guard let data = try? Data(contentsOf: configURL) else { return colors }
    guard let user = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
        fail("invalid color list: \(configURL.path) (expected {\"name\": \"#rrggbb\"})")
    }
    for (name, code) in user { colors[name] = code }
    return colors
}

func parseHex(_ code: String) -> NSColor? {
    var hex = code.trimmingCharacters(in: .whitespaces)
    if hex.hasPrefix("#") { hex.removeFirst() }
    if hex.count == 3 { hex = hex.map { "\($0)\($0)" }.joined() }
    guard hex.count == 6, let value = UInt32(hex, radix: 16) else { return nil }
    return NSColor(
        srgbRed: CGFloat((value >> 16) & 0xff) / 255,
        green: CGFloat((value >> 8) & 0xff) / 255,
        blue: CGFloat(value & 0xff) / 255,
        alpha: 1)
}

func resolveColor(_ spec: String) -> NSColor {
    let colors = loadColors()
    if let code = colors[spec] {
        guard let color = parseHex(code) else { fail("invalid color code for '\(spec)': \(code)") }
        return color
    }
    if let color = parseHex(spec) { return color }
    fail("unknown color '\(spec)' (run 'colormkdir -l' to list colors)")
}

// MARK: - Icon rendering

/// Tints the current system folder icon so it matches the running macOS version.
func coloredFolderIcon(_ color: NSColor) -> NSImage {
    let base = NSWorkspace.shared.icon(for: .folder)
    let result = NSImage(size: NSSize(width: 512, height: 512))
    // (pixel size, point size) pairs of a standard .icns: 1x and 2x for 16...512 pt.
    for (pixels, points) in [(16, 16), (32, 16), (32, 32), (64, 32), (128, 128), (256, 128),
                             (256, 256), (512, 256), (512, 512), (1024, 512)] {
        guard let rep = tint(base, side: pixels, color: color) else { continue }
        rep.size = NSSize(width: points, height: points)
        result.addRepresentation(rep)
    }
    return result
}

func tint(_ image: NSImage, side: Int, color: NSColor) -> NSBitmapImageRep? {
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
                                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
          let nsctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    let ctx = nsctx.cgContext
    let rect = CGRect(x: 0, y: 0, width: side, height: side)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = nsctx
    // Draw the system folder at full resolution for this size.
    image.draw(in: rect, from: .zero, operation: .copy, fraction: 1)
    // Replace hue and saturation with the target color but keep the folder's shading,
    // then deepen it slightly so light colors (e.g. yellow) stay readable.
    ctx.setBlendMode(.color)
    ctx.setFillColor(color.cgColor)
    ctx.fill(rect)
    ctx.setBlendMode(.multiply)
    ctx.setFillColor(color.withAlphaComponent(0.45).cgColor)
    ctx.fill(rect)
    // Restore the original transparency.
    image.draw(in: rect, from: .zero, operation: .destinationIn, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

// MARK: - Actions

func setIcon(_ icon: NSImage?, for path: String) {
    if !NSWorkspace.shared.setIcon(icon, forFile: path, options: []) {
        fail("failed to set icon: \(path)")
    }
}

func isDirectory(_ path: String) -> Bool {
    var isDir: ObjCBool = false
    return FileManager.default.fileExists(atPath: path, isDirectory: &isDir) && isDir.boolValue
}

func listColors() {
    let colors = loadColors()
    let width = colors.keys.map(\.count).max() ?? 0
    for name in colors.keys.sorted() {
        print(name.padding(toLength: width, withPad: " ", startingAt: 0) + "  " + colors[name]!)
    }
    print("\n(color list: \(configURL.path))")
}

// MARK: - Argument parsing

enum Mode { case make, change, reset, list, help, version, update }

var mode: Mode?
var colorSpec: String?
var parents = false
var paths: [String] = []

func setMode(_ m: Mode) {
    if let mode, mode != m { fail("only one of -m, -c, -r, -l, -u may be given\n\n" + usage) }
    mode = m
}

var args = Array(CommandLine.arguments.dropFirst())[...]
while let arg = args.popFirst() {
    switch arg {
    case "-h", "--help": setMode(.help)
    case "--version": setMode(.version)
    case "-l", "--list": setMode(.list)
    case "-u": setMode(.update)
    case "-r", "--reset": setMode(.reset)
    case "-p", "--parents": parents = true
    case "-m", "-c", "--make", "--change":
        setMode(arg == "-m" || arg == "--make" ? .make : .change)
        guard let value = args.popFirst() else { fail("\(arg) requires a color\n\n" + usage) }
        colorSpec = value
    case "--":
        paths.append(contentsOf: args)
        args = []
    default:
        if arg.hasPrefix("-") && arg.count > 1 { fail("unknown option: \(arg)\n\n" + usage) }
        paths.append(arg)
    }
}

switch mode {
case nil, .help?:
    print(usage)
    exit(mode == nil ? 1 : 0)
case .version?:
    print("colormkdir \(version)")
case .list?:
    listColors()
case .update?:
    print("'-u' is no longer needed: icons are generated on the fly. Edit \(configURL.path) to change colors.")
case .reset?:
    if paths.isEmpty { fail("no directory given\n\n" + usage) }
    for path in paths {
        guard isDirectory(path) else { fail("directory does not exist: \(path)") }
        setIcon(nil, for: path)
    }
case .make?, .change?:
    if paths.isEmpty { fail("no directory given\n\n" + usage) }
    let icon = coloredFolderIcon(resolveColor(colorSpec!))
    for path in paths {
        if mode == .make {
            if FileManager.default.fileExists(atPath: path) && !(parents && isDirectory(path)) {
                fail("already exists: \(path)")
            }
            do {
                try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: parents)
            } catch {
                fail("cannot create directory: \(path): \(error.localizedDescription)")
            }
        } else if !isDirectory(path) {
            fail("directory does not exist: \(path)")
        }
        setIcon(icon, for: path)
    }
}
