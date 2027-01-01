import SwiftUI
import ObangKit

// MARK: Meet

/// First look at a letter: the shape, where it comes from, and its sound.
struct MeetStepView: View {
    let char: Character
    let onNext: () -> Void

    private var jamo: Jamo? { Hangul.jamo(char) }
    private var family: Family { jamo?.family ?? .vowel }

    var body: some View {
        VStack(spacing: 0) {
            StepPanel(family: family) {
                Text(L.t("NEW LETTER", "LETRA NUEVA"))
                    .font(Face.ui(12))
                    .tracking(1.4)
                    .foregroundStyle(PanelColors.text(family).opacity(0.8))
                HStack(alignment: .center, spacing: 14) {
                    if let parent = jamo?.parent {
                        Text(String(parent))
                            .font(Face.korean(54))
                            .foregroundStyle(PanelColors.text(family).opacity(0.55))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(PanelColors.text(family).opacity(0.55))
                            .accessibilityHidden(true)
                    }
                    GlyphCanvas(strokes: Glyph.strokes(char),
                                done: Set(Glyph.strokes(char).indices),
                                active: nil,
                                ink: PanelColors.text(family))
                        .frame(width: 170, height: 170)
                        .accessibilityLabel(String(char))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 230)
                Text(jamo?.roman ?? "")
                    .font(Face.ui(34))
                    .foregroundStyle(PanelColors.text(family))
            }

            VStack(spacing: 16) {
                MascotLine(mouth: .calm, text: L.t(Hangul.note(char)))
                SpeakButton(text: Hangul.spoken(char), label: Hangul.spokenRoman(char),
                            background: Palette.tint(family), foreground: Palette.ink)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)

            Spacer(minLength: 12)
            NextButton(title: L.t("Got it", "Entendido"), enabled: true, action: onNext)
        }
    }
}

// MARK: Derive

/// One letter grows into the next: the learner traces the added strokes.
struct DeriveStepView: View {
    let derivation: Derivation
    let onNext: () -> Void

    @State private var traced = false

    private var family: Family { Hangul.jamo(derivation.to)?.family ?? .vowel }

