import Foundation

/// A text in the two interface languages.
public struct Line: Hashable, Sendable {
    public let en: String
    public let es: String

    public init(_ en: String, _ es: String) {
        self.en = en
        self.es = es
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
        notes[char] ?? Line("", "")
    }

    private static let notes: [Character: Line] = makeNotes()

    private static func makeNotes() -> [Character: Line] {
        var n: [Character: Line] = [:]
        n["ㄱ"] = Line("Sounds like g. The shape is the back of the tongue, raised.",
                       "Suena como g. La forma es la parte de atrás de la lengua, levantada.")
        n["ㅋ"] = Line("k: ㄱ with a puff of air.", "k: ㄱ con un soplo de aire.")
        n["ㄲ"] = Line("Write ㄱ twice and say it tight: kk.", "Escribe ㄱ dos veces y dila tensa: kk.")
        n["ㄴ"] = Line("Sounds like n. The tip of the tongue touching the gums.",
                       "Suena como n. La punta de la lengua toca las encías.")
        n["ㄷ"] = Line("d: ㄴ with a lid.", "d: ㄴ con una tapa.")
        n["ㅌ"] = Line("t: ㄷ with a puff of air.", "t: ㄷ con un soplo de aire.")
        n["ㄸ"] = Line("Write ㄷ twice and say it tight: tt.", "Escribe ㄷ dos veces y dila tensa: tt.")
        n["ㄹ"] = Line("Between r and l. The tongue flicks once.", "Entre r y l. La lengua da un solo toque.")
        n["ㅁ"] = Line("Sounds like m. A closed mouth.", "Suena como m. Una boca cerrada.")
        n["ㅂ"] = Line("b: ㅁ with its sides raised. The lips pop open.",
                       "b: ㅁ con los lados levantados. Los labios se abren de golpe.")
        n["ㅍ"] = Line("p, with a puff of air. It belongs to the ㅁ family.",
                       "p, con un soplo de aire. Es de la familia de ㅁ.")
        n["ㅃ"] = Line("Write ㅂ twice and say it tight: pp.", "Escribe ㅂ dos veces y dila tensa: pp.")
        n["ㅅ"] = Line("Sounds like s. The shape of a tooth.", "Suena como s. La forma de un diente.")
        n["ㅈ"] = Line("j: ㅅ with a line on top.", "j: ㅅ con una línea encima.")
        n["ㅊ"] = Line("ch: ㅈ with a puff of air.", "ch: ㅈ con un soplo de aire.")
        n["ㅆ"] = Line("Write ㅅ twice and say it tight: ss.", "Escribe ㅅ dos veces y dila tensa: ss.")
        n["ㅉ"] = Line("Write ㅈ twice and say it tight: jj.", "Escribe ㅈ dos veces y dila tensa: jj.")
        n["ㅇ"] = Line("Silent at the start of a block: it holds the seat for the vowel.",
                       "Muda al inicio de un bloque: le guarda el sitio a la vocal.")
        n["ㅎ"] = Line("h: ㅇ with a hat. Air from the throat.", "h: ㅇ con sombrero. Aire desde la garganta.")
        n["ㅏ"] = Line("a, as in father. A tall vowel: it stands to the right.",
                       "a, como en casa. Vocal alta: va a la derecha.")
        n["ㅑ"] = Line("ya: ㅏ with one more stroke.", "ya: ㅏ con un trazo más.")
        n["ㅓ"] = Line("eo, like the o in son. Tall: it stands to the right.",
                       "eo, una o abierta. Alta: va a la derecha.")
        n["ㅕ"] = Line("yeo: ㅓ with one more stroke.", "yeo: ㅓ con un trazo más.")
        n["ㅗ"] = Line("o, as in go. A flat vowel: it sits below.", "o, como en ojo. Vocal plana: va debajo.")
        n["ㅛ"] = Line("yo: ㅗ with one more stroke.", "yo: ㅗ con un trazo más.")
        n["ㅜ"] = Line("u, like oo in moon. Flat: it sits below.", "u, como en luna. Plana: va debajo.")
        n["ㅠ"] = Line("yu: ㅜ with one more stroke.", "yu: ㅜ con un trazo más.")
        n["ㅡ"] = Line("eu: say oo without rounding your lips. Flat: it sits below.",
                       "eu: di u sin redondear los labios. Plana: va debajo.")
        n["ㅣ"] = Line("i, like ee in see. Tall: it stands to the right.", "i, como en sí. Alta: va a la derecha.")
        n["ㅐ"] = Line("ae, like e in bed. It is ㅏ and ㅣ together.", "ae, una e abierta. Es ㅏ y ㅣ juntas.")
        n["ㅒ"] = Line("yae: ㅑ and ㅣ together.", "yae: ㅑ y ㅣ juntas.")
        n["ㅔ"] = Line("e, like e in bed. It is ㅓ and ㅣ together. Today it sounds like ㅐ.",
                       "e, como en mesa. Es ㅓ y ㅣ juntas. Hoy suena igual que ㅐ.")
        n["ㅖ"] = Line("ye: ㅕ and ㅣ together.", "ye: ㅕ y ㅣ juntas.")
        n["ㅘ"] = Line("wa: ㅗ and ㅏ, said as one.", "wa: ㅗ y ㅏ, dichas de una vez.")
        n["ㅙ"] = Line("wae: ㅗ and ㅐ, said as one.", "wae: ㅗ y ㅐ, dichas de una vez.")
        n["ㅚ"] = Line("oe: ㅗ and ㅣ. It sounds like we.", "oe: ㅗ y ㅣ. Suena como we.")
        n["ㅝ"] = Line("wo: ㅜ and ㅓ, said as one.", "wo: ㅜ y ㅓ, dichas de una vez.")
        n["ㅞ"] = Line("we: ㅜ and ㅔ, said as one.", "we: ㅜ y ㅔ, dichas de una vez.")
        n["ㅟ"] = Line("wi: ㅜ and ㅣ, said as one.", "wi: ㅜ y ㅣ, dichas de una vez.")
        n["ㅢ"] = Line("ui: ㅡ and ㅣ, said as one.", "ui: ㅡ y ㅣ, dichas de una vez.")
        return n
    }
}
