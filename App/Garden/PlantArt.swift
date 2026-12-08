import KelimeCore
import SwiftUI

/// Colours of a plant: leaves by level, a warm bloom, and the soil under it.
struct PlantColors {
    let leaf: Color
    let leafDark: Color
    let bloom: Color
    let bloomCenter: Color
    let soil: Color

    private static func hex(_ value: UInt32) -> Color {
        Color(red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }

    /// Six level tints and a neutral one; a thirsty plant is paler and yellower.
    static func colors(_ tint: PlantTint, thirsty: Bool, soil: Color = hex(0x8B6B4E)) -> PlantColors {
        let (leaf, bloom): (UInt32, UInt32) = switch tint {
        case .a1: (0x86BD58, 0xF5C84C)
        case .a2: (0x58A866, 0xF4A261)
        case .b1: (0x3F9C8A, 0xEF8FA0)
        case .b2: (0x3F8FAF, 0xF2B5D4)
        case .c1: (0x6F7FC0, 0xFFD166)
        case .c2: (0xA867A8, 0xFFB4A2)
        case .neutral: (0x9A9079, 0xEADFC8)
        }
        let parched = hex(0xC9B458)
        func leafColor(_ value: UInt32, _ amount: Double) -> Color {
            guard thirsty else { return hex(value) }
            return blend(hex(value), parched, amount: 0.35 * amount)
        }
        return PlantColors(
            leaf: leafColor(leaf, 1),
            leafDark: blend(leafColor(leaf, 1), Color.black, amount: 0.18),
            bloom: hex(bloom),
            bloomCenter: hex(0xB8742F),
            soil: soil)
    }

    private static func blend(_ a: Color, _ b: Color, amount: Double) -> Color {
        let x = UIColor(a).cgColor.components ?? [0, 0, 0, 1]
        let y = UIColor(b).cgColor.components ?? [0, 0, 0, 1]
        func c(_ i: Int) -> Double { Double(x[min(i, x.count - 1)]) * (1 - amount) + Double(y[min(i, y.count - 1)]) * amount }
        return Color(red: c(0), green: c(1), blue: c(2))
    }
}

/// Draws a plant in code: six stages, three variants each, a drooping look with a water drop
/// when thirsty. Everything is drawn in a unit square (the baseline at y = 0.88).
enum PlantArt {
    private static let baseY: CGFloat = 0.88
    private static let trunk = Color(red: 0.54, green: 0.42, blue: 0.30)
    private static let fruit = Color(red: 0.90, green: 0.38, blue: 0.30)
    private static let water = Color(red: 0.36, green: 0.66, blue: 0.91)

    static func draw(_ plant: Plant, soil: Color, in context: inout GraphicsContext, size: CGSize) {
        let side = min(size.width, size.height)
        context.translateBy(x: (size.width - side) / 2, y: (size.height - side) / 2)
        context.scaleBy(x: side, y: side)
        let colors = PlantColors.colors(plant.tint, thirsty: plant.thirsty, soil: soil)
        let droop: CGFloat = plant.thirsty ? 1 : 0
        drawSoil(&context, plant.stage, colors)
        switch plant.stage {
        case .seed: drawSeed(&context, plant.variant, colors)
        case .sprout: drawSprout(&context, plant.variant, droop, colors)
        case .sapling: drawSapling(&context, plant.variant, droop, colors)
        case .flower: drawFlower(&context, plant.variant, droop, colors)
        case .tree: drawTree(&context, plant.variant, droop, colors, fruits: false)
        case .fruitTree: drawTree(&context, plant.variant, droop, colors, fruits: true)
        }
        if plant.thirsty { drawDrop(&context) }
    }

    // MARK: Pieces

