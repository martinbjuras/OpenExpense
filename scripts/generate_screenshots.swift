import AppKit
import CoreGraphics
import Foundation

// Exact App Store 6.7"/6.9" iPhone screenshot dimensions
let canvasW: CGFloat = 1290
let canvasH: CGFloat = 2796

struct Palette {
    let outerBgTop: NSColor
    let outerBgBottom: NSColor
    let headline: NSColor
    let subheadline: NSColor
    let bezel: NSColor
    let bezelStroke: NSColor
    let screenBg: NSColor
    let surface: NSColor
    let surfaceElevated: NSColor
    let border: NSColor
    let textPrimary: NSColor
    let textSecondary: NSColor
    let textTertiary: NSColor
    let btnBg: NSColor
    let btnFg: NSColor
    let positive: NSColor
    let danger: NSColor
    let warning: NSColor
}

func hex(_ s: String, alpha: CGFloat = 1.0) -> NSColor {
    var val: UInt64 = 0
    Scanner(string: s).scanHexInt64(&val)
    let r = CGFloat((val >> 16) & 0xFF) / 255.0
    let g = CGFloat((val >> 8) & 0xFF) / 255.0
    let b = CGFloat(val & 0xFF) / 255.0
    return NSColor(srgbRed: r, green: g, blue: b, alpha: alpha)
}

let darkPalette = Palette(
    outerBgTop: hex("070709"),
    outerBgBottom: hex("000000"),
    headline: .white,
    subheadline: hex("8E8E93"),
    bezel: hex("141418"),
    bezelStroke: hex("2C2C34"),
    screenBg: hex("000000"),
    surface: hex("0D0D0F"),
    surfaceElevated: hex("16161A"),
    border: hex("24242A"),
    textPrimary: .white,
    textSecondary: hex("8E8E93"),
    textTertiary: hex("52525B"),
    btnBg: .white,
    btnFg: .black,
    positive: hex("34D399"),
    danger: hex("F87171"),
    warning: hex("FBBF24")
)

let lightPalette = Palette(
    outerBgTop: hex("F2F2F7"),
    outerBgBottom: hex("E6E6EE"),
    headline: hex("09090B"),
    subheadline: hex("63636A"),
    bezel: hex("1C1C1E"),
    bezelStroke: hex("3A3A3F"),
    screenBg: hex("FFFFFF"),
    surface: hex("F5F5F7"),
    surfaceElevated: hex("EAEAEF"),
    border: hex("E2E2E8"),
    textPrimary: hex("09090B"),
    textSecondary: hex("63636A"),
    textTertiary: hex("9A9AA3"),
    btnBg: hex("09090B"),
    btnFg: .white,
    positive: hex("059669"),
    danger: hex("DC2626"),
    warning: hex("D97706")
)

func roundedFont(_ size: CGFloat, weight: NSFont.Weight) -> NSFont {
    let base = NSFont.systemFont(ofSize: size, weight: weight)
    if let desc = base.fontDescriptor.withDesign(.rounded), let f = NSFont(descriptor: desc, size: size) {
        return f
    }
    return base
}

func drawText(_ text: String, x: CGFloat, y: CGFloat, width: CGFloat = 1000, size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor, rounded: Bool = false, align: NSTextAlignment = .left, tracking: CGFloat = 0) {
    let font = rounded ? roundedFont(size, weight: weight) : NSFont.systemFont(ofSize: size, weight: weight)
    let para = NSMutableParagraphStyle()
    para.alignment = align
    para.lineBreakMode = .byTruncatingTail
    var attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: para
    ]
    if tracking != 0 {
        attrs[.kern] = tracking
    }
    let ns = NSAttributedString(string: text, attributes: attrs)
    ns.draw(in: NSRect(x: x, y: y, width: width, height: size * 1.45))
}

func fillRoundedRect(_ rect: NSRect, radius: CGFloat, fill: NSColor, stroke: NSColor? = nil, lineWidth: CGFloat = 2) {
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    fill.setFill()
    path.fill()
    if let stroke {
        stroke.setStroke()
        path.lineWidth = lineWidth
        path.stroke()
    }
}

func drawSymbol(_ name: String, in rect: NSRect, color: NSColor, weight: NSFont.Weight = .semibold) {
    let config = NSImage.SymbolConfiguration(pointSize: rect.height * 0.72, weight: weight)
    guard let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config) else { return }
    let tinted = NSImage(size: img.size)
    tinted.lockFocus()
    color.set()
    let imgRect = NSRect(origin: .zero, size: img.size)
    img.draw(in: imgRect)
    imgRect.fill(using: .sourceAtop)
    tinted.unlockFocus()

    let aspect = img.size.width / max(img.size.height, 1)
    var drawW = rect.width
    var drawH = drawW / max(aspect, 0.01)
    if drawH > rect.height {
        drawH = rect.height
        drawW = drawH * aspect
    }
    let drawRect = NSRect(
        x: rect.midX - drawW / 2,
        y: rect.midY - drawH / 2,
        width: drawW,
        height: drawH
    )
    tinted.draw(in: drawRect)
}

