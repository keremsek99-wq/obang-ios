import SwiftUI
import ObangKit

/// Obang, the very serious little stamp. His eyes are two ㅇ and his mouth is a letter.
struct MascotView: View {
    enum Mouth { case calm, wow, flat, happy }

    var mouth: Mouth = .calm
    var size: CGFloat = 52

    var body: some View {
        Canvas { context, canvas in
            let u = canvas.width / 96
            func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> Path {
                Path(roundedRect: CGRect(x: x * u, y: y * u, width: w * u, height: h * u), cornerRadius: r * u)
            }
            func ring(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: (cx - r) * u, y: (cy - r) * u, width: 2 * r * u, height: 2 * r * u))
            }
            let face = GraphicsContext.Shading.color(Palette.paper)
            let pen = StrokeStyle(lineWidth: 4.5 * u, lineCap: .round, lineJoin: .round)

            context.fill(rect(35, 4, 26, 24, 9), with: .color(Palette.ink))
            context.fill(rect(10, 22, 76, 68, 21), with: .color(Palette.red))
            context.stroke(rect(17, 29, 62, 54, 15), with: face, lineWidth: 2.5 * u)
            context.stroke(ring(35, 51, 6.5), with: face, lineWidth: 4.5 * u)
            context.stroke(ring(61, 51, 6.5), with: face, lineWidth: 4.5 * u)

            var lips = Path()
            switch mouth {
            case .calm:
                lips.move(to: CGPoint(x: 41 * u, y: 71 * u))
                lips.addLine(to: CGPoint(x: 48 * u, y: 62 * u))
                lips.addLine(to: CGPoint(x: 55 * u, y: 71 * u))
            case .wow:
                lips = rect(42, 61, 12, 11, 2.5)
            case .flat:
                lips.move(to: CGPoint(x: 40 * u, y: 67 * u))
                lips.addLine(to: CGPoint(x: 56 * u, y: 67 * u))
            case .happy:
                lips.move(to: CGPoint(x: 42 * u, y: 60 * u))
                lips.addLine(to: CGPoint(x: 42 * u, y: 72 * u))
                lips.addLine(to: CGPoint(x: 54 * u, y: 72 * u))
                lips.addLine(to: CGPoint(x: 54 * u, y: 60 * u))
                lips.move(to: CGPoint(x: 42 * u, y: 66 * u))
                lips.addLine(to: CGPoint(x: 54 * u, y: 66 * u))
            }
            context.stroke(lips, with: face, style: pen)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// How a letter tile is drawn on the map and in lessons.
enum TileLook {
    case learned, fading, waiting, plain
}

struct JamoTile: View {
    let char: Character
    var look: TileLook = .learned
    var size: CGFloat = 52

    private var family: Family { Hangul.jamo(char)?.family ?? .vowel }

    private var background: Color {
        switch look {
        case .learned: return Palette.fill(family)
        case .fading: return Palette.fill(family).opacity(family == .s || family == .vowel ? 1 : 0.45)
        case .waiting: return Palette.tint(family)
        case .plain: return Palette.white
        }
    }

    private var foreground: Color {
        switch look {
        case .learned: return Palette.on(family)
        case .fading: return family == .s || family == .vowel ? Palette.ink : Palette.onTint(family)
        case .waiting: return Palette.onTint(family).opacity(0.5)
        case .plain: return Palette.ink
        }
    }

    private var border: Color {
        switch look {
        case .learned:
            return family == .s || family == .vowel ? Palette.ink : .clear
        case .fading:
            return family == .s || family == .vowel ? Palette.ink : Palette.fill(family)
        case .waiting:
            return family == .s || family == .vowel ? Palette.line : .clear
        case .plain:
            return Palette.ink
        }
    }

    private var dashed: Bool {
        switch look {
        case .fading: return true
        case .waiting: return family == .s
        default: return false
        }
    }

    var body: some View {
        let radius = size * 0.27
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(background)
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(border, style: StrokeStyle(lineWidth: 2, dash: dashed ? [5, 4] : []))
            )
            .overlay(
                Text(String(char))
                    .font(Face.korean(size * 0.5))
                    .foregroundStyle(foreground)
            )
            .frame(width: size, height: size)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var background: Color = Palette.ink
    var foreground: Color = Palette.paper

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Face.ui(18))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(background))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Face.ui(17))
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.ink, lineWidth: 2))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// An underlined text button with a full-size touch target.
struct LinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Face.ui(15))
            .underline()
            .foregroundStyle(Palette.ink)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// The red name seal: the blocks of a name, top to bottom.
struct SealCard: View {
    let hangul: String
    var width: CGFloat = 196

    var body: some View {
        let blocks = Array(hangul)
        let count = max(blocks.count, 1)
        let letter = min(width * 0.6, (width * 2.05) / CGFloat(count) * 0.86)
        VStack(spacing: 0) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                Text(String(block))
                    .font(Face.seal(letter))
                    .foregroundStyle(Palette.white)
                    .frame(height: letter * 1.08)
            }
        }
        .frame(width: width - 20, height: max(width * 2.05, letter * 1.08 * CGFloat(count) + 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Palette.paper, lineWidth: 3)
        )
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Palette.red))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.t("Your name seal: \(hangul)", "Tu sello: \(hangul)"))
    }
}

