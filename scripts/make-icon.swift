// Draws Kakel's app icon: a blue rounded square with four white tiles ("kakel" is
// Swedish for tile). Writes a 1024×1024 PNG. `make icon` turns it into
// Resources/AppIcon.icns.
//
// Usage: swift scripts/make-icon.swift <output.png>
//
// The shape follows Apple's macOS icon template: an 824×824 rounded square,
// centered on a 1024×1024 canvas, with a soft shadow. macOS 26 then shows it as is,
// instead of putting it on a gray background.
//
// Drawn with plain shapes, not SF Symbols: Apple's license does not allow SF Symbols
// in app icons.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let canvas: CGFloat = 1024
let bodySize: CGFloat = 824
let bodyOrigin = (canvas - bodySize) / 2
let bodyRadius: CGFloat = 185

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

guard let context = CGContext(data: nil, width: Int(canvas), height: Int(canvas), bitsPerComponent: 8,
                              bytesPerRow: 0, space: colorSpace,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
    fatalError("cannot create the drawing context")
}

func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: colorSpace, components: [red, green, blue, alpha])!
}

let body = CGRect(x: bodyOrigin, y: bodyOrigin, width: bodySize, height: bodySize)
let bodyPath = CGPath(roundedRect: body, cornerWidth: bodyRadius, cornerHeight: bodyRadius, transform: nil)

// Soft shadow under the body, as in Apple's template.
context.saveGState()
context.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: color(0, 0, 0, 0.30))
context.addPath(bodyPath)
context.setFillColor(color(0.10, 0.45, 0.95))
context.fillPath()
context.restoreGState()

// Blue gradient, lighter at the top.
context.saveGState()
context.addPath(bodyPath)
context.clip()
let gradient = CGGradient(colorsSpace: colorSpace,
                          colors: [color(0.33, 0.68, 1.00), color(0.04, 0.38, 0.90)] as CFArray,
                          locations: [0, 1])!
context.drawLinearGradient(gradient, start: CGPoint(x: canvas / 2, y: body.maxY),
                           end: CGPoint(x: canvas / 2, y: body.minY), options: [])
context.restoreGState()

// Four white tiles in a 2×2 grid.
let gridSize: CGFloat = 440
let gap: CGFloat = 44
let tile = (gridSize - gap) / 2
let tileRadius: CGFloat = 46
let gridOrigin = (canvas - gridSize) / 2
context.saveGState()
context.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: color(0, 0.12, 0.35, 0.35))
context.setFillColor(color(1, 1, 1))
for row in 0..<2 {
    for column in 0..<2 {
        let rect = CGRect(x: gridOrigin + CGFloat(column) * (tile + gap),
                          y: gridOrigin + CGFloat(row) * (tile + gap),
                          width: tile, height: tile)
        context.addPath(CGPath(roundedRect: rect, cornerWidth: tileRadius, cornerHeight: tileRadius, transform: nil))
    }
}
context.fillPath()
context.restoreGState()

guard let image = context.makeImage(),
      let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outputPath) as CFURL,
                                                        UTType.png.identifier as CFString, 1, nil) else {
    fatalError("cannot write \(outputPath)")
}
CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else {
    fatalError("cannot write \(outputPath)")
}