func drawBadge(cx: CGFloat, cy: CGFloat, size: CGFloat, icon: String, color: NSColor) {
    let r = NSRect(x: cx - size / 2, y: cy - size / 2, width: size, height: size)
    fillRoundedRect(r, radius: size / 2, fill: color.withAlphaComponent(0.15), stroke: color.withAlphaComponent(0.3), lineWidth: 2)
    drawSymbol(icon, in: r.insetBy(dx: size * 0.24, dy: size * 0.24), color: color)
}

func drawFloatingDock(screen: NSRect, activeIndex: Int, p: Palette, showPlus: Bool = true) {
    let dockH: CGFloat = 114
    let dockY = screen.maxY - 160
    let plusSize: CGFloat = 114
    let dockW: CGFloat = showPlus ? 660 : 540
    let totalW = showPlus ? dockW + 24 + plusSize : dockW
    let startX = screen.midX - totalW / 2

    fillRoundedRect(NSRect(x: startX, y: dockY, width: dockW, height: dockH), radius: dockH / 2, fill: p.surface.withAlphaComponent(0.96), stroke: p.border, lineWidth: 2)

    let tabs: [(String, String)] = [
        ("Overview", "square.grid.2x2"),
        ("Spending", "arrow.up.right"),
        ("Income", "arrow.down.left"),
        ("Settings", "slider.horizontal.3")
    ]
    var cursorX = startX + 14
    for (idx, tab) in tabs.enumerated() {
        let isSel = idx == activeIndex
        let w: CGFloat = isSel ? 236 : 126
        let pillRect = NSRect(x: cursorX, y: dockY + 12, width: w, height: dockH - 24)
        if isSel {
            fillRoundedRect(pillRect, radius: pillRect.height / 2, fill: p.btnBg)
            drawSymbol(tab.1, in: NSRect(x: pillRect.minX + 26, y: pillRect.midY - 18, width: 36, height: 36), color: p.btnFg)
            drawText(tab.0, x: pillRect.minX + 74, y: pillRect.midY - 18, width: 150, size: 28, weight: .semibold, color: p.btnFg)
        } else {
            drawSymbol(tab.1, in: NSRect(x: pillRect.midX - 18, y: pillRect.midY - 18, width: 36, height: 36), color: p.textSecondary)
        }
        cursorX += w + 8
    }

    if showPlus {
        let plusRect = NSRect(x: startX + dockW + 24, y: dockY, width: plusSize, height: plusSize)
        fillRoundedRect(plusRect, radius: plusSize / 2, fill: p.btnBg)
        drawSymbol("plus", in: plusRect.insetBy(dx: 32, dy: 32), color: p.btnFg, weight: .bold)
    }

    // Home indicator
    fillRoundedRect(NSRect(x: screen.midX - 165, y: screen.maxY - 26, width: 330, height: 11), radius: 5.5, fill: p.textPrimary.withAlphaComponent(0.35))
}

func renderCanvas(filename: String, headline: String, subheadline: String, p: Palette, drawScreen: (NSRect, Palette) -> Void) {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(canvasW),
        pixelsHigh: Int(canvasH),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    let baseCtx = NSGraphicsContext(bitmapImageRep: rep)!
    let cg = baseCtx.cgContext
    cg.translateBy(x: 0, y: canvasH)
    cg.scaleBy(x: 1, y: -1)
    let flippedCtx = NSGraphicsContext(cgContext: cg, flipped: true)
    NSGraphicsContext.current = flippedCtx

    // Background gradient
    let grad = NSGradient(starting: p.outerBgTop, ending: p.outerBgBottom)!
    grad.draw(in: NSRect(x: 0, y: 0, width: canvasW, height: canvasH), angle: 90)

    // Marketing header
    drawText(headline, x: 70, y: 158, width: canvasW - 140, size: 74, weight: .bold, color: p.headline, rounded: true, align: .center)
    drawText(subheadline, x: 90, y: 274, width: canvasW - 180, size: 38, weight: .medium, color: p.subheadline, align: .center)

    // Phone bezel frame
    let phoneW: CGFloat = 1050
    let phoneH: CGFloat = 2240
    let phoneX = (canvasW - phoneW) / 2
    let phoneY: CGFloat = 430
    let phoneRect = NSRect(x: phoneX, y: phoneY, width: phoneW, height: phoneH)
    fillRoundedRect(phoneRect, radius: 130, fill: p.bezel, stroke: p.bezelStroke, lineWidth: 5)

    // Screen area clipped to rounded rect
    let screen = phoneRect.insetBy(dx: 24, dy: 24)
    cg.saveGState()
    NSBezierPath(roundedRect: screen, xRadius: 108, yRadius: 108).addClip()
    p.screenBg.setFill()
    screen.fill()

    // Status bar & Dynamic Island
    drawText("9:41", x: screen.minX + 68, y: screen.minY + 34, width: 140, size: 32, weight: .semibold, color: p.textPrimary)
    fillRoundedRect(NSRect(x: screen.midX - 115, y: screen.minY + 28, width: 230, height: 56), radius: 28, fill: .black)
    drawSymbol("wifi", in: NSRect(x: screen.maxX - 175, y: screen.minY + 36, width: 34, height: 30), color: p.textPrimary)
    drawSymbol("battery.100", in: NSRect(x: screen.maxX - 125, y: screen.minY + 36, width: 52, height: 30), color: p.textPrimary)

    // Draw app UI inside screen
    drawScreen(screen, p)

    cg.restoreGState()
    NSGraphicsContext.restoreGraphicsState()

    let outDir = URL(fileURLWithPath: "AppStore/Screenshots")
    try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
    let outURL = outDir.appendingPathComponent(filename)
    let pngData = rep.representation(using: .png, properties: [:])!
    try! pngData.write(to: outURL)
    print("Saved \(outURL.path) (\(rep.pixelsWide)x\(rep.pixelsHigh))")

    // Also export 6.3" iPhone size (1206x2622) locally for App Store Connect
    let out63Dir = URL(fileURLWithPath: "AppStore/Screenshots-6.3")
    try? FileManager.default.createDirectory(at: out63Dir, withIntermediateDirectories: true)
    let out63URL = out63Dir.appendingPathComponent(filename)
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/sips")
    task.arguments = ["-z", "2622", "1206", outURL.path, "--out", out63URL.path]
    task.standardOutput = Pipe()
    task.standardError = Pipe()
    try? task.run()
    task.waitUntilExit()
}