    var body: some View {
        VStack(spacing: 0) {
            StepPanel(family: family) {
                Text(derivation.added.count == 1
                     ? L.t("Add one stroke.", "Añade un trazo.")
                     : L.t("Add two strokes.", "Añade dos trazos."))
                    .font(Face.ui(36))
                    .foregroundStyle(PanelColors.text(family))
                Text(L.t("Trace the dashed line.", "Sigue la línea punteada."))
                    .font(Face.ui(17, weight: 500))
                    .foregroundStyle(PanelColors.text(family).opacity(0.85))
                    .padding(.top, 6)
                TracePad(strokes: Glyph.strokes(derivation.to),
                         order: derivation.added,
                         ink: PanelColors.text(family),
                         bed: PanelColors.bed(family),
                         onDone: { withAnimation { traced = true } })
                    .frame(maxWidth: 250)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
            }

            VStack(spacing: 16) {
                MascotLine(mouth: traced ? .wow : .calm, text: L.t(derivation.rule))
                HStack(spacing: 10) {
                    SpeakButton(text: Hangul.spoken(derivation.from), label: Hangul.spokenRoman(derivation.from),
                                background: Palette.tint(family), foreground: Palette.ink)
                    SpeakButton(text: Hangul.spoken(derivation.to), label: Hangul.spokenRoman(derivation.to),
                                background: PanelColors.background(family), foreground: PanelColors.text(family))
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .opacity(traced ? 1 : 0.25)

            Spacer(minLength: 8)
            NextButton(enabled: traced, action: onNext)
        }
    }
}

// MARK: Write

/// A whole letter, traced in stroke order.
struct WriteStepView: View {
    let char: Character
    let onNext: () -> Void
    /// Strokes already drawn when the step appears. Used by the screenshot mode.
    var startAt = 0

    @State private var traced = false

    private var family: Family { Hangul.jamo(char)?.family ?? .vowel }
    private var strokes: [[Pt]] { Glyph.strokes(char) }

    var body: some View {
        VStack(spacing: 0) {
            StepPanel(family: family) {
                Text(strokes.count == 1
                     ? L.t("One stroke.", "Un trazo.")
                     : L.t("\(strokes.count) strokes.", "\(strokes.count) trazos."))
                    .font(Face.ui(36))
                    .foregroundStyle(PanelColors.text(family))
                Text(L.t("Trace each one, in order.", "Traza cada uno, en orden."))
                    .font(Face.ui(17, weight: 500))
                    .foregroundStyle(PanelColors.text(family).opacity(0.85))
                    .padding(.top, 6)
                TracePad(strokes: strokes,
                         order: Array(strokes.indices),
                         ink: PanelColors.text(family),
                         bed: PanelColors.bed(family),
                         startAt: startAt,
                         onDone: { withAnimation { traced = true } })
                    .frame(maxWidth: 250)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
            }

            VStack(spacing: 16) {
                MascotLine(mouth: traced ? .happy : .calm,
                           text: L.t("Left to right, top to bottom.", "De izquierda a derecha, de arriba abajo."))
                SpeakButton(text: Hangul.spoken(char), label: Hangul.spokenRoman(char),
                            background: Palette.tint(family), foreground: Palette.ink)
            }
            .padding(.horizontal, 24)
            .padding(.top, 18)

            Spacer(minLength: 8)
            NextButton(enabled: traced, action: onNext)
        }
    }
}

// MARK: Build

/// The block builder: letters go into their seats, one block at a time. The vowel's shape picks its side.
struct BuildStepView: View {
    struct TrayTile: Identifiable, Equatable {
        let id: Int
        let char: Character
        var used = false
    }

    let word: Word
    let onNext: () -> Void
    /// Letters already in their seats when the step appears. Used by the screenshot mode.
    var startPlaced = 0

    @EnvironmentObject private var speaker: Speaker
    @State private var tray: [TrayTile] = []
    @State private var placed = 0
    @State private var wrongID: Int?
    @State private var shakes = 0

    private var blocks: [Syllable.Parts] { word.blocks }
    private var letters: [Character] { blocks.flatMap(\.letters) }
    private var done: Bool { !letters.isEmpty && placed >= letters.count }

    private var slotSize: CGFloat {
        switch blocks.count {
        case 1: return 72
        case 2: return 62
        default: return 40
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L.t("BUILD THE WORD", "FORMA LA PALABRA"))
                        .font(Face.ui(12))
                        .tracking(1.4)
                        .foregroundStyle(Palette.gray)
                    Text(L.t(word.meaning))
                        .font(Face.ui(34))
                        .foregroundStyle(Palette.ink)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                }
                Spacer()
                if speaker.available {
                    Button {
                        speaker.say(word.hangul)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Palette.ink)
                            .frame(width: 48, height: 48)
                            .overlay(Circle().strokeBorder(Palette.ink, lineWidth: 2))
                    }
                    .accessibilityLabel(L.t("Play the word", "Reproducir la palabra"))
                }
            }
            .padding(.top, 18)

            HStack(spacing: 8) {
                ForEach(Array(blocks.enumerated()), id: \.offset) { index, block in
                    blockView(block, offset: offset(of: index))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 24)
            .dropDestination(for: String.self) { items, _ in
                guard let first = items.first?.first else { return false }
                return place(first)
            }

            Text(done
                 ? "\(word.hangul) = \(L.t(word.meaning))"
                 : L.t("The vowel's shape picks its side.", "La forma de la vocal elige su lado."))
                .font(Face.ui(20))
                .foregroundStyle(Palette.ink)
                .padding(.top, 24)
            Text(done
                 ? word.roman
                 : L.t("Tall vowels stand to the right. Flat vowels sit below.",
                       "Las vocales altas van a la derecha. Las planas, debajo."))
                .font(Face.ui(15, weight: 500))
                .foregroundStyle(Palette.gray)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)

            Spacer(minLength: 12)

