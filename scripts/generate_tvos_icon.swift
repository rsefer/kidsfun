#!/usr/bin/env swift

// Renders the tvOS brand assets (layered app icons and Top Shelf images) into
// kidsfun/Assets.xcassets/Icon.brandassets. Same paw glyph and gradient as kidsfun/Icon.icon.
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
let gradientTop = CGColor(colorSpace: colorSpace, components: [1.00, 0.74, 0.20, 1])!
let gradientBottom = CGColor(colorSpace: colorSpace, components: [0.96, 0.42, 0.16, 1])!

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

/// The paw from Icon.icon/Assets/Glyph.svg (1024 box, y down). Its content spans about x 224–800, y 228–820.
func drawPaw(_ context: CGContext, center: CGPoint, height: CGFloat, rotation: CGFloat = 0, color: CGColor, shadow: Bool = false) {
    let scale = height / 592
    context.saveGState()
    context.translateBy(x: center.x, y: center.y)
    context.rotate(by: rotation)
    context.scaleBy(x: scale, y: scale)
    context.translateBy(x: -512, y: -524)
    if shadow {
        context.setShadow(offset: CGSize(width: 0, height: 14), blur: 30, color: CGColor(colorSpace: colorSpace, components: [0, 0, 0, 0.3])!)
    }
    context.setFillColor(color)
    context.beginTransparencyLayer(auxiliaryInfo: nil) // one shadow for the whole paw
    for (cx, cy, rx, ry, degrees) in [
        (512.0, 652.0, 210.0, 168.0, 0.0),
        (300.0, 448.0, 76.0, 104.0, -22.0),
        (428.0, 340.0, 80.0, 112.0, -8.0),
        (596.0, 340.0, 80.0, 112.0, 8.0),
        (724.0, 448.0, 76.0, 104.0, 22.0),
    ] {
        context.saveGState()
        context.translateBy(x: cx, y: cy)
        context.rotate(by: degrees * .pi / 180)
        context.fillEllipse(in: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2))
        context.restoreGState()
    }
    context.endTransparencyLayer()
    context.restoreGState()
}

let white = CGColor(colorSpace: colorSpace, components: [1, 1, 1, 1])!
let faintWhite = CGColor(colorSpace: colorSpace, components: [1, 1, 1, 0.22])!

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

/// A three-layer parallax icon (back gradient, glow, front paw).
func writeIconStack(named name: String, width: Int, height: Int, scales: [Int]) throws {
    let stack = outputURL.appending(path: "\(name).imagestack")
    try writeLayer(named: "Back", in: stack, width: width, height: height, scales: scales) { context, size in
        drawGradient(context, size)
    }
    try writeLayer(named: "Middle", in: stack, width: width, height: height, scales: scales) { context, size in
        drawGlow(context, size)
    }
    try writeLayer(named: "Front", in: stack, width: width, height: height, scales: scales) { context, size in
        drawPaw(context, center: CGPoint(x: size.width / 2, y: size.height / 2), height: size.height * 0.64, color: white, shadow: true)
    }
    try writeJSON([
        "layers": ["Front", "Middle", "Back"].map { ["filename": "\($0).imagestacklayer"] },
        "info": info,
    ], to: stack.appending(path: "Contents.json"))
}

/// A flattened Top Shelf image: gradient, faint paw trail, and a large paw in the centre.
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
            // Faint trail to either side, kept clear of the centre where the Top Shelf content sits.
            for (offset, lift, turn) in [(-0.34, 0.18, -0.35), (-0.22, -0.2, 0.3), (0.22, 0.2, -0.3), (0.34, -0.18, 0.35)] {
                drawPaw(context, center: CGPoint(x: size.width * (0.5 + offset), y: size.height * (0.5 + lift)), height: size.height * 0.26, rotation: turn, color: faintWhite)
            }
            drawPaw(context, center: CGPoint(x: size.width / 2, y: size.height / 2), height: size.height * 0.56, color: white, shadow: true)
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