func drawMonthHeader(title: String, screen: NSRect, p: Palette) -> CGFloat {
    let y = screen.minY + 126
    drawText(title, x: screen.minX + 46, y: y, width: 420, size: 62, weight: .bold, color: p.textPrimary, rounded: true)
    // Month switcher
    let pillY = y + 10
    fillRoundedRect(NSRect(x: screen.maxX - 385, y: pillY, width: 58, height: 58), radius: 29, fill: p.surfaceElevated)
    drawSymbol("chevron.left", in: NSRect(x: screen.maxX - 371, y: pillY + 15, width: 28, height: 28), color: p.textSecondary)
    drawText("December 2026", x: screen.maxX - 322, y: pillY + 11, width: 215, size: 28, weight: .semibold, color: p.textPrimary, align: .center)
    fillRoundedRect(NSRect(x: screen.maxX - 102, y: pillY, width: 58, height: 58), radius: 29, fill: p.surfaceElevated)
    drawSymbol("chevron.right", in: NSRect(x: screen.maxX - 88, y: pillY + 15, width: 28, height: 28), color: p.textTertiary)
    return y + 106
}

// MARK: - 1 & 5: Overview Screen (Dark & Light)
func drawOverviewUI(screen: NSRect, p: Palette) {
    let pad: CGFloat = 44
    let contentW = screen.width - pad * 2
    var y = drawMonthHeader(title: "Overview", screen: screen, p: p)

    // Hero Net Balance Card
    let heroH: CGFloat = 530
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: heroH), radius: 48, fill: p.surface, stroke: p.border, lineWidth: 2)
    drawText("NET BALANCE", x: screen.minX + pad + 42, y: y + 40, width: 320, size: 23, weight: .semibold, color: p.textSecondary, tracking: 2.2)

    // Excl. recurring pill
    fillRoundedRect(NSRect(x: screen.maxX - pad - 270, y: y + 32, width: 230, height: 48), radius: 24, fill: p.surfaceElevated)
    drawText("Excl. recurring", x: screen.maxX - pad - 255, y: y + 42, width: 200, size: 22, weight: .semibold, color: p.warning, align: .center)

    drawText("+$1,420.50", x: screen.minX + pad + 42, y: y + 86, width: 700, size: 84, weight: .bold, color: p.positive, rounded: true)

    // Divider
    fillRoundedRect(NSRect(x: screen.minX + pad + 42, y: y + 216, width: contentW - 84, height: 2), radius: 1, fill: p.border)

    // Symmetric Income vs Spending
    let halfW = (contentW - 84) / 2
    drawText("INCOME", x: screen.minX + pad + 42, y: y + 242, width: 220, size: 22, weight: .semibold, color: p.textSecondary, tracking: 1.5)
    drawText("$3,650.00", x: screen.minX + pad + 42, y: y + 280, width: halfW - 20, size: 46, weight: .bold, color: p.positive, rounded: true)
    drawText("2 payments", x: screen.minX + pad + 42, y: y + 340, width: 240, size: 24, weight: .regular, color: p.textTertiary)

    fillRoundedRect(NSRect(x: screen.midX, y: y + 248, width: 2, height: 112), radius: 1, fill: p.border)

    drawText("SPENDING", x: screen.midX + 34, y: y + 242, width: 220, size: 22, weight: .semibold, color: p.textSecondary, tracking: 1.5)
    drawText("$2,229.50", x: screen.midX + 34, y: y + 280, width: halfW - 20, size: 46, weight: .bold, color: p.danger, rounded: true)
    drawText("24 expenses", x: screen.midX + 34, y: y + 340, width: 240, size: 24, weight: .regular, color: p.textTertiary)

    // Budget progress bar
    fillRoundedRect(NSRect(x: screen.minX + pad + 42, y: y + 394, width: contentW - 84, height: 2), radius: 1, fill: p.border)
    let barW = contentW - 84
    fillRoundedRect(NSRect(x: screen.minX + pad + 42, y: y + 424, width: barW, height: 12), radius: 6, fill: p.surfaceElevated)
    fillRoundedRect(NSRect(x: screen.minX + pad + 42, y: y + 424, width: barW * 0.62, height: 12), radius: 6, fill: p.textPrimary)
    drawText("Monthly budget (excl. recurring): $929.50 / $1,500.00", x: screen.minX + pad + 42, y: y + 458, width: barW - 100, size: 25, weight: .medium, color: p.textSecondary)
    drawText("62%", x: screen.maxX - pad - 140, y: y + 458, width: 98, size: 26, weight: .bold, color: p.textPrimary, rounded: true, align: .right)

    y += heroH + 44

    // Spend by Card (compact)
    drawText("SPEND BY CARD (3)", x: screen.minX + pad + 6, y: y, width: 420, size: 23, weight: .semibold, color: p.textSecondary, tracking: 2.0)
    fillRoundedRect(NSRect(x: screen.maxX - pad - 126, y: y - 8, width: 126, height: 46), radius: 23, fill: p.surfaceElevated)
    drawText("+ Add", x: screen.maxX - pad - 126, y: y + 1, width: 126, size: 24, weight: .semibold, color: p.textSecondary, align: .center)
    y += 50

    let cardsData: [(String, String, String, String?, NSColor)] = [
        ("Main Card", "Everyday spending", "$612.40", nil, hex("3B82F6")),
        ("Bills Card", "Rent & utilities", "$1,300.00", "+$1,500.00", hex("34D399")),
        ("Groceries", "Food & dining", "$317.10", nil, hex("F59E0B"))
    ]
    let cardListH: CGFloat = CGFloat(cardsData.count) * 116
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: cardListH), radius: 38, fill: p.surface, stroke: p.border, lineWidth: 2)
    for (i, c) in cardsData.enumerated() {
        let rowY = y + CGFloat(i) * 116
        fillRoundedRect(NSRect(x: screen.minX + pad + 32, y: rowY + 49, width: 18, height: 18), radius: 9, fill: c.4)
        drawText(c.0, x: screen.minX + pad + 72, y: rowY + 24, width: 340, size: 30, weight: .semibold, color: p.textPrimary)
        drawText(c.1, x: screen.minX + pad + 72, y: rowY + 62, width: 340, size: 23, weight: .regular, color: p.textTertiary)
        if let inc = c.3 {
            drawText(inc, x: screen.maxX - pad - 440, y: rowY + 42, width: 170, size: 24, weight: .semibold, color: p.positive, rounded: true, align: .right)
        }
        drawText(c.2, x: screen.maxX - pad - 255, y: rowY + 38, width: 180, size: 31, weight: .bold, color: p.textPrimary, rounded: true, align: .right)
        drawSymbol("chevron.right", in: NSRect(x: screen.maxX - pad - 56, y: rowY + 46, width: 20, height: 22), color: p.textTertiary)
        if i < cardsData.count - 1 {
            fillRoundedRect(NSRect(x: screen.minX + pad + 72, y: rowY + 115, width: contentW - 72, height: 2), radius: 1, fill: p.border)
        }
    }

    y += cardListH + 44

    // Spend by Category
    drawText("SPEND BY CATEGORY", x: screen.minX + pad + 6, y: y, width: 420, size: 23, weight: .semibold, color: p.textSecondary, tracking: 2.0)
    y += 46

    let cats: [(String, String, String, String, CGFloat, NSColor)] = [
        ("Bills", "bolt.fill", "2 items • 58%", "$1,300.00", 0.58, hex("8B5CF6")),
        ("Groceries", "basket.fill", "8 items • 18%", "$402.50", 0.18, hex("10B981")),
        ("Food", "fork.knife", "6 items • 12%", "$268.00", 0.12, hex("F59E0B")),
        ("Coffee", "cup.and.saucer.fill", "5 items • 7%", "$156.00", 0.07, hex("D97706"))
    ]
    let catH: CGFloat = CGFloat(cats.count) * 144
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: catH), radius: 38, fill: p.surface, stroke: p.border, lineWidth: 2)
    for (i, cat) in cats.enumerated() {
        let rowY = y + CGFloat(i) * 144
        drawBadge(cx: screen.minX + pad + 62, cy: rowY + 58, size: 68, icon: cat.1, color: cat.5)
        drawText(cat.0, x: screen.minX + pad + 116, y: rowY + 26, width: 320, size: 30, weight: .semibold, color: p.textPrimary)
        drawText(cat.2, x: screen.minX + pad + 116, y: rowY + 64, width: 320, size: 23, weight: .regular, color: p.textTertiary)
        drawText(cat.3, x: screen.maxX - pad - 255, y: rowY + 38, width: 180, size: 30, weight: .bold, color: p.textPrimary, rounded: true, align: .right)
        drawSymbol("chevron.right", in: NSRect(x: screen.maxX - pad - 56, y: rowY + 46, width: 20, height: 22), color: p.textTertiary)

        // Bar
        let bW = contentW - 68
        fillRoundedRect(NSRect(x: screen.minX + pad + 34, y: rowY + 112, width: bW, height: 9), radius: 4.5, fill: p.surfaceElevated)
        fillRoundedRect(NSRect(x: screen.minX + pad + 34, y: rowY + 112, width: bW * cat.4, height: 9), radius: 4.5, fill: cat.5)
    }

    drawFloatingDock(screen: screen, activeIndex: 0, p: p)
}

