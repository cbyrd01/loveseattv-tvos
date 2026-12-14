// Renders the app icon layers and the static Top Shelf image from the SVGs in design/ into the
// app's asset catalog. Sizes: the Home Screen icon at 800 x 480 px (the HIG's tvOS size) and
// half that at 1x; the Top Shelf image at 2320 x 720 pt, 1x and 2x (the HIG); the App Store
// stack at 1280 x 768 px, the size of Xcode's App Store slot. Run from the repository root:
//
//     swift design/render-assets.swift
//
// It uses only AppKit, which reads SVG. Rerun it after changing any SVG in design/app-icon or
// design/top-shelf, and commit the PNGs it writes.
import AppKit

struct Output {
    let svg: String
    let png: String
    let width: Int
    let height: Int
    /// The back layer and the Top Shelf image must have no alpha channel.
    let opaque: Bool
}

let catalog = "LoveseatTV/Assets.xcassets/App Icon & Top Shelf Image.brandassets"

func layers() -> [Output] {
    var outputs: [Output] = []
    for layer in ["Front", "Middle", "Back"] {
        let svg = "design/app-icon/\(layer.lowercased()).svg"
        let opaque = layer == "Back"
        let home = "\(catalog)/App Icon.imagestack/\(layer).imagestacklayer/Content.imageset"
        let store = "\(catalog)/App Icon - App Store.imagestack/\(layer).imagestacklayer/Content.imageset"
        let sizes = [
            ("\(home)/\(layer).png", 400, 240), ("\(home)/\(layer)@2x.png", 800, 480),
            ("\(store)/\(layer).png", 1280, 768),
        ]
        for (png, width, height) in sizes {
            outputs.append(Output(svg: svg, png: png, width: width, height: height, opaque: opaque))
        }
    }
    return outputs
}

func topShelf() -> [Output] {
    let folder = "\(catalog)/Top Shelf Image Wide.imageset"
    let svg = "design/top-shelf/static.svg"
    return [
        Output(svg: svg, png: "\(folder)/TopShelfWide.png", width: 2320, height: 720, opaque: true),
        Output(svg: svg, png: "\(folder)/TopShelfWide@2x.png", width: 4640, height: 1440, opaque: true),
    ]
}

enum RenderError: Error {
    case unreadable(String)
    case drawing(String)
}

func render(_ output: Output) throws {
    guard let image = NSImage(contentsOf: URL(fileURLWithPath: output.svg)) else {
        throw RenderError.unreadable(output.svg)
    }
    let alpha: CGImageAlphaInfo = output.opaque ? .noneSkipLast : .premultipliedLast
    guard
        let space = CGColorSpace(name: CGColorSpace.sRGB),
        let context = CGContext(
            data: nil, width: output.width, height: output.height, bitsPerComponent: 8,
            bytesPerRow: 0, space: space, bitmapInfo: alpha.rawValue)
    else { throw RenderError.drawing(output.png) }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    image.draw(in: NSRect(x: 0, y: 0, width: output.width, height: output.height))
    NSGraphicsContext.restoreGraphicsState()
    guard let cgImage = context.makeImage(),
        let data = NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
    else { throw RenderError.drawing(output.png) }
    try data.write(to: URL(fileURLWithPath: output.png))
}

do {
    for output in layers() + topShelf() {
        try render(output)
        FileHandle.standardOutput.write(Data("\(output.width) x \(output.height)  \(output.png)\n".utf8))
    }
} catch {
    FileHandle.standardError.write(Data("render-assets: \(error)\n".utf8))
    exit(1)
}
