import Foundation
import Testing
@testable import ColorMkdirCore

@Suite struct RGBColorTests {
    @Test(arguments: ["#ff8800", "ff8800", "#f80", " #FF8800 "])
    func parsesHex(_ hex: String) throws {
        let color = try #require(RGBColor(hex: hex))
        #expect(color == RGBColor(red: 1, green: 0x88 / 255, blue: 0))
    }

    @Test(arguments: ["", "#", "#ff88", "#ff88001", "#gg0000", "red", "+12345"])
    func rejectsInvalidHex(_ hex: String) {
        #expect(RGBColor(hex: hex) == nil)
    }
}

@Suite struct ColorPaletteTests {
    @Test func builtinColorsAreValidAndHaveLongNames() {
        for (name, code) in ColorPalette.builtin {
            #expect(RGBColor(hex: code) != nil, "\(name): \(code)")
        }
        for (short, long) in [("r", "red"), ("o", "orange"), ("y", "yellow"),
                              ("g", "green"), ("b", "blue"), ("p", "purple")] {
            #expect(ColorPalette.builtin[short] == ColorPalette.builtin[long])
        }
    }

    @Test func resolvesNamesAndHexCodes() throws {
        let palette = ColorPalette()
        #expect(try palette.resolve("red") == RGBColor(hex: "#ff3b30"))
        #expect(try palette.resolve("#00c7be") == RGBColor(hex: "#00c7be"))
        #expect(throws: ColorMkdirError.self) { try palette.resolve("nope") }
    }

    @Test func configURLHonorsXDG() {
        let home = URL(fileURLWithPath: "/Users/me")
        #expect(ColorPalette.configURL(environment: [:], home: home).path
            == "/Users/me/.config/colormkdir/colors.json")
        #expect(ColorPalette.configURL(environment: ["XDG_CONFIG_HOME": "/xdg"], home: home).path
            == "/xdg/colormkdir/colors.json")
        #expect(ColorPalette.configURL(environment: ["XDG_CONFIG_HOME": ""], home: home).path
            == "/Users/me/.config/colormkdir/colors.json")
    }

    @Test func userColorsOverrideAndExtendBuiltins() throws {
        let url = try temporaryFile(##"{"r": "#e53935", "work": "#5856d6"}"##)
        let palette = try ColorPalette.load(from: url)
        #expect(palette.colors["r"] == "#e53935")
        #expect(palette.colors["work"] == "#5856d6")
        #expect(palette.colors["blue"] == ColorPalette.builtin["blue"])
    }

    @Test func missingConfigFallsBackToBuiltins() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        #expect(try ColorPalette.load(from: url).colors == ColorPalette.builtin)
    }

    @Test(arguments: [#"not json"#, ##"["#ff0000"]"##, #"{"r": 1}"#])
    func invalidConfigThrows(_ contents: String) throws {
        let url = try temporaryFile(contents)
        #expect(throws: ColorMkdirError.self) { try ColorPalette.load(from: url) }
    }

    @Test func invalidUserCodeFailsOnUse() throws {
        let palette = try ColorPalette.load(from: temporaryFile(##"{"bad": "#zzz"}"##))
        #expect(throws: ColorMkdirError("invalid color code for 'bad': #zzz")) { try palette.resolve("bad") }
    }
}

func temporaryFile(_ contents: String) throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
    try contents.write(to: url, atomically: true, encoding: .utf8)
    return url
}