            Text(L.t("TAP OR DRAG A LETTER", "TOCA O ARRASTRA UNA LETRA"))
                .font(Face.ui(12))
                .tracking(1.4)
                .foregroundStyle(Palette.gray)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 50, maximum: 50), spacing: 8)], spacing: 8) {
                ForEach(tray) { tile in
                    Button {
                        _ = place(tile.char, preferring: tile.id)
                    } label: {
                        JamoTile(char: tile.char, look: .learned, size: 50)
                    }
                    .buttonStyle(.plain)
                    .opacity(tile.used ? 0.15 : 1)
                    .disabled(tile.used || done)
                    .shake(wrongID == tile.id ? shakes : 0)
                    .draggable(String(tile.char))
                    .accessibilityLabel(String(tile.char))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 10)
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 24)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            NextButton(enabled: done, action: onNext)
        }
        .onAppear {
            guard tray.isEmpty else { return }
            tray = makeTray()
            for index in 0..<min(startPlaced, max(letters.count - 1, 0)) {
                if let match = tray.firstIndex(where: { !$0.used && $0.char == letters[index] }) { tray[match].used = true }
                placed = index + 1
            }
        }
    }

    private func offset(of block: Int) -> Int {
        blocks.prefix(block).reduce(0) { $0 + $1.letters.count }
    }

    private func makeTray() -> [TrayTile] {
        var chars = letters
        // One or two letters that do not belong, so the choice is a real one.
        let extras = Array("ㅁㅗㄴㅣㅅㅏ").filter { !letters.contains($0) }
        chars.append(contentsOf: extras.prefix(letters.count >= 5 ? 1 : 2))
        return chars.shuffled().enumerated().map { TrayTile(id: $0.offset, char: $0.element) }
    }

    /// Puts a letter into the next empty seat if it is the right one.
    private func place(_ char: Character, preferring id: Int? = nil) -> Bool {
        guard !done, placed < letters.count else { return false }
        let wanted = letters[placed]
        guard char == wanted else {
            wrongID = id ?? tray.first(where: { !$0.used && $0.char == char })?.id
            withAnimation(.linear(duration: 0.35)) { shakes += 1 }
            Haptic.miss()
            return false
        }
        let match = tray.firstIndex(where: { $0.id == id && !$0.used })
            ?? tray.firstIndex(where: { !$0.used && $0.char == char })
        if let match { tray[match].used = true }
        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) { placed += 1 }
        Haptic.tap()
        if placed >= letters.count {
            Haptic.good()
            speaker.say(word.hangul)
        }
        return true
    }

    @ViewBuilder private func seat(_ char: Character, at position: Int) -> some View {
        if position < placed {
            JamoTile(char: char, look: .learned, size: slotSize)
        } else {
            RoundedRectangle(cornerRadius: slotSize * 0.27, style: .continuous)
                .strokeBorder(position == placed ? Palette.ink : Palette.line,
                              style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                .frame(width: slotSize, height: slotSize)
        }
    }

    private func blockView(_ block: Syllable.Parts, offset: Int) -> some View {
        let stacked = Syllable.layout(for: block.medial) == .stacked
        return VStack(spacing: 6) {
            if stacked {
                seat(block.initial, at: offset)
                seat(block.medial, at: offset + 1)
            } else {
                HStack(spacing: 6) {
                    seat(block.initial, at: offset)
                    seat(block.medial, at: offset + 1)
                }
            }
            if let batchim = block.batchim {
                seat(batchim, at: offset + 2)
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Palette.white))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Palette.ink, lineWidth: 2))
    }
}

// MARK: Read

/// Read a word and pick how it sounds. A wrong pick is ruled out and the learner tries again.
struct ReadStepView: View {
    let word: Word
    let options: [String]
    let onNext: () -> Void

    @EnvironmentObject private var speaker: Speaker
    @State private var order: [String] = []
    @State private var ruledOut: Set<String> = []
    @State private var solved = false

    private var wordSize: CGFloat {
        switch word.hangul.count {
        case 0...2: return 104
        case 3: return 84
        case 4: return 68
        default: return 56
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(L.t("READ IT", "LÉELA"))
                .font(Face.ui(12))
                .tracking(1.4)
                .foregroundStyle(Palette.gray)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 18)

            Text(word.hangul)
                .font(Face.korean(wordSize, weight: .black))
                .foregroundStyle(Palette.ink)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 170)

