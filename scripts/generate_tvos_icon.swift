#!/usr/bin/env swift

// Renders the tvOS brand assets (layered app icons and Top Shelf images) into
// kidsfun/Assets.xcassets/Icon.brandassets. Same cartoon faces and gradient as kidsfun/Icon.icon.
// Needs rsvg-convert (brew install librsvg) to rasterise Icon.icon/Assets/Boys.svg.
//
// Usage: swift scripts/generate_tvos_icon.swift   (run from the repository root)

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let outputURL = URL(fileURLWithPath: "kidsfun/Assets.xcassets/Icon.brandassets", isDirectory: true)
let fileManager = FileManager.default

// MARK: Drawing

let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
let gradientTop = CGColor(colorSpace: colorSpace, components: [0.56, 0.84, 1.00, 1])!
let gradientBottom = CGColor(colorSpace: colorSpace, components: [0.25, 0.55, 0.94, 1])!

/// Renders a PNG with a top-left origin, so drawing code can think in screen coordinates.
func renderPNG(width: Int, height: Int, draw: (CGContext, CGSize) -> Void) -> Data {
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.translateBy(x: 0, y: CGFloat(height))
    context.scaleBy(x: 1, y: -1)
    draw(context, CGSize(width: width, height: height))

    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, context.makeImage()!, nil)
    CGImageDestinationFinalize(destination)
    return data as Data
}

func drawGradient(_ context: CGContext, _ size: CGSize) {
    let gradient = CGGradient(colorsSpace: colorSpace, colors: [gradientTop, gradientBottom] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width * 0.35, y: size.height), options: [.drawsAfterEndLocation, .drawsBeforeStartLocation])
}

func drawGlow(_ context: CGContext, _ size: CGSize) {
    let white = CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0.38])!
    let clear = CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0])!
    let gradient = CGGradient(colorsSpace: colorSpace, colors: [white, clear] as CFArray, locations: [0, 1])!
    let center = CGPoint(x: size.width / 2, y: size.height * 0.42)
    context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: size.height * 0.8, options: [])
}

/// The boys from Icon.icon/Assets/Boys.svg, rasterised once at 2048 px.
let boysImage: CGImage = {
    let png = fileManager.temporaryDirectory.appending(path: "kidsfun-boys.png")
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = ["rsvg-convert", "-w", "2048", "kidsfun/Icon.icon/Assets/Boys.svg", "-o", png.path]
    guard (try? process.run()) != nil else { fatalError("rsvg-convert not found (brew install librsvg)") }
    process.waitUntilExit()
    guard let source = CGImageSourceCreateWithURL(png as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        fatalError("Could not rasterise Boys.svg")
    }
    return image
}()

/// Draws the boys with their square 1024 box scaled to `height` and centred on `center`.
func drawBoys(_ context: CGContext, center: CGPoint, height: CGFloat, shadow: Bool = false) {
    context.saveGState()
    if shadow {
        context.setShadow(offset: CGSize(width: 0, height: 14), blur: 30, color: CGColor(colorSpace: colorSpace, components: [0, 0, 0, 0.3])!)
    }
    // CGContext.draw is bottom-up; flip locally so the image stays upright in the top-left-origin context.
    context.translateBy(x: center.x, y: center.y)
    context.scaleBy(x: 1, y: -1)
    context.draw(boysImage, in: CGRect(x: -height / 2, y: -height / 2, width: height, height: height))
    context.restoreGState()
}


// MARK: Asset catalog files

func write(_ data: Data, to url: URL) throws {
    try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: url)
}

func writeJSON(_ object: [String: Any], to url: URL) throws {
    let data = try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
    try write(data, to: url)
}

let info: [String: Any] = ["author": "xcode", "version": 1]

