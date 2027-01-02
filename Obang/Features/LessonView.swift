import SwiftUI
import ObangKit

/// A run of steps: one day of the path, a practice round, or a reading pack.
struct LessonView: View {
    enum Plan: Equatable {
        case day(Int)
        case practice
        case pack(String)
    }

    let plan: Plan

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var store: Store
    @State private var steps: [Step] = []
    @State private var index = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button {
                    model.closeLesson()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(L.t("Close", "Cerrar"))
                Segments(total: steps.count, done: index)
            }
            .padding(.leading, 12)
            .padding(.trailing, 24)
            .padding(.top, 4)

            if index < steps.count {
                stepView(steps[index])
                    .id(index)
                    .transition(.opacity)
            } else {
                Spacer()
            }
        }
        .onAppear {
            if steps.isEmpty { steps = makeSteps() }
            if steps.isEmpty { finish() } else { noteStep(index) }
        }
    }

    private var pool: [Word] {
        switch plan {
        case .day(let day): return Course.lesson(day: day)?.words ?? []
        case .practice: return Course.words(through: max(model.progress.completedLessons, 1))
        case .pack(let id): return Course.pack(id: id)?.words ?? []
        }
    }

    private func makeSteps() -> [Step] {
        let now = Date()
        switch plan {
        case .day(let day):
            guard let lesson = Course.lesson(day: day) else { return [] }
            // Letters low on ink come back first, a few at a time.
            let due = day > 1 ? model.progress.lowOnInk(now: now).prefix(4).map { Step.recall($0) } : []
            return due + lesson.steps
        case .practice:
            let letters = model.progress.practiceLetters(now: now, limit: 8).map { Step.recall($0) }
            let words = Course.words(through: max(model.progress.completedLessons, 1))
            let start = words.isEmpty ? 0 : Int(now.timeIntervalSince1970 / 86_400) % words.count
            let picked = (0..<min(4, words.count)).map { Step.read(words[(start + $0 * 3) % words.count]) }
            return letters + picked
        case .pack(let id):
            return (Course.pack(id: id)?.words ?? []).map { Step.read($0) }
        }
    }

    /// Counts a step of a free day the first time it is reached. Letters that came back for review at the
    /// start of the day are not part of the day's own steps and are not counted.
    private func noteStep(_ at: Int) {
        guard case .day(let day) = plan, FunnelStep.lessons.contains(day),
              let own = Course.lesson(day: day)?.steps else { return }
        let lead = steps.count - own.count
        guard at >= lead, let key = FunnelStep.key(for: own, at: at - lead) else { return }
        Telemetry.record(.lessonStep(day, key))
    }

    private func advance() {
        if index + 1 < steps.count {
            withAnimation(.easeInOut(duration: 0.2)) { index += 1 }
            noteStep(index)
        } else {
            finish()
        }
    }

    private func finish() {
        switch plan {
        case .day(let day): model.finishLesson(day: day, hasFull: store.hasFull)
        case .practice: model.finishPractice()
        case .pack(let id): model.finishPack(id)
        }
    }

    @ViewBuilder private func stepView(_ step: Step) -> some View {
        switch step {
        case .meet(let char):
            MeetStepView(char: char, onNext: advance)
        case .derive(let derivation):
            DeriveStepView(derivation: derivation, onNext: advance)
        case .build(let word):
            BuildStepView(word: word, onNext: advance)
        case .read(let word):
            ReadStepView(word: word, options: Course.romanOptions(for: word, pool: pool), onNext: advance)
        case .write(let char):
            WriteStepView(char: char, onNext: advance)
        case .recall(let char):
            RecallStepView(char: char, onResult: { model.recordReview(char, success: $0) }, onNext: advance)
        case .info(let card):
            InfoStepView(card: card, onNext: advance)
        }
    }
}

// MARK: Shared pieces

/// The coloured panel at the top of a letter step.
struct StepPanel<Content: View>: View {
    let family: Family
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .padding(.bottom, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(PanelColors.background(family))
            )
            .padding(.horizontal, 8)
            .padding(.top, 8)
    }
}

enum PanelColors {
    /// White and vowel tiles get the neutral paper tone as a panel; the three colours and ink fill it.
    static func background(_ family: Family) -> Color {
        switch family {
        case .s, .vowel: return Palette.vowel
        default: return Palette.fill(family)
        }
    }

