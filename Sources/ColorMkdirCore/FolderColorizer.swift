import AppKit

/// Creates, recolors and resets folders.
@MainActor
public enum FolderColorizer {
    /// Creates each directory and gives it a colored icon.
    /// - Parameter parents: like `mkdir -p`: create intermediate directories and accept existing ones.
    public static func make(_ paths: [String], color: RGBColor, parents: Bool = false) throws {
        let icon = FolderIcon.make(color: color)
        for path in paths {
            if FileManager.default.fileExists(atPath: path), !(parents && isDirectory(path)) {
                throw ColorMkdirError("already exists: \(path)")
            }
            do {
                try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: parents)
            } catch {
                throw ColorMkdirError("cannot create directory: \(path): \(error.localizedDescription)")
            }
            try setIcon(icon, for: path)
        }
    }

    /// Recolors existing directories.
    public static func change(_ paths: [String], color: RGBColor) throws {
        try requireDirectories(paths)
        let icon = FolderIcon.make(color: color)
        for path in paths { try setIcon(icon, for: path) }
    }

    /// Restores the default folder icon.
    public static func reset(_ paths: [String]) throws {
        try requireDirectories(paths)
        for path in paths { try setIcon(nil, for: path) }
    }

    static func requireDirectories(_ paths: [String]) throws {
        if let missing = paths.first(where: { !isDirectory($0) }) {
            throw ColorMkdirError("directory does not exist: \(missing)")
        }
    }

    static func setIcon(_ icon: NSImage?, for path: String) throws {
        guard NSWorkspace.shared.setIcon(icon, forFile: path, options: []) else {
            throw ColorMkdirError("failed to set icon: \(path)")
        }
    }

    static func isDirectory(_ path: String) -> Bool {
        var isDir: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDir) && isDir.boolValue
    }
}
