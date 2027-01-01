import Foundation

/// Hangul syllable blocks: building one from its letters and taking one apart.
/// Letters are always the compatibility jamo (ㄱ, ㅏ, …), the forms a learner sees on a tile.
public enum Syllable {
    public static let initials: [Character] = Array("ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ")
    public static let medials: [Character] = Array("ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ")
    /// Final consonants. `finals[i]` is number i + 1 in the Unicode table; 0 there means none.
    public static let finals: [Character] = Array("ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ")

    public struct Parts: Hashable, Sendable {
        public let initial: Character
        public let medial: Character
        public let batchim: Character?

        public init(initial: Character, medial: Character, batchim: Character? = nil) {
            self.initial = initial
            self.medial = medial
            self.batchim = batchim
        }

        /// The letters in the order a learner places them.
        public var letters: [Character] {
            var all = [initial, medial]
            if let batchim { all.append(batchim) }
            return all
        }
    }

    /// How a block is laid out. The vowel's shape decides.
    public enum Layout: Sendable { case sideBySide, stacked }

    public static func compose(_ parts: Parts) -> Character? {
        guard let l = initials.firstIndex(of: parts.initial),
              let v = medials.firstIndex(of: parts.medial) else { return nil }
        var t = 0
        if let batchim = parts.batchim {
            guard let index = finals.firstIndex(of: batchim) else { return nil }
            t = index + 1
        }
        guard let scalar = Unicode.Scalar(UInt32(0xAC00 + (l * 21 + v) * 28 + t)) else { return nil }
        return Character(scalar)
    }

    public static func decompose(_ block: Character) -> Parts? {
        let scalars = block.unicodeScalars
        guard scalars.count == 1, let scalar = scalars.first,
              scalar.value >= 0xAC00, scalar.value <= 0xD7A3 else { return nil }
        let offset = Int(scalar.value) - 0xAC00
        let t = offset % 28
        let v = (offset / 28) % 21
        let l = offset / (28 * 21)
        return Parts(initial: initials[l], medial: medials[v], batchim: t == 0 ? nil : finals[t - 1])
    }

    public static func isBlock(_ c: Character) -> Bool { decompose(c) != nil }

    /// The blocks of a word. Anything that is not a Hangul block is skipped.
    public static func blocks(of word: String) -> [Parts] {
        word.compactMap(decompose)
    }

    /// Tall vowels stand to the right of the consonant; flat vowels sit below it.
    /// Vowels made of a flat and a tall part wrap around; the builder shows them side by side.
    public static func layout(for medial: Character) -> Layout {
        "ㅗㅛㅜㅠㅡ".contains(medial) ? .stacked : .sideBySide
    }

    /// Every single letter used in a word, in order of first use. Double final consonants are left out.
    public static func letters(in word: String) -> [Character] {
        var seen: [Character] = []
        for parts in blocks(of: word) {
            for letter in parts.letters where Hangul.jamo(letter) != nil && !seen.contains(letter) {
                seen.append(letter)
            }
        }
        return seen
    }

    private static let finalSounds: [Character: String] = [
        "ㄱ": "k", "ㄲ": "k", "ㅋ": "k", "ㄴ": "n", "ㄷ": "t", "ㅅ": "t", "ㅆ": "t", "ㅈ": "t", "ㅊ": "t",
        "ㅌ": "t", "ㅎ": "t", "ㄹ": "l", "ㅁ": "m", "ㅂ": "p", "ㅍ": "p", "ㅇ": "ng"
    ]

    /// A plain teaching romanization of one block, letter by letter. Sound changes between blocks are not applied.
    public static func roman(of block: Character) -> String {
        guard let parts = decompose(block) else { return String(block) }
        let initial = parts.initial == "ㅇ" ? "" : (Hangul.jamo(parts.initial)?.roman ?? "")
        let medial = Hangul.jamo(parts.medial)?.roman ?? ""
        let tail = parts.batchim.flatMap { finalSounds[$0] } ?? ""
        return initial + medial + tail
    }
}