            Text(solved ? "= \(L.t(word.meaning))" : L.t("How does it sound?", "¿Cómo suena?"))
                .font(Face.ui(22))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 10) {
                ForEach(order, id: \.self) { option in
                    OptionButton(title: option, mark: mark(option)) { pick(option) }
                }
            }
            .padding(.top, 16)

            if solved && speaker.available {
                Button {
                    speaker.say(word.hangul)
                } label: {
                    Label(L.t("Hear it", "Escúchala"), systemImage: "play.fill")
                        .font(Face.ui(16))
                        .foregroundStyle(Palette.ink)
                        .frame(minHeight: 44)
                }
                .padding(.top, 8)
            }

            Spacer(minLength: 12)
        }
        .padding(.horizontal, 24)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            NextButton(enabled: solved, action: onNext)
        }
        .onAppear {
            if order.isEmpty { order = options.shuffled() }
        }
    }

    private func mark(_ option: String) -> OptionButton.Mark {
        if solved { return option == word.roman ? .right : .wrong }
        return ruledOut.contains(option) ? .wrong : .open
    }

    private func pick(_ option: String) {
        if option == word.roman {
            withAnimation { solved = true }
            Haptic.good()
            speaker.say(word.hangul)
        } else {
            _ = withAnimation { ruledOut.insert(option) }
            Haptic.miss()
        }
    }
}

// MARK: Recall

/// A letter low on ink comes back: the learner names its sound. The first answer is the one that counts.
struct RecallStepView: View {
    let char: Character
    let onResult: (Bool) -> Void
    let onNext: () -> Void

    @State private var order: [String] = []
    @State private var answered = false
    @State private var wasRight = false

    private var family: Family { Hangul.jamo(char)?.family ?? .vowel }
    private var answer: String { Course.soundLabel(char) }

    var body: some View {
        VStack(spacing: 0) {
            MascotLine(mouth: .flat, text: L.t("Low on ink. Which sound is it?", "Poca tinta. ¿Qué sonido es?"))
                .padding(.top, 18)

            JamoTile(char: char, look: .learned, size: 150)
                .frame(maxWidth: .infinity)
                .padding(.top, 26)

            VStack(spacing: 10) {
                ForEach(order, id: \.self) { option in
                    OptionButton(title: option, mark: mark(option)) { pick(option) }
                }
            }
            .padding(.top, 26)

            if answered {
                Text(wasRight ? L.t("Topped up.", "Recargada.") : L.t(Hangul.note(char)))
                    .font(Face.ui(16, weight: 500))
                    .foregroundStyle(Palette.gray)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 12)
            }

            Spacer(minLength: 12)
        }
        .padding(.horizontal, 24)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            NextButton(enabled: answered, action: onNext)
        }
        .onAppear {
            if order.isEmpty { order = Course.soundOptions(for: char).shuffled() }
        }
    }

    private func mark(_ option: String) -> OptionButton.Mark {
        guard answered else { return .open }
        return option == answer ? .right : .wrong
    }

    private func pick(_ option: String) {
        guard !answered else { return }
        wasRight = option == answer
        withAnimation { answered = true }
        if wasRight { Haptic.good() } else { Haptic.miss() }
        onResult(wasRight)
    }
}

// MARK: Info

struct InfoStepView: View {
    let card: InfoCard
    let onNext: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MascotView(mouth: .wow, size: 96)
                .padding(.top, 24)
            Text(L.t(card.title))
                .font(Face.ui(40))
                .foregroundStyle(Palette.ink)
                .padding(.top, 16)
            Text(L.t(card.body))
                .font(Face.ui(18, weight: 500))
                .foregroundStyle(Palette.gray)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)
            Text(card.example)
                .font(Face.korean(120, weight: .black))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
            Spacer(minLength: 12)
        }
        .padding(.horizontal, 24)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            NextButton(enabled: true, action: onNext)
        }
    }
}