// MARK: - 2: Spending Screen
func drawSpendingUI(screen: NSRect, p: Palette) {
    let pad: CGFloat = 44
    let contentW = screen.width - pad * 2
    var y = drawMonthHeader(title: "Spending", screen: screen, p: p)

    // Hero Spent Card
    let heroH: CGFloat = 315
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: heroH), radius: 48, fill: p.surface, stroke: p.border, lineWidth: 2)
    drawText("TOTAL SPENT • EXCL. RECURRING", x: screen.minX + pad + 42, y: y + 38, width: 620, size: 22, weight: .semibold, color: p.textSecondary, tracking: 2.0)
    drawText("22 items", x: screen.maxX - pad - 200, y: y + 38, width: 158, size: 24, weight: .medium, color: p.textTertiary, align: .right)
    drawText("$929.50", x: screen.minX + pad + 42, y: y + 84, width: 600, size: 84, weight: .bold, color: p.textPrimary, rounded: true)

    let barW = contentW - 84
    fillRoundedRect(NSRect(x: screen.minX + pad + 42, y: y + 208, width: barW, height: 12), radius: 6, fill: p.surfaceElevated)
    fillRoundedRect(NSRect(x: screen.minX + pad + 42, y: y + 208, width: barW * 0.62, height: 12), radius: 6, fill: p.textPrimary)
    drawText("$570.50 left of $1,500.00 • excl. recurring", x: screen.minX + pad + 42, y: y + 242, width: barW - 100, size: 25, weight: .medium, color: p.textSecondary)
    drawText("62%", x: screen.maxX - pad - 140, y: y + 242, width: 98, size: 26, weight: .bold, color: p.textPrimary, rounded: true, align: .right)

    y += heroH + 34

    // Card filter chips
    let cardChips: [(String, Bool, NSColor?)] = [
        ("All Cards", true, nil),
        ("Main Card  $612", false, hex("3B82F6")),
        ("Groceries  $317", false, hex("F59E0B"))
    ]
    var cx = screen.minX + pad
    for chip in cardChips {
        let w: CGFloat = chip.1 ? 210 : 325
        fillRoundedRect(NSRect(x: cx, y: y, width: w, height: 68), radius: 34, fill: chip.1 ? p.btnBg : p.surface, stroke: chip.1 ? nil : p.border, lineWidth: 2)
        if let dot = chip.2 {
            fillRoundedRect(NSRect(x: cx + 24, y: y + 26, width: 16, height: 16), radius: 8, fill: dot)
            drawText(chip.0, x: cx + 52, y: y + 18, width: w - 64, size: 26, weight: .semibold, color: p.textPrimary)
        } else {
            drawText(chip.0, x: cx, y: y + 18, width: w, size: 26, weight: .semibold, color: p.btnFg, align: .center)
        }
        cx += w + 18
    }
    y += 96

    // TODAY section
    drawText("TODAY", x: screen.minX + pad + 8, y: y, width: 300, size: 24, weight: .semibold, color: p.textSecondary, tracking: 1.5)
    drawText("$38.65", x: screen.maxX - pad - 200, y: y, width: 192, size: 24, weight: .medium, color: p.textTertiary, rounded: true, align: .right)
    y += 44

    let todayRows: [(String, String, String, String, String?, NSColor, Bool)] = [
        ("Blue Bottle Coffee", "Coffee • Main Card", "cup.and.saucer.fill", "$6.45", nil, hex("D97706"), true),
        ("Trader Joe's", "Groceries • Groceries", "basket.fill", "$32.20", nil, hex("10B981"), true)
    ]
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: 272), radius: 40, fill: p.surface, stroke: p.border, lineWidth: 2)
    for (i, r) in todayRows.enumerated() {
        let ry = y + CGFloat(i) * 136
        drawBadge(cx: screen.minX + pad + 68, cy: ry + 68, size: 80, icon: r.2, color: r.5)
        drawText(r.0, x: screen.minX + pad + 130, y: ry + 32, width: 450, size: 31, weight: .semibold, color: p.textPrimary)
        drawText(r.1, x: screen.minX + pad + 130, y: ry + 74, width: 450, size: 25, weight: .medium, color: p.textSecondary)
        drawText(r.3, x: screen.maxX - pad - 250, y: ry + 48, width: 214, size: 32, weight: .bold, color: p.textPrimary, rounded: true, align: .right)
        if i == 0 {
            fillRoundedRect(NSRect(x: screen.minX + pad + 130, y: ry + 135, width: contentW - 130, height: 2), radius: 1, fill: p.border)
        }
    }

    y += 316

    // YESTERDAY (including travel foreign currency example!)
    drawText("YESTERDAY", x: screen.minX + pad + 8, y: y, width: 300, size: 24, weight: .semibold, color: p.textSecondary, tracking: 1.5)
    drawText("$78.90", x: screen.maxX - pad - 200, y: y, width: 192, size: 24, weight: .medium, color: p.textTertiary, rounded: true, align: .right)
    y += 44

    let yRows: [(String, String, String, String, String?, NSColor)] = [
        ("Café de Flore", "Food • Main Card", "fork.knife", "$13.60", "€12.50", hex("F59E0B")),
        ("Uber Trip", "Transport • Main Card", "car.fill", "$24.80", "£19.60", hex("3B82F6")),
        ("Whole Foods Market", "Groceries • Groceries", "basket.fill", "$40.50", nil, hex("10B981"))
    ]
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: 408), radius: 40, fill: p.surface, stroke: p.border, lineWidth: 2)
    for (i, r) in yRows.enumerated() {
        let ry = y + CGFloat(i) * 136
        drawBadge(cx: screen.minX + pad + 68, cy: ry + 68, size: 80, icon: r.2, color: r.5)
        drawText(r.0, x: screen.minX + pad + 130, y: ry + 32, width: 450, size: 31, weight: .semibold, color: p.textPrimary)
        drawText(r.1, x: screen.minX + pad + 130, y: ry + 74, width: 450, size: 25, weight: .medium, color: p.textSecondary)
        if let orig = r.4 {
            drawText(r.3, x: screen.maxX - pad - 250, y: ry + 34, width: 214, size: 31, weight: .bold, color: p.textPrimary, rounded: true, align: .right)
            drawText(orig, x: screen.maxX - pad - 250, y: ry + 76, width: 214, size: 24, weight: .medium, color: p.textTertiary, rounded: true, align: .right)
        } else {
            drawText(r.3, x: screen.maxX - pad - 250, y: ry + 48, width: 214, size: 31, weight: .bold, color: p.textPrimary, rounded: true, align: .right)
        }
        if i < yRows.count - 1 {
            fillRoundedRect(NSRect(x: screen.minX + pad + 130, y: ry + 135, width: contentW - 130, height: 2), radius: 1, fill: p.border)
        }
    }

    drawFloatingDock(screen: screen, activeIndex: 1, p: p)
}

