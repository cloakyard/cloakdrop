// Apply the editable Air document icon to the staged text file.
import AppKit

guard CommandLine.arguments.count == 2 else {
    fatalError("usage: swift guide-icon.swift <guide-file>")
}

let artwork = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .appendingPathComponent("install-guide.svg")
guard let source = NSImage(contentsOf: artwork) else {
    fatalError("Could not load \(artwork.path)")
}

// Explicit bitmap representations give Finder its native-size and Retina variants.
let icon = NSImage(size: NSSize(width: 512, height: 512))
for pixels in [16, 32, 64, 128, 256, 512, 1024] {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
        fatalError("Could not create the \(pixels) px guide icon.")
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    source.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels),
                from: .zero, operation: .copy, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()
    bitmap.size = icon.size
    icon.addRepresentation(bitmap)
}

let target = CommandLine.arguments[1]
guard NSWorkspace.shared.setIcon(icon, forFile: target, options: []) else {
    fatalError("Could not attach the guide icon to \(target)")
}
