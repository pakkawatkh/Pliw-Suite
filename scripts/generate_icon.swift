#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// Generates an Apple-grade frosted-glass AppIcon.icns for Pliw Suite
// following the Pliw App unified icon standard (84% squircle + "P." bottom-right badge).
let args = CommandLine.arguments
let outPath = args.count > 1 ? args[1] : "Resources/AppIcon.icns"
let previewPngPath = args.count > 2 ? args[2] : nil

func renderIcon(size: Int) -> Data? {
    let s = CGFloat(size)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    ctx.interpolationQuality = .high
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    // 1. Standard macOS squircle (84% of canvas, centered) with soft outer drop shadow
    let innerSize = s * 0.84
    let inset = (s - innerSize) * 0.5
    let cardRect = CGRect(x: inset, y: inset, width: innerSize, height: innerSize)
    let cardRadius = innerSize * 0.225
    let cardPath = CGPath(roundedRect: cardRect, cornerWidth: cardRadius, cornerHeight: cardRadius, transform: nil)

    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.014),
        blur: s * 0.028,
        color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.24)
    )
    ctx.addPath(cardPath)
    ctx.setFillColor(CGColor(red: 0.08, green: 0.14, blue: 0.32, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // 2. Signature Pliw Suite Gradient: Luminous Sky Sapphire -> Electric Royal Blue -> Deep Midnight Navy
    ctx.saveGState()
    ctx.addPath(cardPath)
    ctx.clip()

    let bgColors = [
        CGColor(red: 0.24, green: 0.56, blue: 0.98, alpha: 1.0), // #3D8FFA luminous sky sapphire
        CGColor(red: 0.15, green: 0.30, blue: 0.78, alpha: 1.0), // #264DC7 electric royal blue
        CGColor(red: 0.07, green: 0.11, blue: 0.24, alpha: 1.0)  // #121C3D deep midnight navy
    ] as CFArray
    if let bgGrad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.52, 1.0]) {
        ctx.drawLinearGradient(
            bgGrad,
            start: CGPoint(x: cardRect.minX, y: cardRect.maxY),
            end: CGPoint(x: cardRect.maxX, y: cardRect.minY),
            options: []
        )
    }

    // Soft top-left specular radial glow
    let glowColors = [
        CGColor(red: 0.76, green: 0.91, blue: 1.0, alpha: 0.36),
        CGColor(red: 0.76, green: 0.91, blue: 1.0, alpha: 0.0)
    ] as CFArray
    if let glow = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
        ctx.drawRadialGradient(
            glow,
            startCenter: CGPoint(x: cardRect.minX + innerSize * 0.24, y: cardRect.maxY - innerSize * 0.18),
            startRadius: 0,
            endCenter: CGPoint(x: cardRect.minX + innerSize * 0.24, y: cardRect.maxY - innerSize * 0.18),
            endRadius: innerSize * 0.70,
            options: []
        )
    }
    ctx.restoreGState()

    // Subtle white inner rim highlight on squircle
    ctx.saveGState()
    let rimPath = CGPath(
        roundedRect: cardRect.insetBy(dx: s * 0.005, dy: s * 0.005),
        cornerWidth: cardRadius * 0.98,
        cornerHeight: cardRadius * 0.98,
        transform: nil
    )
    ctx.addPath(rimPath)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.24))
    ctx.setLineWidth(max(1.0, s * 0.008))
    ctx.strokePath()
    ctx.restoreGState()

    // 3. Centerpiece: Frosted-Glass 2x2 Modular Suite Grid (centered slightly upper-left to balance "P." badge)
    let gridSize = innerSize * 0.54
    let gap = gridSize * 0.12
    let tileSize = (gridSize - gap) * 0.5
    let tileRadius = tileSize * 0.28
    let gx = cardRect.midX - gridSize * 0.53
    let gy = cardRect.midY - gridSize * 0.47

    struct TileSpec {
        let col: Int
        let row: Int // 0 = bottom, 1 = top (CoreGraphics Y-up)
        let topAlpha: CGFloat
        let bottomAlpha: CGFloat
        let rimAlpha: CGFloat
        let isActivePill: Bool
    }

    let tiles: [TileSpec] = [
        TileSpec(col: 0, row: 1, topAlpha: 0.98, bottomAlpha: 0.88, rimAlpha: 0.45, isActivePill: false), // Top-left: primary bright
        TileSpec(col: 1, row: 1, topAlpha: 0.52, bottomAlpha: 0.34, rimAlpha: 0.42, isActivePill: false), // Top-right: frosted glass
        TileSpec(col: 0, row: 0, topAlpha: 0.64, bottomAlpha: 0.44, rimAlpha: 0.42, isActivePill: false), // Bottom-left: frosted glass
        TileSpec(col: 1, row: 0, topAlpha: 0.94, bottomAlpha: 0.82, rimAlpha: 0.45, isActivePill: true)   // Bottom-right: active module
    ]

    for tile in tiles {
        let tx = gx + CGFloat(tile.col) * (tileSize + gap)
        let ty = gy + CGFloat(tile.row) * (tileSize + gap)
        let rect = CGRect(x: tx, y: ty, width: tileSize, height: tileSize)
        let path = CGPath(roundedRect: rect, cornerWidth: tileRadius, cornerHeight: tileRadius, transform: nil)

        // Drop shadow behind each glass tile
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -s * 0.012),
            blur: s * 0.026,
            color: CGColor(red: 0.02, green: 0.05, blue: 0.16, alpha: 0.34)
        )
        ctx.addPath(path)
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: tile.topAlpha * 0.35))
        ctx.fillPath()
        ctx.restoreGState()

        // Vertical glass gradient fill
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        let tCols = [
            CGColor(red: 1, green: 1, blue: 1, alpha: tile.topAlpha),
            CGColor(red: 0.88, green: 0.94, blue: 1.0, alpha: tile.bottomAlpha)
        ] as CFArray
        if let grad = CGGradient(colorsSpace: colorSpace, colors: tCols, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: rect.midX, y: rect.maxY),
                end: CGPoint(x: rect.midX, y: rect.minY),
                options: []
            )
        }
        ctx.restoreGState()

        // Crisp glass rim
        ctx.saveGState()
        let tRim = CGPath(
            roundedRect: rect.insetBy(dx: max(0.5, s * 0.003), dy: max(0.5, s * 0.003)),
            cornerWidth: tileRadius * 0.95,
            cornerHeight: tileRadius * 0.95,
            transform: nil
        )
        ctx.addPath(tRim)
        ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: tile.rimAlpha))
        ctx.setLineWidth(max(1.0, s * 0.007))
        ctx.strokePath()
        ctx.restoreGState()

        // Subtle toggle indicator dot inside the top-left bright tile for modular-switch identity
        if tile.col == 0 && tile.row == 1 && size >= 64 {
            let pillW = tileSize * 0.44
            let pillH = tileSize * 0.24
            let pillRect = CGRect(
                x: rect.midX - pillW * 0.5,
                y: rect.midY - pillH * 0.5,
                width: pillW,
                height: pillH
            )
            let pillPath = CGPath(roundedRect: pillRect, cornerWidth: pillH * 0.5, cornerHeight: pillH * 0.5, transform: nil)
            ctx.saveGState()
            ctx.addPath(pillPath)
            ctx.setFillColor(CGColor(red: 0.16, green: 0.36, blue: 0.86, alpha: 0.92))
            ctx.fillPath()

            let knobD = pillH * 0.72
            let knobRect = CGRect(
                x: pillRect.maxX - knobD - (pillH - knobD) * 0.5,
                y: pillRect.midY - knobD * 0.5,
                width: knobD,
                height: knobD
            )
            ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1.0))
            ctx.fillEllipse(in: knobRect)
            ctx.restoreGState()
        }
    }

    // 4. Unified Pliw App ("P.") bottom-right corner badge (26% size, 0.05 inset)
    let badgeSize = s * 0.26
    let badgeInset = s * 0.05
    let badgeRect = CGRect(
        x: s - badgeInset - badgeSize,
        y: badgeInset,
        width: badgeSize,
        height: badgeSize
    )
    let badgeCorner = badgeSize * 0.25
    let borderW = max(2.0, badgeSize * 0.065)

    // White cutout ring + soft shadow
    ctx.saveGState()
    let ringRect = badgeRect.insetBy(dx: -borderW * 0.5, dy: -borderW * 0.5)
    let ringPath = CGPath(
        roundedRect: ringRect,
        cornerWidth: badgeCorner + borderW * 0.35,
        cornerHeight: badgeCorner + borderW * 0.35,
        transform: nil
    )
    ctx.setShadow(
        offset: CGSize(width: 0, height: -badgeSize * 0.045),
        blur: badgeSize * 0.12,
        color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.42)
    )
    ctx.addPath(ringPath)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.96))
    ctx.fillPath()
    ctx.restoreGState()

    // Dark charcoal squircle fill
    ctx.saveGState()
    let badgePath = CGPath(roundedRect: badgeRect, cornerWidth: badgeCorner, cornerHeight: badgeCorner, transform: nil)
    ctx.addPath(badgePath)
    ctx.clip()
    let badgeGradCols = [
        CGColor(red: 0x2c / 255.0, green: 0x2c / 255.0, blue: 0x2e / 255.0, alpha: 1.0),
        CGColor(red: 0x14 / 255.0, green: 0x14 / 255.0, blue: 0x16 / 255.0, alpha: 1.0)
    ] as CFArray
    if let bg = CGGradient(colorsSpace: colorSpace, colors: badgeGradCols, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            bg,
            start: CGPoint(x: badgeRect.midX, y: badgeRect.maxY),
            end: CGPoint(x: badgeRect.midX, y: badgeRect.minY),
            options: []
        )
    }
    ctx.restoreGState()

    // Subtle inner rim on badge
    ctx.saveGState()
    let bRim = CGPath(
        roundedRect: badgeRect.insetBy(dx: badgeSize * 0.015, dy: badgeSize * 0.015),
        cornerWidth: badgeCorner * 0.94,
        cornerHeight: badgeCorner * 0.94,
        transform: nil
    )
    ctx.addPath(bRim)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.16))
    ctx.setLineWidth(max(1.0, badgeSize * 0.02))
    ctx.strokePath()
    ctx.restoreGState()

    // Geometric "Orbit L·i" (PW + L·i) monogram inside badge
    func mapPt(_ svgX: CGFloat, _ svgY: CGFloat) -> CGPoint {
        CGPoint(
            x: badgeRect.minX + (svgX / 64.0) * badgeSize,
            y: badgeRect.minY + (1.0 - svgY / 64.0) * badgeSize
        )
    }
    ctx.saveGState()
    let accentColor = CGColor(red: 0xa1 / 255.0, green: 0xa1 / 255.0, blue: 0xa6 / 255.0, alpha: 1.0)
    let primaryColor = CGColor(red: 0xf5 / 255.0, green: 0xf5 / 255.0, blue: 0xf7 / 255.0, alpha: 1.0)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)

    // Outer Orbit Frame: L + i
    if size >= 32 {
        let center = mapPt(32.0, 32.0)
        let orbitR = badgeSize * (21.5 / 64.0)
        ctx.setStrokeColor(accentColor)
        ctx.setFillColor(accentColor)
        ctx.setLineWidth(max(1.0, badgeSize * (3.0 / 64.0)))
        ctx.beginPath()
        ctx.addArc(center: center, radius: orbitR, startAngle: 138 * .pi / 180, endAngle: -56 * .pi / 180, clockwise: false)
        ctx.strokePath()
        ctx.beginPath()
        ctx.addArc(center: center, radius: orbitR, startAngle: 22 * .pi / 180, endAngle: -34 * .pi / 180, clockwise: true)
        ctx.strokePath()
        let dotC = mapPt(47.2, 16.8)
        let dotR = badgeSize * (2.3 / 64.0)
        ctx.fillEllipse(in: CGRect(x: dotC.x - dotR, y: dotC.y - dotR, width: dotR * 2, height: dotR * 2))
    }

    // Prominent Slanted PW Centerpiece
    let pPath = CGMutablePath()
    pPath.move(to: mapPt(18.6, 41.1))
    pPath.addLine(to: mapPt(22.4, 22.9))
    pPath.addLine(to: mapPt(28.8, 22.9))
    pPath.addCurve(to: mapPt(33.6, 28.2), control1: mapPt(32.3, 22.9), control2: mapPt(34.3, 25.0))
    pPath.addCurve(to: mapPt(26.8, 33.4), control1: mapPt(33.0, 31.5), control2: mapPt(30.3, 33.4))
    pPath.addLine(to: mapPt(22.9, 33.4))

    let wPath = CGMutablePath()
    wPath.move(to: mapPt(31.2, 22.9))
    wPath.addLine(to: mapPt(34.1, 41.1))
    wPath.addLine(to: mapPt(39.0, 29.1))
    wPath.addLine(to: mapPt(42.4, 41.1))
    wPath.addLine(to: mapPt(46.7, 22.9))

    ctx.setStrokeColor(primaryColor)
    ctx.setLineWidth(max(1.2, badgeSize * (3.9 / 64.0)))
    ctx.addPath(pPath)
    ctx.strokePath()
    ctx.addPath(wPath)
    ctx.strokePath()
    ctx.restoreGState()

    guard let cgImg = ctx.makeImage() else { return nil }
    let rep = NSBitmapImageRep(cgImage: cgImg)
    return rep.representation(using: .png, properties: [:])
}

let tmpIconset = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("PliwSuite.iconset")
try? FileManager.default.removeItem(at: tmpIconset)
try FileManager.default.createDirectory(at: tmpIconset, withIntermediateDirectories: true)

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, px) in specs {
    if let png = renderIcon(size: px) {
        try png.write(to: tmpIconset.appendingPathComponent(name))
        if px == 512, let previewPngPath = previewPngPath {
            try png.write(to: URL(fileURLWithPath: previewPngPath))
        }
    }
}

let outURL = URL(fileURLWithPath: outPath)
try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", tmpIconset.path, "-o", outURL.path]
try proc.run()
proc.waitUntilExit()
try? FileManager.default.removeItem(at: tmpIconset)

if proc.terminationStatus == 0 {
    print("✅ Generated icon at \(outURL.path)")
} else {
    fputs("❌ iconutil failed with status \(proc.terminationStatus)\n", stderr)
    exit(1)
}
