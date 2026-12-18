// Draws TempoRun's app icon: the pink athletics track bending through the bottom-left corner (four
// lanes between five white lines), with build 5's big eighth note centred on top, without its speed lines
// and without any border, 22% larger and leaning 9°.
// Usage: swift tools/make-app-icon.swift <output folder> [note-only]   → AppIcon.png and AppIcon-Dark.png
// Copy both into App/Resources/Assets.xcassets/AppIcon.appiconset. "note-only" draws the note alone,
// to measure it; NOTE_DX, NOTE_DY, NOTE_SCALE and NOTE_LEAN (environment) override the defaults.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024
func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}
func radians(_ degrees: CGFloat) -> CGFloat { degrees * .pi / 180 }
let pink = color(0xFA243C)

// The track: the bend's centre sits on the diagonal, off the bottom-left corner, so it meets the left
// and bottom edges at the same distance from the corner.
let centre = CGPoint(x: -120, y: 1144)
let space: CGFloat = 70
let lanes = (0..<5).map { 700 + CGFloat($0) * space }
let trackInner = lanes[0] - space, trackOuter = lanes[4] + space

// The note, as drawn in build 5 (mockup grid), moved so its bounding box sits in the middle of the icon.
let noteOffset = CGPoint(x: CGFloat(Double(ProcessInfo.processInfo.environment["NOTE_DX"] ?? "-27")!),
                         y: CGFloat(Double(ProcessInfo.processInfo.environment["NOTE_DY"] ?? "0")!))

// The notehead's widest point on the right, from its ellipse (rx 132, ry 96, tilted -22° at 470,700):
// x ≈ 597.6 at y ≈ 677.7. The stem's right edge stops just inside it and the stem runs down to that
// height, so stem and head overlap with no notch. The stem's top starts at the flag's start point, so
// the flag's round cap covers it completely.
let stem = CGRect(x: 545, y: 250, width: 52, height: 678 - 250)
let flagStart = CGPoint(x: 571, y: 250)

let noteLean = CGFloat(Double(ProcessInfo.processInfo.environment["NOTE_LEAN"] ?? "9")!)
let noteScale = CGFloat(Double(ProcessInfo.processInfo.environment["NOTE_SCALE"] ?? "1.22")!)

func drawNote(_ ctx: CGContext, fill: CGColor, border: CGColor) {
    ctx.saveGState()
    ctx.translateBy(x: 512, y: 512)
    ctx.scaleBy(x: noteScale, y: noteScale)
    ctx.translateBy(x: -512, y: -512)
    ctx.translateBy(x: noteOffset.x, y: noteOffset.y)
    ctx.translateBy(x: 512, y: 512)
    ctx.rotate(by: radians(noteLean))
    ctx.translateBy(x: -512, y: -512)

    let flag = CGMutablePath()
    flag.move(to: flagStart)
    flag.addCurve(to: CGPoint(x: 713, y: 520), control1: CGPoint(x: 687, y: 290), control2: CGPoint(x: 767, y: 380))

    for (paint, grow) in [(fill, CGFloat(0))] {
        ctx.setFillColor(paint)
        ctx.setStrokeColor(paint)
        // Notehead.
        ctx.saveGState()
        ctx.translateBy(x: 470, y: 700)
        ctx.rotate(by: radians(-22))
        ctx.fillEllipse(in: CGRect(x: -132 - grow, y: -96 - grow, width: 264 + grow * 2, height: 192 + grow * 2))
        ctx.restoreGState()
        // Stem.
        if grow > 0 {
            ctx.addPath(CGPath(roundedRect: stem.insetBy(dx: -grow, dy: -grow), cornerWidth: grow, cornerHeight: grow, transform: nil))
            ctx.fillPath()
        } else {
            ctx.fill(stem)
        }
        // Flag.
        ctx.addPath(flag)
        ctx.setLineWidth(52 + grow * 2)
        ctx.setLineCap(.round)
        ctx.strokePath()
    }
    ctx.restoreGState()
}

func draw(background: CGColor, note: CGColor, noteOnly: Bool, to url: URL) {
    // No alpha channel: the App Store refuses icons with transparency.
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.translateBy(x: 0, y: CGFloat(size))   // work top-down
    ctx.scaleBy(x: 1, y: -1)
    ctx.setFillColor(background)
    ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))

    if !noteOnly {
        let ring = CGMutablePath()
        for r in [trackOuter, trackInner] {
            ring.addEllipse(in: CGRect(x: centre.x - r, y: centre.y - r, width: r * 2, height: r * 2))
        }
        ctx.addPath(ring)
        ctx.setFillColor(pink)
        ctx.fillPath(using: .evenOdd)
        ctx.setStrokeColor(background)
        ctx.setLineWidth(12)
        for r in lanes {
            ctx.strokeEllipse(in: CGRect(x: centre.x - r, y: centre.y - r, width: r * 2, height: r * 2))
        }
    }
    drawNote(ctx, fill: note, border: background)

    let image = ctx.makeImage()!
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let noteOnly = CommandLine.arguments.count > 2
draw(background: color(0xF5F4F1), note: color(0x131316), noteOnly: noteOnly, to: folder.appending(path: "AppIcon.png"))
draw(background: color(0x111113), note: color(0xF5F4F1), noteOnly: noteOnly, to: folder.appending(path: "AppIcon-Dark.png"))
