import AppKit

private func require(_ condition: Bool, _ message: String) {
    if !condition {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(EXIT_FAILURE)
    }
}

private struct Samples {
    let bitmap: NSBitmapImageRep

    func rgb(x: Double, y: Double) -> [CGFloat] {
        guard let raw = bitmap.colorAt(x: Int(x * Double(bitmap.pixelsWide)),
                                       y: Int(y * Double(bitmap.pixelsHigh))) else {
            fatalError("Cannot sample artwork")
        }
        // colorAt reports the stored channels using a calibrated color object. The
        // PNG's embedded profile defines what those channels actually represent.
        let components = [raw.redComponent, raw.greenComponent, raw.blueComponent, raw.alphaComponent]
        guard let color = NSColor(colorSpace: bitmap.colorSpace, components: components, count: 4)
            .usingColorSpace(.sRGB) else { fatalError("Cannot convert artwork to sRGB") }
        require(color.alphaComponent > 0.95, "Expected an opaque foreground pixel")
        return [color.redComponent, color.greenComponent, color.blueComponent]
    }
}

private func luminance(_ channels: [CGFloat]) -> CGFloat {
    let linear = channels.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
    return linear[0] * 0.2126 + linear[1] * 0.7152 + linear[2] * 0.0722
}

private func check(_ url: URL, dark: Bool) throws {
    guard let image = NSBitmapImageRep(data: try Data(contentsOf: url)) else { fatalError("Invalid image: \(url.path)") }
    let samples = Samples(bitmap: image)
    let dry = samples.rgb(x: 0.5, y: 0.24)
    let expected: [CGFloat] = (dark ? [94, 182, 201] : [42, 123, 155]).map { CGFloat($0) / 255 }
    require(zip(dry, expected).allSatisfy { abs($0 - $1) < 0.035 },
            "Dry arrow does not match the app accent in \(url.lastPathComponent): \(dry)")
    let submerged = samples.rgb(x: 0.52, y: 0.47)
    let water = samples.rgb(x: 0.31, y: 0.47)
    let contrast = (luminance(water) + 0.05) / (luminance(submerged) + 0.05)
    require(contrast > 2.7, "Water and submerged arrow merge in \(url.lastPathComponent): \(contrast)")
}

let assets = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .appendingPathComponent("../../App/Resources/Assets.xcassets").standardizedFileURL
for name in ["SidebarAppIcon", "AboutAppIcon"] {
    let folder = assets.appendingPathComponent("\(name).imageset")
    struct Catalog: Decodable {
        struct Entry: Decodable {
            struct Appearance: Decodable { let value: String }
            let filename: String
            let appearances: [Appearance]?
        }
        let images: [Entry]
    }
    let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: folder.appendingPathComponent("Contents.json")))
    for entry in catalog.images {
        try check(folder.appendingPathComponent(entry.filename), dark: entry.appearances?.contains { $0.value == "dark" } ?? false)
    }
}
for path in CommandLine.arguments.dropFirst() {
    let file = URL(fileURLWithPath: path)
    try check(file, dark: file.lastPathComponent.lowercased().contains("dark"))
}
print("Verified the native accent and submerged arrow contrast in every Sidebar and About rendition.")