/// A small seal for corners of the screen.
struct MiniSeal: View {
    let hangul: String

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(Array(hangul.prefix(4)).enumerated()), id: \.offset) { _, block in
                Text(String(block))
                    .font(Face.korean(19, weight: .black))
                    .foregroundStyle(Palette.white)
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Palette.red))
        .rotationEffect(.degrees(4))
        .accessibilityHidden(true)
    }
}

/// ONE-TIME · NO SUBSCRIPTION, stamped at an angle.
struct OneTimeStamp: View {
    var body: some View {
        VStack(spacing: 4) {
            Text(L.t("ONE-TIME", "PAGO ÚNICO"))
                .font(Face.ui(L.isSpanish ? 15 : 18))
                .tracking(1.8)
                .lineLimit(1)
                .fixedSize()
            Text(L.t("NO SUBSCRIPTION", "SIN SUSCRIPCIÓN"))
                .font(Face.ui(L.isSpanish ? 9.5 : 10.5))
                .tracking(1.4)
                .lineLimit(1)
                .fixedSize()
        }
        .foregroundStyle(Palette.red)
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Palette.red, lineWidth: 3))
        .rotationEffect(.degrees(-6))
    }
}

/// The thin bars that count days on the map and steps in a lesson.
struct Segments: View {
    let total: Int
    let done: Int
    var on: Color = Palette.ink
    var off: Color = Palette.faint

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<max(total, 1), id: \.self) { index in
                Capsule()
                    .fill(index < done ? on : off)
                    .frame(height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Draws a letter from its strokes. Finished strokes are solid; the one being traced shows a dashed guide
/// and fills as the finger moves; strokes still to come are faint.
struct GlyphCanvas: View {
    let strokes: [[Pt]]
    var done: Set<Int>
    var active: Int?
    var activeProgress: Double = 0
    var ink: Color = Palette.ink
    var bed: Color = Palette.faint
    var guide: Color = Palette.ink
    var lineWidth: Double = 14

    var body: some View {
        Canvas { context, canvas in
            let side = min(canvas.width, canvas.height)
            let u = side / 100
            let solid = StrokeStyle(lineWidth: lineWidth * u, lineCap: .square, lineJoin: .miter)

            func path(_ points: [Pt]) -> Path {
                var p = Path()
                guard let first = points.first else { return p }
                p.move(to: CGPoint(x: first.x * u, y: first.y * u))
                for point in points.dropFirst() {
                    p.addLine(to: CGPoint(x: point.x * u, y: point.y * u))
                }
                return p
            }

            // Strokes still to come lie underneath, finished ones on top, so crossings look inked.
            for (index, stroke) in strokes.enumerated() where !done.contains(index) {
                context.stroke(path(stroke), with: .color(bed), style: solid)
            }
            for (index, stroke) in strokes.enumerated() where done.contains(index) {
                context.stroke(path(stroke), with: .color(ink), style: solid)
            }
            if let active, active < strokes.count, !done.contains(active) {
                let stroke = strokes[active]
                let shape = path(stroke)
                if activeProgress > 0 {
                    context.stroke(shape.trimmedPath(from: 0, to: min(activeProgress, 1)), with: .color(ink), style: solid)
                }
                context.stroke(shape, with: .color(guide),
                               style: StrokeStyle(lineWidth: 2.2 * u, lineCap: .round, dash: [5 * u, 5 * u]))
                if let start = stroke.first, activeProgress == 0 {
                    let r = 5.5 * u
                    let dot = Path(ellipseIn: CGRect(x: start.x * u - r, y: start.y * u - r, width: 2 * r, height: 2 * r))
                    context.fill(dot, with: .color(guide))
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// A round button that says a Korean syllable or word aloud.
struct SpeakButton: View {
    @EnvironmentObject private var speaker: Speaker
    let text: String
    var label: String?
    var background: Color = Palette.vowel
    var foreground: Color = Palette.ink

    var body: some View {
        if speaker.available {
            Button {
                speaker.say(text)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 15, weight: .bold))
                    Text(text)
                        .font(Face.korean(28))
                    if let label {
                        Text(label)
                            .font(Face.ui(17))
                    }
                }
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity)
                .frame(height: 64)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(background))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L.t("Play \(label ?? text)", "Reproducir \(label ?? text)"))
        }
    }
}

extension View {
    /// A short sideways shake for a wrong choice.
    func shake(_ trigger: Int) -> some View {
        modifier(ShakeEffect(travel: CGFloat(trigger)))
    }
}

struct ShakeEffect: GeometryEffect {
    var travel: CGFloat

    var animatableData: CGFloat {
        get { travel }
        set { travel = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 7 * sin(travel * .pi * 4), y: 0))
    }
}
