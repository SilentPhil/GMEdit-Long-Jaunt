// Run from the repository root with `swift scripts/build-mac-icon.swift`.
import AppKit
import SwiftUI

// Use the original vector mark with the warm bevel from the shipped PNG.
let svg = try String(contentsOfFile: "art/icon/icon.svg", encoding: .utf8)
    .replacingOccurrences(of: "#5b647d", with: "#704e49")
// AppKit also renders Inkscape's hidden draft layers unless we omit them.
let document = try XMLDocument(xmlString: svg)
for layer in try document.nodes(forXPath: "//*[contains(@style, 'display:none')]") {
    layer.detach()
}
// Draw the vector representation directly, even below its 200 px intrinsic size.
guard let mark = NSImage(data: document.xmlData)?.representations.first else {
    fatalError("Invalid icon.svg")
}

// The macOS ICNS grid is a centered 824 px tile on a 1024 px canvas.
// A different outline can cause the system to put the icon inside a second tile.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let outline = RoundedRectangle(cornerRadius: 185.4, style: .continuous).path(in: tile)
let background = NSGradient(
    starting: NSColor(srgbRed: 0.77, green: 0.50, blue: 0.46, alpha: 1),
    ending: NSColor(srgbRed: 0.73, green: 0.60, blue: 0.63, alpha: 1)
)!

func render(pixels: Int) -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = context
    let scale = CGFloat(pixels) / 1024
    context.cgContext.scaleBy(x: scale, y: scale)
    context.cgContext.addPath(outline.cgPath)
    context.cgContext.clip()
    background.draw(in: tile, angle: 45)
    mark.draw(in: tile.offsetBy(dx: 0, dy: 12))
    return bitmap.representation(using: .png, properties: [:])!
}

let files = FileManager.default
let iconset = files.temporaryDirectory.appendingPathComponent("\(UUID()).iconset")
try files.createDirectory(at: iconset, withIntermediateDirectories: false)
defer { try? files.removeItem(at: iconset) }
// AppKit on macOS 27 puts a gray backing behind standalone 16 px and 32 px
// representations. Let it downsample the 64 px representation for list views.
for size in [32, 128, 256, 512] {
    for scale in [1, 2] where size * scale >= 64 {
        let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try render(pixels: size * scale).write(to: iconset.appendingPathComponent(name))
    }
}

let output = iconset.deletingPathExtension().appendingPathExtension("icns")
defer { try? files.removeItem(at: output) }
let compiler = Process()
compiler.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
compiler.arguments = ["-c", "icns", iconset.path, "-o", output.path]
try compiler.run()
compiler.waitUntilExit()
guard compiler.terminationStatus == 0 else { exit(compiler.terminationStatus) }
let icon = try Data(contentsOf: output)
for path in ["art/icon/electron.icns", "bin/resources/app/icons/icon.icns"] {
    try icon.write(to: URL(fileURLWithPath: path), options: .atomic)
}