// MARK: - 3: Quick Add Expense Sheet
func drawQuickAddUI(screen: NSRect, p: Palette) {
    let pad: CGFloat = 46
    let contentW = screen.width - pad * 2
    var y = screen.minY + 122

    // Grabber
    fillRoundedRect(NSRect(x: screen.midX - 42, y: screen.minY + 96, width: 84, height: 10), radius: 5, fill: p.textTertiary)

    // Top bar
    drawText("New Expense", x: screen.minX + pad, y: y + 6, width: 360, size: 38, weight: .semibold, color: p.textPrimary)
    // Foreign currency pill selected (EUR)
    fillRoundedRect(NSRect(x: screen.maxX - pad - 210, y: y, width: 124, height: 56), radius: 28, fill: p.btnBg)
    drawText("EUR ▾", x: screen.maxX - pad - 210, y: y + 12, width: 124, size: 25, weight: .bold, color: p.btnFg, rounded: true, align: .center)
    fillRoundedRect(NSRect(x: screen.maxX - pad - 62, y: y, width: 56, height: 56), radius: 28, fill: p.surfaceElevated)
    drawSymbol("xmark", in: NSRect(x: screen.maxX - pad - 47, y: y + 15, width: 26, height: 26), color: p.textSecondary)

    y += 160
    drawText("€18.50", x: screen.minX + pad, y: y, width: contentW, size: 118, weight: .bold, color: p.textPrimary, rounded: true, align: .center)
    drawText("≈ $20.11", x: screen.minX + pad, y: y + 144, width: contentW, size: 32, weight: .medium, color: p.textSecondary, rounded: true, align: .center)

    y += 245

    // Merchant field
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: 96), radius: 28, fill: p.surface, stroke: p.border, lineWidth: 2)
    drawSymbol("storefront", in: NSRect(x: screen.minX + pad + 30, y: y + 32, width: 32, height: 32), color: p.textTertiary)
    drawText("Boulangerie Poilâne", x: screen.minX + pad + 82, y: y + 30, width: 680, size: 31, weight: .medium, color: p.textPrimary)
    y += 118

    // Note + Repeat + Date row
    let noteW = contentW - 290
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: noteW, height: 84), radius: 24, fill: p.surface, stroke: p.border, lineWidth: 2)
    drawText("Note (optional)", x: screen.minX + pad + 30, y: y + 25, width: noteW - 40, size: 28, weight: .regular, color: p.textTertiary)

    fillRoundedRect(NSRect(x: screen.minX + pad + noteW + 18, y: y, width: 84, height: 84), radius: 24, fill: p.surface, stroke: p.border, lineWidth: 2)
    drawSymbol("arrow.triangle.2.circlepath", in: NSRect(x: screen.minX + pad + noteW + 44, y: y + 26, width: 32, height: 32), color: p.textSecondary)

    fillRoundedRect(NSRect(x: screen.maxX - pad - 170, y: y, width: 170, height: 84), radius: 24, fill: p.surface, stroke: p.border, lineWidth: 2)
    drawText("Today", x: screen.maxX - pad - 170, y: y + 25, width: 170, size: 27, weight: .medium, color: p.textSecondary, align: .center)
    y += 116

    // Card pills
    let cardPills: [(String, Bool, NSColor)] = [
        ("Main Card", true, hex("3B82F6")),
        ("Bills Card", false, hex("34D399")),
        ("Groceries", false, hex("F59E0B"))
    ]
    var px = screen.minX + pad
    for cp in cardPills {
        let w: CGFloat = 225
        fillRoundedRect(NSRect(x: px, y: y, width: w, height: 64), radius: 32, fill: cp.1 ? p.btnBg : p.surface, stroke: cp.1 ? nil : p.border, lineWidth: 2)
        fillRoundedRect(NSRect(x: px + 26, y: y + 24, width: 16, height: 16), radius: 8, fill: cp.1 ? p.btnFg : cp.2)
        drawText(cp.0, x: px + 54, y: y + 16, width: w - 66, size: 25, weight: .semibold, color: cp.1 ? p.btnFg : p.textPrimary)
        px += w + 16
    }
    y += 88

    // Category pills
    let catPills: [(String, String, Bool, NSColor)] = [
        ("Food", "fork.knife", true, hex("F59E0B")),
        ("Coffee", "cup.and.saucer.fill", false, hex("D97706")),
        ("Groceries", "basket.fill", false, hex("10B981")),
        ("Transport", "car.fill", false, hex("3B82F6"))
    ]
    px = screen.minX + pad
    for cp in catPills {
        let w: CGFloat = 205
        fillRoundedRect(NSRect(x: px, y: y, width: w, height: 68), radius: 34, fill: cp.2 ? p.btnBg : p.surface, stroke: cp.2 ? nil : p.border, lineWidth: 2)
        drawSymbol(cp.1, in: NSRect(x: px + 24, y: y + 20, width: 26, height: 26), color: cp.2 ? p.btnFg : cp.3)
        drawText(cp.0, x: px + 60, y: y + 18, width: w - 70, size: 25, weight: .semibold, color: cp.2 ? p.btnFg : p.textPrimary)
        px += w + 16
    }
    y += 106

    // Custom Numpad
    let keys = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], [".", "0", "⌫"]]
    let gap: CGFloat = 20
    let keyW = (contentW - gap * 2) / 3
    let keyH: CGFloat = 112
    for row in keys {
        for (cIdx, k) in row.enumerated() {
            let kx = screen.minX + pad + CGFloat(cIdx) * (keyW + gap)
            let kr = NSRect(x: kx, y: y, width: keyW, height: keyH)
            fillRoundedRect(kr, radius: 28, fill: p.surfaceElevated)
            if k == "⌫" {
                drawSymbol("delete.left", in: NSRect(x: kr.midX - 22, y: kr.midY - 20, width: 44, height: 40), color: p.textPrimary)
            } else {
                drawText(k, x: kx, y: y + 26, width: keyW, size: 48, weight: .medium, color: p.textPrimary, rounded: true, align: .center)
            }
        }
        y += keyH + gap
    }

    y += 14
    // Add Expense CTA
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: 112), radius: 32, fill: p.btnBg)
    drawText("Add Expense", x: screen.minX + pad, y: y + 34, width: contentW, size: 34, weight: .semibold, color: p.btnFg, align: .center)

    fillRoundedRect(NSRect(x: screen.midX - 165, y: screen.maxY - 26, width: 330, height: 11), radius: 5.5, fill: p.textPrimary.withAlphaComponent(0.35))
}