    private static func drawSoil(_ c: inout GraphicsContext, _ stage: PlantStage, _ colors: PlantColors) {
        let wide: CGFloat = stage == .seed ? 0.5 : (stage >= .tree ? 0.62 : 0.44)
        let shadow = Path(ellipseIn: CGRect(x: 0.5 - wide / 2, y: baseY - 0.035, width: wide, height: 0.11))
        c.fill(shadow, with: .color(colors.soil.opacity(0.28)))
        let mound = Path(ellipseIn: CGRect(x: 0.5 - wide * 0.4, y: baseY - 0.05, width: wide * 0.8, height: 0.09))
        c.fill(mound, with: .color(colors.soil))
    }

    private static func point(_ base: CGPoint, _ control: CGPoint, _ tip: CGPoint, _ t: CGFloat) -> CGPoint {
        let u = 1 - t
        return CGPoint(x: u * u * base.x + 2 * u * t * control.x + t * t * tip.x,
                       y: u * u * base.y + 2 * u * t * control.y + t * t * tip.y)
    }

    private static func stem(_ c: inout GraphicsContext, height: CGFloat, bend: CGFloat, width: CGFloat, color: Color) -> (CGPoint, CGPoint, CGPoint) {
        let base = CGPoint(x: 0.5, y: baseY - 0.02)
        let tip = CGPoint(x: 0.5 + bend, y: baseY - 0.02 - height)
        let control = CGPoint(x: 0.5 + bend * 0.1, y: baseY - 0.02 - height * 0.65)
        var path = Path()
        path.move(to: base)
        path.addQuadCurve(to: tip, control: control)
        c.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
        return (base, control, tip)
    }

    private static func leafPath(from base: CGPoint, angle: CGFloat, length: CGFloat, width: CGFloat) -> Path {
        let dir = CGPoint(x: cos(angle), y: sin(angle))
        let normal = CGPoint(x: -dir.y, y: dir.x)
        let tip = CGPoint(x: base.x + dir.x * length, y: base.y + dir.y * length)
        let mid = CGPoint(x: base.x + dir.x * length * 0.5, y: base.y + dir.y * length * 0.5)
        var p = Path()
        p.move(to: base)
        p.addQuadCurve(to: tip, control: CGPoint(x: mid.x + normal.x * width, y: mid.y + normal.y * width))
        p.addQuadCurve(to: base, control: CGPoint(x: mid.x - normal.x * width, y: mid.y - normal.y * width))
        return p
    }

    /// `side` is -1 (left) or 1 (right); `spread` is the angle from straight up, `droop` pulls it down.
    private static func leaf(_ c: inout GraphicsContext, at base: CGPoint, side: CGFloat, spread: CGFloat, droop: CGFloat,
                             length: CGFloat, width: CGFloat, _ colors: PlantColors) {
        let angle = -CGFloat.pi / 2 + side * (spread + droop * 0.75)
        let path = leafPath(from: base, angle: angle, length: length * (1 - droop * 0.1), width: width)
        c.fill(path, with: .color(colors.leaf))
        var vein = Path()
        vein.move(to: base)
        vein.addLine(to: CGPoint(x: base.x + cos(angle) * length * 0.62, y: base.y + sin(angle) * length * 0.62))
        c.stroke(vein, with: .color(colors.leafDark.opacity(0.55)), style: StrokeStyle(lineWidth: 0.008, lineCap: .round))
    }

