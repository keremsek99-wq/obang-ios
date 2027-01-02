import Foundation

/// A text of the course, held as its English form. The English text is also the key under which every other
/// language's table has its translation (see `Catalog`).
public struct Line: Hashable, Sendable {
    /// Interface text and letter notes, or the short meaning of a practice word. The two are kept in
    /// separate tables, because one English word can need two translations.
    public enum Kind: Hashable, Sendable {
        case text
        case word
    }

    public let key: String
    public let kind: Kind

    public init(_ key: String, kind: Kind = .text) {
        self.key = key
        self.kind = kind
    }

    public func text(in lang: Lang) -> String {
        Catalog.text(key, in: lang, kind: kind)
    }
}

/// The five consonant families, each grown from one root shape, plus the vowels.
/// The app colours a letter by its family.
public enum Family: String, Codable, CaseIterable, Sendable {
    case g, n, m, s, ng, vowel
}

public struct Jamo: Hashable, Sendable, Identifiable {
    public let char: Character
    public let family: Family
    /// The teaching romanization shown under a tile.
    public let roman: String
    /// The letter this one grows from. Nil for the five roots and the basic vowels.
    public let parent: Character?

    public var id: String { String(char) }
    public var isVowel: Bool { family == .vowel }
    public var isRoot: Bool { !isVowel && parent == nil }
}

/// The 40 letters: 19 consonants in five families and 21 vowels.
public enum Hangul {
    /// Consonants as the map shows them: one column per family, root on top.
    public static let columns: [[Character]] = [
        Array("ㄱㅋㄲ"),
        Array("ㄴㄷㅌㄸㄹ"),
        Array("ㅁㅂㅍㅃ"),
        Array("ㅅㅈㅊㅆㅉ"),
        Array("ㅇㅎ")
    ]

    public static let roots: [Character] = Array("ㄱㄴㅁㅅㅇ")

    /// Vowels in map order: basic, then the ones built from two.
    public static let vowelOrder: [Character] = Array("ㅏㅑㅓㅕㅗㅛㅜㅠㅡㅣㅐㅒㅔㅖㅘㅙㅚㅝㅞㅟㅢ")

    public static let all: [Jamo] = makeAll()

    private static let byChar: [Character: Jamo] = {
        var map: [Character: Jamo] = [:]
        for jamo in all { map[jamo.char] = jamo }
        return map
    }()

    public static func jamo(_ char: Character) -> Jamo? { byChar[char] }

    public static var consonants: [Jamo] { all.filter { !$0.isVowel } }
    public static var vowels: [Jamo] { all.filter(\.isVowel) }

    private static func makeAll() -> [Jamo] {
        var list: [Jamo] = []
        func add(_ char: Character, _ family: Family, _ roman: String, _ parent: Character? = nil) {
            list.append(Jamo(char: char, family: family, roman: roman, parent: parent))
        }
        add("ㄱ", .g, "g")
        add("ㅋ", .g, "k", "ㄱ")
        add("ㄲ", .g, "kk", "ㄱ")
        add("ㄴ", .n, "n")
        add("ㄷ", .n, "d", "ㄴ")
        add("ㅌ", .n, "t", "ㄷ")
        add("ㄸ", .n, "tt", "ㄷ")
        add("ㄹ", .n, "r", "ㄴ")
        add("ㅁ", .m, "m")
        add("ㅂ", .m, "b", "ㅁ")
        add("ㅍ", .m, "p", "ㅂ")
        add("ㅃ", .m, "pp", "ㅂ")
        add("ㅅ", .s, "s")
        add("ㅈ", .s, "j", "ㅅ")
        add("ㅊ", .s, "ch", "ㅈ")
        add("ㅆ", .s, "ss", "ㅅ")
        add("ㅉ", .s, "jj", "ㅈ")
        add("ㅇ", .ng, "ng")
        add("ㅎ", .ng, "h", "ㅇ")
        add("ㅏ", .vowel, "a")
        add("ㅑ", .vowel, "ya", "ㅏ")
        add("ㅓ", .vowel, "eo")
        add("ㅕ", .vowel, "yeo", "ㅓ")
        add("ㅗ", .vowel, "o")
        add("ㅛ", .vowel, "yo", "ㅗ")
        add("ㅜ", .vowel, "u")
        add("ㅠ", .vowel, "yu", "ㅜ")
        add("ㅡ", .vowel, "eu")
        add("ㅣ", .vowel, "i")
        add("ㅐ", .vowel, "ae", "ㅏ")
        add("ㅒ", .vowel, "yae", "ㅑ")
        add("ㅔ", .vowel, "e", "ㅓ")
        add("ㅖ", .vowel, "ye", "ㅕ")
        add("ㅘ", .vowel, "wa", "ㅗ")
        add("ㅙ", .vowel, "wae", "ㅗ")
        add("ㅚ", .vowel, "oe", "ㅗ")
        add("ㅝ", .vowel, "wo", "ㅜ")
        add("ㅞ", .vowel, "we", "ㅜ")
        add("ㅟ", .vowel, "wi", "ㅜ")
        add("ㅢ", .vowel, "ui", "ㅡ")
        return list
    }

