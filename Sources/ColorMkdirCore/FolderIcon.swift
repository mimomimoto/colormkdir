import AppKit

/// Renders folder icons by tinting the running macOS version's own folder icon,
/// so colored folders always match the system design.
@MainActor
public enum FolderIcon {
    /// (pixels, points) for every representation of a standard `.icns`: 1x and 2x of 16–512 pt.
    static let sizes = [(16, 16), (32, 16), (32, 32), (64, 32), (128, 128), (256, 128),
                        (256, 256), (512, 256), (512, 512), (1024, 512)]

    public static func make(color: RGBColor) -> NSImage {
        let base = NSWorkspace.shared.icon(for: .folder)
        let icon = NSImage(size: NSSize(width: 512, height: 512))
        for (pixels, points) in sizes {
            guard let rep = tint(base, pixels: pixels, color: color) else { continue }
            rep.size = NSSize(width: points, height: points)
            icon.addRepresentation(rep)
        }
        return icon
    }

    static func tint(_ image: NSImage, pixels: Int, color: RGBColor) -> NSBitmapImageRep? {
        guard let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        let cg = context.cgContext
        let rect = CGRect(x: 0, y: 0, width: pixels, height: pixels)
        let fill = CGColor(srgbRed: color.red, green: color.green, blue: color.blue, alpha: 1)

        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        // Draw the system folder at full resolution for this size.
        image.draw(in: rect, from: .zero, operation: .copy, fraction: 1)
        // Take hue and saturation from the target color but keep the folder's shading,
        // then deepen slightly so light colors (e.g. yellow) stay readable.
        cg.setBlendMode(.color)
        cg.setFillColor(fill)
        cg.fill(rect)
        cg.setBlendMode(.multiply)
        cg.setFillColor(fill.copy(alpha: 0.45)!)
        cg.fill(rect)
        // Restore the original transparency.
        image.draw(in: rect, from: .zero, operation: .destinationIn, fraction: 1)
        return rep
    }
}