    private static func drawDropShape(_ c: inout GraphicsContext, center: CGPoint, radius r: CGFloat, color: Color) {
        var p = Path()
        p.move(to: CGPoint(x: center.x, y: center.y - r * 1.5))
        p.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y + r * 0.2), control: CGPoint(x: center.x + r * 0.35, y: center.y - r * 0.6))
        p.addArc(center: CGPoint(x: center.x, y: center.y + r * 0.2), radius: r, startAngle: .zero, endAngle: .degrees(180), clockwise: false)
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r * 1.5), control: CGPoint(x: center.x - r * 0.35, y: center.y - r * 0.6))
        c.fill(p, with: .color(color))
    }

    private static func drawDrop(_ c: inout GraphicsContext) {
        let center = CGPoint(x: 0.83, y: 0.36)
        drawDropShape(&c, center: center, radius: 0.065, color: water)
        let shine = Path(ellipseIn: CGRect(x: center.x - 0.03, y: center.y - 0.01, width: 0.02, height: 0.032))
        c.fill(shine, with: .color(.white.opacity(0.75)))
    }

    // MARK: Stages

    private static func drawSeed(_ c: inout GraphicsContext, _ variant: Int, _ colors: PlantColors) {
        let seedColor = Color(red: 0.36, green: 0.27, blue: 0.19)
        func seed(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ angle: Double) {
            var copy = c
            copy.translateBy(x: x, y: y)
            copy.rotate(by: .degrees(angle))
            let rect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
            copy.fill(Path(ellipseIn: rect), with: .color(seedColor))
            copy.fill(Path(ellipseIn: CGRect(x: -w * 0.25, y: -h * 0.35, width: w * 0.2, height: h * 0.25)), with: .color(.white.opacity(0.25)))
        }
        switch variant {
        case 0: seed(0.5, 0.80, 0.12, 0.17, 0)
        case 1: seed(0.5, 0.81, 0.17, 0.11, -18)
        default:
            seed(0.44, 0.81, 0.09, 0.13, -12)
            seed(0.57, 0.80, 0.09, 0.13, 14)
        }
        // A hint of green, so a seed already looks like something that will grow.
        var tiny = Path()
        tiny.move(to: CGPoint(x: 0.5, y: 0.74))
        tiny.addQuadCurve(to: CGPoint(x: 0.53, y: 0.68), control: CGPoint(x: 0.5, y: 0.69))
        c.stroke(tiny, with: .color(colors.leaf.opacity(0.9)), style: StrokeStyle(lineWidth: 0.014, lineCap: .round))
    }

    private static func drawSprout(_ c: inout GraphicsContext, _ variant: Int, _ droop: CGFloat, _ colors: PlantColors) {
        let bend: CGFloat = droop * 0.12 + (variant == 1 ? 0.04 : 0)
        let (_, _, tip) = stem(&c, height: 0.27, bend: bend, width: 0.022, color: colors.leafDark)
        switch variant {
        case 0:
            leaf(&c, at: tip, side: -1, spread: 0.95, droop: droop, length: 0.22, width: 0.075, colors)
            leaf(&c, at: tip, side: 1, spread: 0.95, droop: droop, length: 0.22, width: 0.075, colors)
        case 1:
            leaf(&c, at: tip, side: -1, spread: 1.15, droop: droop, length: 0.17, width: 0.06, colors)
            leaf(&c, at: tip, side: 1, spread: 0.7, droop: droop, length: 0.27, width: 0.085, colors)
        default:
            leaf(&c, at: tip, side: -1, spread: 1.2, droop: droop, length: 0.18, width: 0.06, colors)
            leaf(&c, at: tip, side: 1, spread: 1.2, droop: droop, length: 0.18, width: 0.06, colors)
            leaf(&c, at: tip, side: 1, spread: 0.12, droop: droop, length: 0.2, width: 0.06, colors)
        }
    }

    private static func drawSapling(_ c: inout GraphicsContext, _ variant: Int, _ droop: CGFloat, _ colors: PlantColors) {
        let bend: CGFloat = droop * 0.14 + [0, 0.05, -0.04][variant % 3]
        let (base, control, tip) = stem(&c, height: 0.44, bend: bend, width: 0.026, color: colors.leafDark)
        func at(_ t: CGFloat) -> CGPoint { point(base, control, tip, t) }
        switch variant {
        case 0:
            leaf(&c, at: at(0.35), side: -1, spread: 1.05, droop: droop, length: 0.2, width: 0.07, colors)
            leaf(&c, at: at(0.35), side: 1, spread: 1.05, droop: droop, length: 0.2, width: 0.07, colors)
            leaf(&c, at: at(0.65), side: -1, spread: 0.85, droop: droop, length: 0.18, width: 0.065, colors)
            leaf(&c, at: at(0.65), side: 1, spread: 0.85, droop: droop, length: 0.18, width: 0.065, colors)
            leaf(&c, at: tip, side: 1, spread: 0.1, droop: droop, length: 0.17, width: 0.06, colors)
        case 1:
            leaf(&c, at: at(0.3), side: -1, spread: 1.0, droop: droop, length: 0.21, width: 0.07, colors)
            leaf(&c, at: at(0.5), side: 1, spread: 1.0, droop: droop, length: 0.21, width: 0.07, colors)
            leaf(&c, at: at(0.7), side: -1, spread: 0.8, droop: droop, length: 0.17, width: 0.06, colors)
            leaf(&c, at: tip, side: 1, spread: 0.7, droop: droop, length: 0.2, width: 0.065, colors)
        default:
            for t in [0.28, 0.5, 0.72] as [CGFloat] {
                leaf(&c, at: at(t), side: -1, spread: 1.1 - t * 0.4, droop: droop, length: 0.19 - t * 0.04, width: 0.065, colors)
                leaf(&c, at: at(t), side: 1, spread: 1.1 - t * 0.4, droop: droop, length: 0.19 - t * 0.04, width: 0.065, colors)
            }
        }
    }

    private static func drawFlower(_ c: inout GraphicsContext, _ variant: Int, _ droop: CGFloat, _ colors: PlantColors) {
        let bend: CGFloat = droop * 0.2 + [0, 0.04, -0.05][variant % 3]
        let (base, control, tip) = stem(&c, height: 0.5, bend: bend, width: 0.026, color: colors.leafDark)
        leaf(&c, at: point(base, control, tip, 0.3), side: -1, spread: 1.1, droop: droop, length: 0.2, width: 0.07, colors)
        leaf(&c, at: point(base, control, tip, 0.42), side: 1, spread: 1.1, droop: droop, length: 0.2, width: 0.07, colors)
        // The head sags when thirsty.
        let head = CGPoint(x: tip.x + droop * 0.03, y: tip.y + droop * 0.06)
        var copy = c
        copy.translateBy(x: head.x, y: head.y)
        copy.rotate(by: .degrees(Double(droop) * 28 * (bend >= 0 ? 1 : -1)))
        switch variant {
        case 0:
            for i in 0..<8 {
                var petal = copy
                petal.rotate(by: .degrees(Double(i) * 45))
                petal.fill(Path(ellipseIn: CGRect(x: -0.028, y: -0.125, width: 0.056, height: 0.1)), with: .color(colors.bloom))
            }
            copy.fill(Path(ellipseIn: CGRect(x: -0.05, y: -0.05, width: 0.1, height: 0.1)), with: .color(colors.bloomCenter))
        case 1:
            // A tulip: a cup of three pointed petals.
            var cup = Path()
            cup.move(to: CGPoint(x: -0.075, y: -0.1))
            cup.addQuadCurve(to: CGPoint(x: 0, y: 0.04), control: CGPoint(x: -0.09, y: 0.04))
            cup.addQuadCurve(to: CGPoint(x: 0.075, y: -0.1), control: CGPoint(x: 0.09, y: 0.04))
            cup.addLine(to: CGPoint(x: 0.04, y: -0.05))
            cup.addLine(to: CGPoint(x: 0, y: -0.12))
            cup.addLine(to: CGPoint(x: -0.04, y: -0.05))
            cup.closeSubpath()
            copy.fill(cup, with: .color(colors.bloom))
            var inner = Path()
            inner.move(to: CGPoint(x: 0, y: -0.12))
            inner.addQuadCurve(to: CGPoint(x: 0, y: 0.03), control: CGPoint(x: 0.03, y: -0.04))
            copy.stroke(inner, with: .color(colors.bloomCenter.opacity(0.45)), style: StrokeStyle(lineWidth: 0.008, lineCap: .round))
        default:
            for i in 0..<5 {
                var petal = copy
                petal.rotate(by: .degrees(Double(i) * 72))
                petal.fill(Path(ellipseIn: CGRect(x: -0.04, y: -0.125, width: 0.08, height: 0.08)), with: .color(colors.bloom))
            }
            copy.fill(Path(ellipseIn: CGRect(x: -0.035, y: -0.035, width: 0.07, height: 0.07)), with: .color(colors.bloomCenter))
        }
    }

    private static func drawTree(_ c: inout GraphicsContext, _ variant: Int, _ droop: CGFloat, _ colors: PlantColors, fruits: Bool) {
        let lean: CGFloat = droop * 0.05
        var trunkPath = Path()
        trunkPath.move(to: CGPoint(x: 0.5, y: baseY - 0.02))
        trunkPath.addQuadCurve(to: CGPoint(x: 0.5 + lean, y: 0.5), control: CGPoint(x: 0.5 - 0.02, y: 0.65))
        c.stroke(trunkPath, with: .color(trunk), style: StrokeStyle(lineWidth: 0.065, lineCap: .round))
        var copy = c
        copy.translateBy(x: lean, y: droop * 0.04)
        // Canopy circles: (x, y, radius), then the same circles lighter and smaller on top.
        let circles: [(CGFloat, CGFloat, CGFloat)] = switch variant {
        case 0: [(0.5, 0.36, 0.21), (0.36, 0.46, 0.15), (0.64, 0.46, 0.15)]
        case 1: [(0.5, 0.3, 0.17), (0.5, 0.42, 0.19), (0.38, 0.5, 0.11), (0.62, 0.5, 0.11)]
        default: [(0.34, 0.42, 0.13), (0.5, 0.3, 0.16), (0.66, 0.42, 0.13), (0.5, 0.46, 0.15), (0.42, 0.34, 0.12)]
        }
        for circle in circles {
            copy.fill(Path(ellipseIn: CGRect(x: circle.0 - circle.2, y: circle.1 - circle.2, width: circle.2 * 2, height: circle.2 * 2)), with: .color(colors.leafDark))
        }
        for circle in circles {
            let r = circle.2 * 0.86
            copy.fill(Path(ellipseIn: CGRect(x: circle.0 - r - 0.012, y: circle.1 - r - 0.018, width: r * 2, height: r * 2)), with: .color(colors.leaf))
        }
        if fruits {
            let spots: [(CGFloat, CGFloat)] = switch variant {
            case 0: [(0.42, 0.34), (0.58, 0.4), (0.34, 0.5), (0.66, 0.5), (0.5, 0.22)]
            case 1: [(0.45, 0.28), (0.57, 0.36), (0.4, 0.46), (0.62, 0.5), (0.5, 0.5)]
            default: [(0.36, 0.42), (0.5, 0.26), (0.64, 0.4), (0.48, 0.5), (0.58, 0.32)]
            }
            for spot in spots {
                copy.fill(Path(ellipseIn: CGRect(x: spot.0 - 0.027, y: spot.1 - 0.027, width: 0.054, height: 0.054)), with: .color(fruit))
                copy.fill(Path(ellipseIn: CGRect(x: spot.0 - 0.013, y: spot.1 - 0.017, width: 0.016, height: 0.016)), with: .color(.white.opacity(0.55)))
            }
        }
    }
}

/// One plant, drawn at any size. When its stage changes (after a round of watering) it grows
/// back from a smaller size with a soft spring.
struct PlantView: View {
    let plant: Plant
    var soil: Color = Color(red: 0.54, green: 0.42, blue: 0.31)
    @State private var scale: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Canvas { context, size in
            var context = context
            PlantArt.draw(plant, soil: soil, in: &context, size: size)
        }
        .scaleEffect(scale, anchor: UnitPoint(x: 0.5, y: 0.88))
        .onChange(of: plant.stage) { old, new in
            guard new > old, !reduceMotion else { return }
            scale = 0.55
            withAnimation(.spring(response: 0.9, dampingFraction: 0.55)) { scale = 1 }
        }
        .accessibilityElement()
        .accessibilityLabel("\(plant.word), \(plant.stage.title)" + (plant.thirsty ? ", susamış" : ""))
    }
}
