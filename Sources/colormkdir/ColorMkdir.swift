import ArgumentParser
import ColorMkdirCore
import Foundation

@main
struct ColorMkdir: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "colormkdir",
        abstract: "Make macOS folders with a colored Finder icon.",
        usage: """
            colormkdir [-p] -m <color> <directory>...
            colormkdir -c <color> <directory>...
            colormkdir -r <directory>...
            colormkdir -l
            """,
        discussion: """
            <color> is a name from the color list (see -l) or a hex code such as "#ff8800".
            Add or override names in $XDG_CONFIG_HOME/colormkdir/colors.json
            (default: ~/.config/colormkdir/colors.json), e.g. {"work": "#5856d6"}.
            """,
        version: colormkdirVersion)

    @Option(name: [.customShort("m"), .customLong("make")], help: ArgumentHelp(
        "Make directories with this color.", valueName: "color"))
    var make: String?

    @Option(name: [.customShort("c"), .customLong("change")], help: ArgumentHelp(
        "Change existing directories to this color.", valueName: "color"))
    var change: String?

    @Flag(name: [.customShort("r"), .customLong("reset")], help: "Reset directories to the default icon.")
    var reset = false

    @Flag(name: [.customShort("l"), .customLong("list")], help: "List available colors.")
    var list = false

    @Flag(name: [.customShort("p"), .customLong("parents")],
          help: "With -m, create intermediate directories and accept existing ones.")
    var parents = false

    /// Regenerated pre-rendered icons in 0.0.1; kept so old scripts do not break.
    @Flag(name: .customShort("u"), help: .hidden)
    var update = false

    @Argument(help: ArgumentHelp("Directories to make, change or reset.", valueName: "directory"))
    var directories: [String] = []

    func validate() throws {
        let modes = [make != nil, change != nil, reset, list, update].filter { $0 }.count
        guard modes == 1 else {
            throw ValidationError(modes == 0
                ? "Specify one of -m, -c, -r or -l."
                : "Only one of -m, -c, -r or -l can be used at a time.")
        }
        if parents && make == nil {
            throw ValidationError("-p can only be used with -m.")
        }
        if (list || update) && !directories.isEmpty {
            throw ValidationError("-l takes no directories.")
        }
        if (make != nil || change != nil || reset) && directories.isEmpty {
            throw ValidationError("Specify at least one directory.")
        }
    }

    func run() throws {
        // A command-line tool runs on the main thread, which AppKit requires.
        try MainActor.assumeIsolated { try perform() }
    }

    @MainActor
    private func perform() throws {
        if update {
            print("'-u' is no longer needed: icons are generated on demand. "
                + "Edit \(ColorPalette.configURL().path) to change colors.")
            return
        }
        let palette = try ColorPalette.load()
        if list {
            let width = palette.colors.keys.map(\.count).max() ?? 0
            for name in palette.colors.keys.sorted() {
                print(name.padding(toLength: width, withPad: " ", startingAt: 0) + "  " + palette.colors[name]!)
            }
            print("\nColor list: \(ColorPalette.configURL().path)")
        } else if let make {
            try FolderColorizer.make(directories, color: palette.resolve(make), parents: parents)
        } else if let change {
            try FolderColorizer.change(directories, color: palette.resolve(change))
        } else if reset {
            try FolderColorizer.reset(directories)
        }
    }
}