    /// What a learner hears for a letter on its own: a consonant with ㅏ, a vowel with the silent ㅇ.
    public static func spoken(_ char: Character) -> String {
        guard let jamo = jamo(char) else { return String(char) }
        let parts = jamo.isVowel
            ? Syllable.Parts(initial: "ㅇ", medial: char)
            : Syllable.Parts(initial: char, medial: "ㅏ")
        return Syllable.compose(parts).map { String($0) } ?? String(char)
    }

    /// The romanization of `spoken`, for the label on a play button.
    public static func spokenRoman(_ char: Character) -> String {
        guard let jamo = jamo(char) else { return "" }
        if jamo.isVowel { return jamo.roman }
        return (char == "ㅇ" ? "" : jamo.roman) + "a"
    }

    /// One line about a letter, shown when the learner first meets it.
    public static func note(_ char: Character) -> Line {
        notes[char] ?? Line("")
    }

    private static let notes: [Character: Line] = makeNotes()

    private static func makeNotes() -> [Character: Line] {
        var n: [Character: Line] = [:]
        n["ㄱ"] = Line("Sounds like g. The shape is the back of the tongue, raised.")
        n["ㅋ"] = Line("k: ㄱ with a puff of air.")
        n["ㄲ"] = Line("Write ㄱ twice and say it tight: kk.")
        n["ㄴ"] = Line("Sounds like n. The tip of the tongue touching the gums.")
        n["ㄷ"] = Line("d: ㄴ with a lid.")
        n["ㅌ"] = Line("t: ㄷ with a puff of air.")
        n["ㄸ"] = Line("Write ㄷ twice and say it tight: tt.")
        n["ㄹ"] = Line("Between r and l. The tongue flicks once.")
        n["ㅁ"] = Line("Sounds like m. A closed mouth.")
        n["ㅂ"] = Line("b: ㅁ with its sides raised. The lips pop open.")
        n["ㅍ"] = Line("p, with a puff of air. It belongs to the ㅁ family.")
        n["ㅃ"] = Line("Write ㅂ twice and say it tight: pp.")
        n["ㅅ"] = Line("Sounds like s. The shape of a tooth.")
        n["ㅈ"] = Line("j: ㅅ with a line on top.")
        n["ㅊ"] = Line("ch: ㅈ with a puff of air.")
        n["ㅆ"] = Line("Write ㅅ twice and say it tight: ss.")
        n["ㅉ"] = Line("Write ㅈ twice and say it tight: jj.")
        n["ㅇ"] = Line("Silent at the start of a block: it holds the seat for the vowel.")
        n["ㅎ"] = Line("h: ㅇ with a hat. Air from the throat.")
        n["ㅏ"] = Line("a, as in father. A tall vowel: it stands to the right.")
        n["ㅑ"] = Line("ya: ㅏ with one more stroke.")
        n["ㅓ"] = Line("eo, like the o in son. Tall: it stands to the right.")
        n["ㅕ"] = Line("yeo: ㅓ with one more stroke.")
        n["ㅗ"] = Line("o, as in go. A flat vowel: it sits below.")
        n["ㅛ"] = Line("yo: ㅗ with one more stroke.")
        n["ㅜ"] = Line("u, like oo in moon. Flat: it sits below.")
        n["ㅠ"] = Line("yu: ㅜ with one more stroke.")
        n["ㅡ"] = Line("eu: say oo without rounding your lips. Flat: it sits below.")
        n["ㅣ"] = Line("i, like ee in see. Tall: it stands to the right.")
        n["ㅐ"] = Line("ae, like e in bed. It is ㅏ and ㅣ together.")
        n["ㅒ"] = Line("yae: ㅑ and ㅣ together.")
        n["ㅔ"] = Line("e, like e in bed. It is ㅓ and ㅣ together. Today it sounds like ㅐ.")
        n["ㅖ"] = Line("ye: ㅕ and ㅣ together.")
        n["ㅘ"] = Line("wa: ㅗ and ㅏ, said as one.")
        n["ㅙ"] = Line("wae: ㅗ and ㅐ, said as one.")
        n["ㅚ"] = Line("oe: ㅗ and ㅣ. It sounds like we.")
        n["ㅝ"] = Line("wo: ㅜ and ㅓ, said as one.")
        n["ㅞ"] = Line("we: ㅜ and ㅔ, said as one.")
        n["ㅟ"] = Line("wi: ㅜ and ㅣ, said as one.")
        n["ㅢ"] = Line("ui: ㅡ and ㅣ, said as one.")
        return n
    }
}