    static func text(_ family: Family) -> Color {
        switch family {
        case .s, .vowel, .m: return Palette.ink
        default: return Palette.paper
        }
    }

    /// The colour of a stroke not drawn yet: a solid step away from the panel, so crossings stay clean.
    static func bed(_ family: Family) -> Color {
        switch family {
        case .g: return Color(hex: 0x4A69D8)
        case .n: return Color(hex: 0xD5594A)
        case .m: return Color(hex: 0xDDA304)
        case .ng: return Color(hex: 0x3A372F)
        case .s, .vowel: return Color(hex: 0xD3CDBE)
        }
    }
}

/// Obang and one line of his.
struct MascotLine: View {
    var mouth: MascotView.Mouth = .calm
    let text: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            MascotView(mouth: mouth, size: 52)
            Text(text)
                .font(Face.ui(20))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// An answer button with three looks: untouched, right, and ruled out.
struct OptionButton: View {
    enum Mark { case open, right, wrong }

    let title: String
    let mark: Mark
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Face.ui(20))
                .foregroundStyle(mark == .right ? Palette.paper : (mark == .wrong ? Palette.line : Palette.ink))
                .frame(maxWidth: .infinity)
                .frame(height: 58)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(mark == .right ? Palette.good : Palette.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(mark == .right ? Palette.good : (mark == .wrong ? Palette.faint : Palette.ink), lineWidth: 2)
                )
        }
        .buttonStyle(.plain)
        .disabled(mark != .open)
    }
}

/// A letter to trace with a finger, one stroke after another. Forgiving: the finger only has to pass
/// near the line, and "Show me" draws the stroke for anyone who cannot trace.
struct TracePad: View {
    let strokes: [[Pt]]
    /// The strokes to trace, in order. All others are already drawn.
    let order: [Int]
    var ink: Color = Palette.ink
    var bed: Color = Palette.faint
    /// Strokes of `order` already drawn when the pad appears. Used by the screenshot mode.
    var startAt = 0
    var onDone: () -> Void

    @State private var step = 0
    @State private var progress = 0
    @State private var finished = false

    private var done: Set<Int> {
        Set(strokes.indices).subtracting(order).union(order.prefix(step))
    }

    private var samples: [Pt] {
        guard step < order.count, order[step] < strokes.count else { return [] }
        return Glyph.samples(strokes[order[step]])
    }

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                let side = min(geo.size.width, geo.size.height)
                GlyphCanvas(strokes: strokes,
                            done: done,
                            active: step < order.count ? order[step] : nil,
                            activeProgress: samples.isEmpty ? 0 : Double(progress) / Double(samples.count),
                            ink: ink, bed: bed, guide: ink)
                    .frame(width: side, height: side)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in move(to: value.location, side: side) }
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .aspectRatio(1, contentMode: .fit)
            .accessibilityElement()
            .accessibilityLabel(L.t("Tracing area. Stroke \(min(step + 1, order.count)) of \(order.count).",
                                    "Zona de trazo. Trazo \(min(step + 1, order.count)) de \(order.count)."))

            Button(L.t("Show me", "Muéstrame")) { completeStroke() }
                .font(Face.ui(15))
                .foregroundStyle(ink)
                .frame(minHeight: 44)
                .opacity(finished ? 0 : 1)
                .disabled(finished)
        }
        .onAppear {
            if step == 0 && startAt > 0 { step = min(startAt, max(order.count - 1, 0)) }
        }
    }

    private func move(to location: CGPoint, side: CGFloat) {
        guard step < order.count, side > 0 else { return }
        let points = samples
        let point = Pt(x: Double(location.x / side) * 100, y: Double(location.y / side) * 100)
        let next = Glyph.advance(progress, along: points, to: point)
        if next != progress { progress = next }
        if progress >= points.count { completeStroke() }
    }

    private func completeStroke() {
        guard step < order.count else { return }
        Haptic.tap()
        step += 1
        progress = 0
        if step >= order.count && !finished {
            finished = true
            Haptic.good()
            onDone()
        }
    }
}

/// The bottom button of a step. It appears only once the step is done.
struct NextButton: View {
    var title: String = L.t("Next", "Siguiente")
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(PrimaryButtonStyle())
            .opacity(enabled ? 1 : 0.3)
            .disabled(!enabled)
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
    }
}
