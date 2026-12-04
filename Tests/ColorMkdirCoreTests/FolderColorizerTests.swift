import AppKit
import Testing
@testable import ColorMkdirCore

/// Finder stores a folder's custom icon in an invisible `Icon\r` file inside it.
private func hasCustomIcon(_ url: URL) -> Bool {
    FileManager.default.fileExists(atPath: url.appendingPathComponent("Icon\r").path)
}

@MainActor
@Suite(.serialized) struct FolderColorizerTests {
    let root: URL
    let red = RGBColor(hex: "#ff3b30")!

    init() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("colormkdir-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    func path(_ name: String) -> String { root.appendingPathComponent(name).path }

    @Test func iconHasEveryIcnsSize() {
        let icon = FolderIcon.make(color: red)
        #expect(icon.representations.count == FolderIcon.sizes.count)
        #expect(icon.representations.map(\.pixelsWide).max() == 1024)
    }

    @Test func tintKeepsTransparencyAndAppliesColor() throws {
        let rep = try #require(FolderIcon.tint(NSWorkspace.shared.icon(for: .folder), pixels: 64, color: red))
        #expect(rep.colorAt(x: 0, y: 0)?.alphaComponent == 0)
        let center = try #require(rep.colorAt(x: 32, y: 40)?.usingColorSpace(.sRGB))
        #expect(center.redComponent > center.blueComponent)
    }

    @Test func makeCreatesColoredDirectories() throws {
        try FolderColorizer.make([path("a"), path("b")], color: red)
        #expect(hasCustomIcon(root.appendingPathComponent("a")))
        #expect(hasCustomIcon(root.appendingPathComponent("b")))
    }

    @Test func makeFailsWhenDirectoryExists() throws {
        try FolderColorizer.make([path("a")], color: red)
        #expect(throws: ColorMkdirError("already exists: \(path("a"))")) {
            try FolderColorizer.make([path("a")], color: red)
        }
    }

    @Test func makeWithParentsCreatesIntermediatesAndAcceptsExisting() throws {
        try FolderColorizer.make([path("x/y/z")], color: red, parents: true)
        try FolderColorizer.make([path("x/y/z")], color: red, parents: true)
        #expect(hasCustomIcon(root.appendingPathComponent("x/y/z")))
    }

    @Test func makeWithParentsStillRejectsFiles() throws {
        FileManager.default.createFile(atPath: path("file"), contents: nil)
        #expect(throws: ColorMkdirError.self) { try FolderColorizer.make([path("file")], color: red, parents: true) }
    }

    @Test func changeAndResetExistingDirectory() throws {
        try FileManager.default.createDirectory(atPath: path("d"), withIntermediateDirectories: false)
        try FolderColorizer.change([path("d")], color: red)
        #expect(hasCustomIcon(root.appendingPathComponent("d")))
        try FolderColorizer.reset([path("d")])
        #expect(!hasCustomIcon(root.appendingPathComponent("d")))
    }

    @Test func changeAndResetRequireExistingDirectories() {
        #expect(throws: ColorMkdirError("directory does not exist: \(path("missing"))")) {
            try FolderColorizer.change([path("missing")], color: red)
        }
        #expect(throws: ColorMkdirError.self) { try FolderColorizer.reset([path("missing")]) }
    }
}
