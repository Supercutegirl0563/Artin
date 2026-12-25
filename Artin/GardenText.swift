import SwiftUI

/// Text that grows a small garden. Usage: GardenText("in bloom")
struct GardenText: View {
    var text: String
    var flower = Color(red: 1, green: 0.08, blue: 0)
    var stem = Color(red: 0.2, green: 0.34, blue: 1)
    var detail = Color(red: 1, green: 0.71, blue: 0.66)
    var ink = Color.white

    /// PostScript name of a font you have licensed and bundled, e.g. GT Ultra.
    var fontName = "PlayfairDisplay-Bold"

    @State private var births: [Date] = []
    @State private var pointer = Pointer()

    init(_ text: String) { self.text = text }

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(&context, size: size, now: timeline.date)
            }
        }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { pointer.target = $0.location; pointer.touching = true }
            .onEnded { _ in pointer.touching = false })
        .onAppear { sync(old: "", new: text) }
        .onChange(of: text) { old, new in sync(old: old, new: new) }
        .accessibilityElement()
        .accessibilityLabel(text)
    }

    // Keep the age of unchanged letters; only new ones grow.
    private func sync(old: String, new: String) {
        let kept = min(zip(old, new).prefix { $0.0 == $0.1 }.count, births.count)
        let now = Date()
        births = Array(births.prefix(kept))
        for i in 0..<(new.count - kept) {
            births.append(now.addingTimeInterval(Double(i) * 0.09))
        }
    }

    private func font(_ size: CGFloat) -> Font {
        // Falls back to the system serif if the font isn't bundled.
        UIFont(name: fontName, size: size) != nil
            ? .custom(fontName, fixedSize: size)
            : .system(size: size, weight: .bold, design: .serif)
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize, now: Date) {
        let chars = text.map { String($0) }
        guard !chars.isEmpty, births.count == chars.count else { return }
        let big = CGSize(width: 10_000, height: 10_000)

        func resolve(_ s: String, _ fontSize: CGFloat) -> GraphicsContext.ResolvedText {
            context.resolve(Text(s).font(font(fontSize)).foregroundColor(ink))
        }

        let unit = chars.reduce(0) { $0 + resolve($1, 100).measure(in: big).width }
        guard unit > 0 else { return }
        let S = min(size.height * 0.3, size.width * 0.82 / unit * 100)
        let glyphs = chars.map { resolve($0, S) }
        let widths = glyphs.map { $0.measure(in: big).width }
        var x = (size.width - widths.reduce(0, +)) / 2
        let baseline = size.height / 2 + S * 0.33

        pointer.step()

        var centers: [CGFloat] = []
        for w in widths { centers.append(x + w / 2); x += w }

        func plants(front: Bool) {
            for (i, ch) in chars.enumerated() where ch != " " {
                var r = SeededRandom(seed: UInt64(i + 1) &* 7919 &+ UInt64(ch.unicodeScalars.first!.value))
                let age = now.timeIntervalSince(births[i])
                for n in 0..<3 {
                    plant(&context, at: CGPoint(x: centers[i], y: baseline),
                          S: S, age: age - Double(n) * 0.15, index: n,
                          front: front, random: &r, time: now.timeIntervalSinceReferenceDate)
                }
            }
        }

        plants(front: false)
        for (i, glyph) in glyphs.enumerated() {
            let base = glyph.firstBaseline(in: big)
            context.draw(glyph, at: CGPoint(x: centers[i] - widths[i] / 2, y: baseline - base),
                         anchor: .topLeading)
        }
        plants(front: true)
    }

    private func plant(_ context: inout GraphicsContext, at origin: CGPoint, S: CGFloat,
                       age: Double, index: Int, front: Bool,
                       random r: inout SeededRandom, time: Double) {
        func rand(_ a: CGFloat, _ b: CGFloat) -> CGFloat { CGFloat.random(in: a...b, using: &r) }

        // Draw every random value first so both layers stay in step.
        let start = CGPoint(x: origin.x + rand(-0.2, 0.2) * S, y: origin.y - rand(0, 0.4) * S)
        let down = index == 2
        let length = rand(0.5, 1.0) * S * (down ? 0.5 : 1)
        let lean = rand(-0.5, 0.5) * S
        let bend = rand(-0.5, 0.5) * S
        let isFront = rand(0, 1) > 0.5
        let hasRose = index == 0 || rand(0, 1) > 0.6
        let radius = rand(0.12, 0.22) * S
        let leafAt = rand(0.3, 0.75)
        let rot = rand(-0.5, 0.5)
        let ph1 = rand(0, 6.28)
        let ph2 = rand(0, 6.28)
        let turns = rand(1.8, 2.8)

        guard isFront == front, age > 0 else { return }

        // "Boil": a tiny redraw jitter about 8 times a second.
        let frame = floor(time / 0.12)
        let id = Double(origin.x) * 0.13 + Double(index)
        func noise(_ n: Double) -> CGFloat {
            let v = sin(n) * 43758.5453
            return CGFloat((v - floor(v)) * 2 - 1)
        }
        let amp = max(0.8, S * 0.01)
        let jx = noise(id * 1.37 + frame * 7.13) * amp
        let jy = noise(id * 2.71 + frame * 3.11) * amp

        var end = CGPoint(x: start.x + lean, y: start.y + (down ? length : -length))
        var control = CGPoint(x: start.x + bend, y: (start.y + end.y) / 2)

        // New growth wobbles, then settles.
        let height = max(0, (origin.y - end.y) / S)
        if age < 2.5 {
            let damp = CGFloat(exp(-age * 3.2))
            end.x += S * 0.07 * height * damp * CGFloat(sin(age * 11))
            end.y += S * 0.035 * height * damp * CGFloat(sin(age * 11 + 1.2))
        }

        // Stems lean toward your finger, and roses turn to face it.
        let dx = pointer.position.x - end.x, dy = pointer.position.y - end.y
        let distance = max(hypot(dx, dy), 1)
        let near = max(0, 1 - distance / max(260, S * 3))
        let pull = near * near * (3 - 2 * near) * pointer.strength
        let tilt = CGVector(dx: dx / distance * pull, dy: dy / distance * pull)
        end.x += tilt.dx * S * 0.15 * height + jx
        end.y += tilt.dy * S * 0.08 * height + jy
        control.x += tilt.dx * S * 0.05 * height + jx

        var path = Path()
        path.move(to: start)
        path.addQuadCurve(to: end, control: control)
        let grown = CGFloat(1 - pow(1 - min(age / 0.7, 1), 3))
        context.stroke(path.trimmedPath(from: 0, to: grown), with: .color(stem),
                       style: StrokeStyle(lineWidth: S * 0.022, lineCap: .round))

        // Leaf
        let leafScale = spring(age - 0.7 * Double(leafAt))
        if leafScale > 0 {
            let t = leafAt, u = 1 - leafAt
            let p = CGPoint(x: u * u * start.x + 2 * u * t * control.x + t * t * end.x,
                            y: u * u * start.y + 2 * u * t * control.y + t * t * end.y)
            let L = S * 0.22 * leafScale
            var leaf = Path()
            leaf.move(to: .zero)
            leaf.addQuadCurve(to: CGPoint(x: L, y: 0), control: CGPoint(x: L / 2, y: -L * 0.4))
            leaf.addQuadCurve(to: .zero, control: CGPoint(x: L / 2, y: L * 0.4))
            let angle: CGFloat = bend > 0 ? -0.4 : .pi + 0.4
            let move = CGAffineTransform(translationX: p.x, y: p.y).rotated(by: angle)
            context.fill(leaf.applying(move), with: .color(stem))
        }

        let roseAge = age - 0.55
        guard hasRose, roseAge > 0 else { return }
        rose(&context, at: end, R: radius, rot: rot + noise(id * 5.3 + frame * 1.7) * 0.035 + tilt.dx * 0.22,
             ph1: ph1, ph2: ph2, turns: turns, tilt: tilt, age: roseAge)
    }

    private func rose(_ context: inout GraphicsContext, at c: CGPoint, R: CGFloat, rot: CGFloat,
                      ph1: CGFloat, ph2: CGFloat, turns: CGFloat, tilt: CGVector, age: Double) {
        let amount = hypot(tilt.dx, tilt.dy)

        // Place a point on the flower head, squashed as it turns toward you.
        func place(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CGPoint {
            var dx = x * cos(rot) - y * sin(rot)
            var dy = x * sin(rot) + y * cos(rot)
            if amount > 0.0001 {
                let ux = tilt.dx / amount, uy = tilt.dy / amount
                let k = (dx * ux + dy * uy) * -0.28 * amount
                dx += k * ux + tilt.dx * R * z
                dy += k * uy + tilt.dy * R * z
            }
            return CGPoint(x: c.x + dx, y: c.y + dy)
        }

        func line(_ points: [CGPoint], _ progress: CGFloat, _ width: CGFloat) {
            var path = Path()
            path.addLines(points)
            context.stroke(path.trimmedPath(from: 0, to: progress), with: .color(detail),
                           style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        // Petals, back to front: x, y, width, height, angle, depth, has edge line
        let petals: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, Bool)] = [
            (0, -0.36, 0.56, 0.54, 0, 0, false),
            (-0.5, -0.06, 0.6, 0.6, -0.35, 0, false),
            (0.52, -0.06, 0.6, 0.6, 0.35, 0, false),
            (-0.42, 0.3, 0.62, 0.48, 0.2, 0.12, true),
            (0.47, 0.3, 0.62, 0.48, -0.2, 0.12, true),
            (0.05, 0.42, 0.56, 0.38, 0, 0.14, false)
        ]
        let lw = max(0.8, R * 0.045)

        for (i, q) in petals.enumerated() {
            let (cx, cy, rx, ry, angle, depth, edge) = q
            let s = spring(age - Double(i) * 0.085, damping: 8, speed: 14)
            if s <= 0.001 { continue }
            let a = angle + (1 - min(1, s)) * (cx < 0 ? 0.5 : -0.5)

            func point(_ th: CGFloat) -> CGPoint {
                let wobble = 1 + 0.08 * sin(3 * th + ph1 + CGFloat(i)) + 0.04 * sin(5 * th + ph2)
                let lx = cos(th) * rx * wobble, ly = sin(th) * ry * wobble
                let px = cx + lx * cos(a) - ly * sin(a)
                let py = cy + lx * sin(a) + ly * cos(a)
                return place(px * s * R, (0.5 + (py - 0.5) * s) * R, depth)
            }

            var petal = Path()
            petal.addLines((0..<26).map { point(CGFloat($0) / 26 * .pi * 2) })
            petal.closeSubpath()
            context.fill(petal, with: .color(flower))

            if edge, R >= 12, s > 0.4 {
                let arc = (0...14).map { point(.pi * (1.18 + 0.64 * CGFloat($0) / 14)) }
                line(arc, min(1, (s - 0.4) / 0.5), lw * 0.8)
            }
        }

        // The spiral and scalloped edge draw themselves last.
        let t = min(max((age - 0.59) / 0.52, 0), 1)
        let progress = CGFloat(1 - pow(1 - t, 3))
        guard progress > 0 else { return }
        let count = R < 20 ? min(turns, 1.3) : R < 32 ? turns * 0.8 : turns

        line((0...70).map { k -> CGPoint in
            let u = CGFloat(k) / 70
            let th = ph1 + u * count * .pi * 2
            let d = R * (0.08 + 0.57 * u)
            return place(cos(th) * d * 1.05, sin(th) * d * 0.72 - 0.12 * R, 0.34 - 0.24 * u)
        }, progress, lw)

        if R >= 14 {
            line((0...36).map { k -> CGPoint in
                let u = CGFloat(k) / 36
                return place((-0.72 + 1.5 * u) * R, (0.36 + 0.16 * abs(sin(u * .pi * 3))) * R, 0.18)
            }, progress, lw)
        }
    }

    private func spring(_ t: Double, damping: Double = 7, speed: Double = 15) -> CGFloat {
        t <= 0 ? 0 : CGFloat(1 - exp(-t * damping) * cos(t * speed))
    }
}

// Eases toward the finger so plants move smoothly.
private final class Pointer {
    var target = CGPoint.zero
    var position = CGPoint.zero
    var touching = false
    var strength: CGFloat = 0

    func step() {
        if strength < 0.01 { position = target }
        position.x += (target.x - position.x) * 0.12
        position.y += (target.y - position.y) * 0.12
        strength += ((touching ? 1 : 0) - strength) * 0.09
    }
}

private struct SeededRandom: RandomNumberGenerator {
    var seed: UInt64
    mutating func next() -> UInt64 {
        seed &+= 0x9E3779B97F4A7C15
        var z = seed
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

// Demo screen: type to grow.
struct GardenDemo: View {
    @State private var words = "in bloom"

    var body: some View {
        VStack {
            GardenText(words)
            TextField("Type something", text: $words)
                .textFieldStyle(.roundedBorder)
                .padding()
        }
        .background(Color.black)
    }
}

#Preview { GardenDemo() }