// MARK: - 4: Income Screen
func drawIncomeUI(screen: NSRect, p: Palette) {
    let pad: CGFloat = 44
    let contentW = screen.width - pad * 2
    var y = drawMonthHeader(title: "Income", screen: screen, p: p)

    // Hero Income Card
    let heroH: CGFloat = 285
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: heroH), radius: 48, fill: p.surface, stroke: p.border, lineWidth: 2)
    drawText("RECEIVED THIS MONTH", x: screen.minX + pad + 42, y: y + 40, width: 520, size: 22, weight: .semibold, color: p.textSecondary, tracking: 2.0)
    drawText("2 payments", x: screen.maxX - pad - 240, y: y + 40, width: 198, size: 24, weight: .medium, color: p.textTertiary, align: .right)
    drawText("$3,650.00", x: screen.minX + pad + 42, y: y + 88, width: 700, size: 84, weight: .bold, color: p.positive, rounded: true)
    drawText("Year to date: $41,800.00", x: screen.minX + pad + 42, y: y + 210, width: 600, size: 26, weight: .medium, color: p.textSecondary)

    y += heroH + 38

    // Filter pills
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: 130, height: 64), radius: 32, fill: p.btnBg)
    drawText("All", x: screen.minX + pad, y: y + 16, width: 130, size: 26, weight: .semibold, color: p.btnFg, align: .center)

    fillRoundedRect(NSRect(x: screen.minX + pad + 148, y: y, width: 220, height: 64), radius: 32, fill: p.surface, stroke: p.border, lineWidth: 2)
    fillRoundedRect(NSRect(x: screen.minX + pad + 174, y: y + 24, width: 16, height: 16), radius: 8, fill: hex("34D399"))
    drawText("Bills Card", x: screen.minX + pad + 202, y: y + 16, width: 150, size: 26, weight: .semibold, color: p.textPrimary)

    y += 102

    drawText("PAYMENTS", x: screen.minX + pad + 8, y: y, width: 300, size: 24, weight: .semibold, color: p.textSecondary, tracking: 1.5)
    y += 46

    let payments: [(String, String, String, String?)] = [
        ("Monthly Salary", "Checking Bank • Dec 1", "+$2,800.00", nil),
        ("Design Consulting", "Bills Card • Dec 10", "+$850.00", "€782.00")
    ]
    fillRoundedRect(NSRect(x: screen.minX + pad, y: y, width: contentW, height: 276), radius: 40, fill: p.surface, stroke: p.border, lineWidth: 2)
    for (i, item) in payments.enumerated() {
        let ry = y + CGFloat(i) * 138
        drawBadge(cx: screen.minX + pad + 68, cy: ry + 69, size: 80, icon: "arrow.down.left", color: p.positive)
        drawText(item.0, x: screen.minX + pad + 130, y: ry + 32, width: 460, size: 31, weight: .semibold, color: p.textPrimary)
        drawText(item.1, x: screen.minX + pad + 130, y: ry + 74, width: 460, size: 25, weight: .medium, color: p.textSecondary)
        if let orig = item.3 {
            drawText(item.2, x: screen.maxX - pad - 280, y: ry + 34, width: 244, size: 31, weight: .bold, color: p.positive, rounded: true, align: .right)
            drawText(orig, x: screen.maxX - pad - 280, y: ry + 76, width: 244, size: 24, weight: .medium, color: p.textTertiary, rounded: true, align: .right)
        } else {
            drawText(item.2, x: screen.maxX - pad - 280, y: ry + 48, width: 244, size: 31, weight: .bold, color: p.positive, rounded: true, align: .right)
        }
        if i == 0 {
            fillRoundedRect(NSRect(x: screen.minX + pad + 130, y: ry + 137, width: contentW - 130, height: 2), radius: 1, fill: p.border)
        }
    }

    drawFloatingDock(screen: screen, activeIndex: 2, p: p)
}

renderCanvas(
    filename: "01_Overview_Dark.png",
    headline: "Every dollar, clearly laid out.",
    subheadline: "Net balance, cards, and categories at a glance.",
    p: darkPalette,
    drawScreen: drawOverviewUI
)

renderCanvas(
    filename: "02_Spending_Dark.png",
    headline: "Categorized in seconds.",
    subheadline: "Filter by card or category, with travel currency support.",
    p: darkPalette,
    drawScreen: drawSpendingUI
)

renderCanvas(
    filename: "03_QuickAdd_Dark.png",
    headline: "Log expenses with one thumb.",
    subheadline: "Custom numpad, live currency conversion & monthly bills.",
    p: darkPalette,
    drawScreen: drawQuickAddUI
)

renderCanvas(
    filename: "04_Income_Dark.png",
    headline: "Keep income organized.",
    subheadline: "Track paychecks & transfers without cluttering spending.",
    p: darkPalette,
    drawScreen: drawIncomeUI
)

renderCanvas(
    filename: "05_LightMode_Overview.png",
    headline: "Pitch-black or pure white.",
    subheadline: "Adaptive Dark, Light & System themes. 100% on-device.",
    p: lightPalette,
    drawScreen: drawOverviewUI
)