/// One image layer of a parallax icon: `<Layer>.imagestacklayer/Content.imageset`.
func writeLayer(named name: String, in stack: URL, width: Int, height: Int, scales: [Int], draw: (CGContext, CGSize) -> Void) throws {
    let layer = stack.appending(path: "\(name).imagestacklayer")
    let imageset = layer.appending(path: "Content.imageset")
    var images: [[String: Any]] = []
    for scale in scales {
        let file = "\(name.lowercased())@\(scale)x.png"
        let png = renderPNG(width: width * scale, height: height * scale) { context, _ in
            context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
            draw(context, CGSize(width: width, height: height))
        }
        try write(png, to: imageset.appending(path: file))
        images.append(["filename": file, "idiom": "tv", "scale": "\(scale)x"])
    }
    try writeJSON(["images": images, "info": info], to: imageset.appending(path: "Contents.json"))
    try writeJSON(["info": info], to: layer.appending(path: "Contents.json"))
}

/// A three-layer parallax icon (back gradient, glow, front faces).
func writeIconStack(named name: String, width: Int, height: Int, scales: [Int]) throws {
    let stack = outputURL.appending(path: "\(name).imagestack")
    try writeLayer(named: "Back", in: stack, width: width, height: height, scales: scales) { context, size in
        drawGradient(context, size)
    }
    try writeLayer(named: "Middle", in: stack, width: width, height: height, scales: scales) { context, size in
        drawGlow(context, size)
    }
    try writeLayer(named: "Front", in: stack, width: width, height: height, scales: scales) { context, size in
        drawBoys(context, center: CGPoint(x: size.width / 2, y: size.height / 2), height: size.height * 1.05, shadow: true)
    }
    try writeJSON([
        "layers": ["Front", "Middle", "Back"].map { ["filename": "\($0).imagestacklayer"] },
        "info": info,
    ], to: stack.appending(path: "Contents.json"))
}

/// A flattened Top Shelf image: gradient, glow and the boys in the centre.
func writeTopShelf(named name: String, width: Int, height: Int) throws {
    let imageset = outputURL.appending(path: "\(name).imageset")
    var images: [[String: Any]] = []
    for scale in [1, 2] {
        let file = "\(name.replacing(" ", with: "-").lowercased())@\(scale)x.png"
        let png = renderPNG(width: width * scale, height: height * scale) { context, _ in
            context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
            let size = CGSize(width: width, height: height)
            drawGradient(context, size)
            drawGlow(context, size)
            drawBoys(context, center: CGPoint(x: size.width / 2, y: size.height / 2), height: size.height * 0.95, shadow: true)
        }
        try write(png, to: imageset.appending(path: file))
        images.append(["filename": file, "idiom": "tv", "scale": "\(scale)x"])
    }
    try writeJSON(["images": images, "info": info], to: imageset.appending(path: "Contents.json"))
}

// MARK: Main

try? fileManager.removeItem(at: outputURL)
try fileManager.createDirectory(at: outputURL, withIntermediateDirectories: true)

try writeIconStack(named: "App Icon - Large", width: 1280, height: 768, scales: [1])
try writeIconStack(named: "App Icon - Small", width: 400, height: 240, scales: [1, 2])
try writeTopShelf(named: "Top Shelf Image", width: 1920, height: 720)
try writeTopShelf(named: "Top Shelf Image Wide", width: 2320, height: 720)

try writeJSON([
    "assets": [
        ["filename": "App Icon - Large.imagestack", "idiom": "tv", "role": "primary-app-icon", "size": "1280x768"],
        ["filename": "App Icon - Small.imagestack", "idiom": "tv", "role": "primary-app-icon", "size": "400x240"],
        ["filename": "Top Shelf Image Wide.imageset", "idiom": "tv", "role": "top-shelf-image-wide", "size": "2320x720"],
        ["filename": "Top Shelf Image.imageset", "idiom": "tv", "role": "top-shelf-image", "size": "1920x720"],
    ],
    "info": info,
], to: outputURL.appending(path: "Contents.json"))

try writeJSON(["info": info], to: outputURL.deletingLastPathComponent().appending(path: "Contents.json"))
print("Wrote \(outputURL.path)")
