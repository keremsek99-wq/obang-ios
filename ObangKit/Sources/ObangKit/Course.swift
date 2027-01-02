import Foundation

/// A word the learner builds or reads. The romanization is the plain, letter-by-letter one.
public struct Word: Hashable, Sendable {
    public let hangul: String
    public let meaning: Line

    public init(_ hangul: String, _ en: String, _ es: String) {
        self.hangul = hangul
        self.meaning = Line(en, es)
    }

    public var roman: String {
        hangul.map { Syllable.roman(of: $0) }.joined()
    }

    public var blocks: [Syllable.Parts] { Syllable.blocks(of: hangul) }
}

/// A letter that grows from another by added strokes. `added` indexes the new strokes in `Glyph.strokes(to)`.
public struct Derivation: Hashable, Sendable {
    public let from: Character
    public let to: Character
    public let added: [Int]
    public let rule: Line
}

public enum InfoCard: String, Hashable, Sendable {
    case batchim

    public var title: Line {
        switch self {
        case .batchim: return Line("The bottom seat", "El asiento de abajo")
        }
    }

    public var body: Line {
        switch self {
        case .batchim:
            return Line("A third letter can sit under a block and close the syllable: 하 + ㄴ = 한 (han). "
                        + "Down there only seven sounds are heard: k, n, t, l, m, p and ng.",
                        "Una tercera letra puede sentarse debajo del bloque y cerrar la sílaba: 하 + ㄴ = 한 (han). "
                        + "Ahí abajo solo se oyen siete sonidos: k, n, t, l, m, p y ng.")
        }
    }

    public var example: String {
        switch self {
        case .batchim: return "한"
        }
    }
}

public enum Step: Hashable, Sendable {
    /// First look at a letter: its shape, sound and where it comes from.
    case meet(Character)
    /// Trace the strokes that turn one letter into the next.
    case derive(Derivation)
    /// Put letters into syllable blocks to make a word.
    case build(Word)
    /// Read a word and pick how it sounds.
    case read(Word)
    /// Trace a whole letter in stroke order.
    case write(Character)
    /// A letter coming back for review: pick its sound.
    case recall(Character)
    case info(InfoCard)
}

public struct Lesson: Hashable, Sendable {
    public let day: Int
    public let title: Line
    public let newLetters: [Character]
    public let steps: [Step]

    public var words: [Word] {
        steps.compactMap { step in
            switch step {
            case .build(let word), .read(let word): return word
            default: return nil
            }
        }
    }
}

public struct ReadingPack: Hashable, Sendable, Identifiable {
    public let id: String
    public let title: Line
    public let words: [Word]
}

/// The 7-day path from the first stroke to reading words with final consonants.
public enum Course {
    /// Days 1 and 2 are free. From day 3 the one-time purchase is needed.
    public static let freeDays = 2
    public static let days = 7

    public static let derivations: [Derivation] = [
        Derivation(from: "ㄱ", to: "ㅋ", added: [1], rule: puff),
        Derivation(from: "ㄴ", to: "ㄷ", added: [0],
                   rule: Line("A lid on ㄴ: n becomes d.", "Una tapa sobre ㄴ: la n se vuelve d.")),
        Derivation(from: "ㄷ", to: "ㅌ", added: [1], rule: puff),
        Derivation(from: "ㅅ", to: "ㅈ", added: [0],
                   rule: Line("A line on ㅅ: s becomes j.", "Una línea sobre ㅅ: la s se vuelve j.")),
        Derivation(from: "ㅈ", to: "ㅊ", added: [0], rule: puff),
        Derivation(from: "ㅇ", to: "ㅎ", added: [0, 1],
                   rule: Line("A hat on ㅇ: air from the throat, h.", "Un sombrero sobre ㅇ: aire de la garganta, h.")),
        Derivation(from: "ㅏ", to: "ㅑ", added: [2], rule: glide),
        Derivation(from: "ㅓ", to: "ㅕ", added: [1], rule: glide),
        Derivation(from: "ㅗ", to: "ㅛ", added: [1], rule: glide),
        Derivation(from: "ㅜ", to: "ㅠ", added: [2], rule: glide)
    ]

    private static let puff = Line("One more stroke = a puff of air.", "Un trazo más = un soplo de aire.")
    private static let glide = Line("One more stroke adds a y.", "Un trazo más añade una y.")

    public static func derivation(to char: Character) -> Derivation? {
        derivations.first { $0.to == char }
    }

    private static func grow(_ char: Character) -> Step {
        guard let derivation = derivation(to: char) else { return .meet(char) }
        return .derive(derivation)
    }

    public static let lessons: [Lesson] = makeLessons()

    private static func makeLessons() -> [Lesson] {
        var list: [Lesson] = []
        list.append(Lesson(day: 1, title: Line("One stroke", "Un trazo"),
               newLetters: Array("ㄱㅏㅋㅣㅓㅍ"),
               steps: [
                .meet("ㄱ"), .meet("ㅏ"),
                .build(Word("가", "go!", "¡ve!")),
                grow("ㅋ"),
                .meet("ㅣ"),
                .read(Word("키", "key", "llave")),
                .meet("ㅓ"), .meet("ㅍ"),
                .build(Word("커피", "coffee", "café")),
                .read(Word("파카", "parka", "parka"))
               ]))
        list.append(Lesson(day: 2, title: Line("Five shapes", "Cinco formas"),
               newLetters: Array("ㄴㅁㅗㅜㅅㅇㅡ"),
               steps: [
                .meet("ㄴ"), .meet("ㅁ"), .meet("ㅗ"), .meet("ㅜ"),
                .build(Word("나무", "tree", "árbol")),
                .meet("ㅅ"), .meet("ㅇ"),
                .build(Word("소파", "sofa", "sofá")),
                .meet("ㅡ"),
                .read(Word("스키", "ski", "esquí")),
                .read(Word("피아노", "piano", "piano")),
                .read(Word("마스크", "mask", "mascarilla"))
               ]))
        list.append(Lesson(day: 3, title: Line("Lids and puffs", "Tapas y soplos"),
               newLetters: Array("ㄷㅌㄹㅂ"),
               steps: [
                grow("ㄷ"), grow("ㅌ"),
                .build(Word("토마토", "tomato", "tomate")),
                .meet("ㄹ"),
                .read(Word("라디오", "radio", "radio")),
                .meet("ㅂ"),
                .build(Word("바나나", "banana", "banana")),
                .read(Word("버스", "bus", "autobús")),
                .write("ㅂ"),
                .read(Word("모터", "motor", "motor"))
               ]))
        list.append(Lesson(day: 4, title: Line("Hats and a y", "Sombreros y una y"),
               newLetters: Array("ㅈㅊㅎㅑㅛㅕㅠ"),
               steps: [
                grow("ㅈ"), grow("ㅊ"),
                .build(Word("피자", "pizza", "pizza")),
                .read(Word("치즈", "cheese", "queso")),
                grow("ㅎ"),
                .read(Word("하마", "hippo", "hipopótamo")),
                grow("ㅑ"), grow("ㅛ"),
                .read(Word("요가", "yoga", "yoga")),
                grow("ㅕ"), grow("ㅠ"),
                .read(Word("여기", "here", "aquí")),
                .read(Word("유머", "humor", "humor")),
                .build(Word("주스", "juice", "jugo")),
                .write("ㅎ")
               ]))
        list.append(Lesson(day: 5, title: Line("Doubles", "Dobles"),
               newLetters: Array("ㄲㅃㄸㅆㅉㅐㅔㅒㅖ"),
               steps: [
                .meet("ㄲ"),
                .read(Word("토끼", "rabbit", "conejo")),
                .meet("ㅃ"),
                .build(Word("아빠", "dad", "papá")),
                .meet("ㄸ"),
                .read(Word("또", "again", "otra vez")),
                .meet("ㅆ"), .meet("ㅉ"),
                .read(Word("쓰다", "to write", "escribir")),
                .meet("ㅐ"), .meet("ㅔ"),
                .build(Word("메뉴", "menu", "menú")),
                .read(Word("카메라", "camera", "cámara")),
                .read(Word("테니스", "tennis", "tenis")),
                .meet("ㅒ"), .meet("ㅖ"),
                .read(Word("얘기", "chat", "charla")),
                .read(Word("시계", "clock", "reloj")),
                .read(Word("찌개", "stew", "guiso")),
                .write("ㅔ")
               ]))
        list.append(Lesson(day: 6, title: Line("Two vowels, one seat", "Dos vocales, un asiento"),
               newLetters: Array("ㅘㅝㅟㅚㅙㅞㅢ"),
               steps: [
                .meet("ㅘ"),
                .build(Word("사과", "apple", "manzana")),
                .meet("ㅝ"),
                .read(Word("샤워", "shower", "ducha")),
                .meet("ㅟ"),
                .read(Word("귀", "ear", "oreja")),
                .meet("ㅚ"),
                .read(Word("회사", "company", "empresa")),
                .meet("ㅙ"),
                .read(Word("돼지", "pig", "cerdo")),
                .meet("ㅞ"),
                .read(Word("스웨터", "sweater", "suéter")),
                .meet("ㅢ"),
                .read(Word("의사", "doctor", "médico")),
                .read(Word("와이파이", "Wi-Fi", "wifi")),
                .write("ㅘ")
               ]))
        list.append(Lesson(day: 7, title: Line("The bottom seat", "El asiento de abajo"),
               newLetters: [],
               steps: [
                .info(.batchim),
                .build(Word("한글", "Hangul", "hangul")),
                .read(Word("김치", "kimchi", "kimchi")),
                .build(Word("컵", "cup", "taza")),
                .read(Word("서울", "Seoul", "Seúl")),
                .read(Word("한국", "Korea", "Corea")),
                .read(Word("밥", "rice", "arroz")),
                .read(Word("아이스크림", "ice cream", "helado"))
               ]))
        return list
    }

    public static func lesson(day: Int) -> Lesson? {
        lessons.first { $0.day == day }
    }

    public static func needsFull(day: Int) -> Bool { day > freeDays }

    /// The day a letter is taught.
    public static func day(of char: Character) -> Int? {
        lessons.first { $0.newLetters.contains(char) }?.day
    }

    public static let packs: [ReadingPack] = [
        ReadingPack(id: "signs", title: Line("Signs", "Letreros"), words: [
            Word("출구", "exit", "salida"),
            Word("입구", "entrance", "entrada"),
            Word("화장실", "restroom", "baño"),
            Word("약국", "pharmacy", "farmacia"),
            Word("은행", "bank", "banco"),
            Word("편의점", "convenience store", "tienda de conveniencia"),
            Word("지하철", "subway", "metro"),
            Word("카페", "café", "cafetería")
        ]),
        ReadingPack(id: "menus", title: Line("Menus", "Menús"), words: [
            Word("비빔밥", "bibimbap", "bibimbap"),
            Word("김밥", "gimbap", "gimbap"),
            Word("라면", "ramyeon noodles", "fideos ramyeon"),
            Word("불고기", "bulgogi", "bulgogi"),
            Word("만두", "mandu dumplings", "dumplings mandu"),
            Word("치킨", "fried chicken", "pollo frito"),
            Word("맥주", "beer", "cerveza"),
            Word("물", "water", "agua")
        ]),
        ReadingPack(id: "names", title: Line("Names and places", "Nombres y lugares"), words: [
            Word("서울", "Seoul", "Seúl"),
            Word("부산", "Busan", "Busan"),
            Word("제주", "Jeju", "Jeju"),
            Word("인천", "Incheon", "Incheon"),
            Word("김", "Kim, a family name", "Kim, un apellido"),
            Word("이", "Lee, a family name", "Lee, un apellido"),
            Word("박", "Park, a family name", "Park, un apellido"),
            Word("최", "Choi, a family name", "Choi, un apellido")
        ])
    ]

    public static func pack(id: String) -> ReadingPack? {
        packs.first { $0.id == id }
    }

    public static var allWords: [Word] {
        lessons.flatMap(\.words) + packs.flatMap(\.words)
    }

    /// Words from lessons up to and including `day`, for reminders and practice.
    public static func words(through day: Int) -> [Word] {
        lessons.filter { $0.day <= day }.flatMap(\.words)
    }

    /// Three romanizations for a reading question: the right one first, then two from other words.
    /// The screen shuffles them.
    public static func romanOptions(for word: Word, pool: [Word]) -> [String] {
        let answer = word.roman
        var wrong: [String] = []
        let candidates = (pool + allWords).sorted { a, b in
            let da = abs(a.roman.count - answer.count)
            let db = abs(b.roman.count - answer.count)
            return da == db ? a.hangul < b.hangul : da < db
        }
        for candidate in candidates {
            let roman = candidate.roman
            if roman != answer && !wrong.contains(roman) { wrong.append(roman) }
            if wrong.count == 2 { break }
        }
        return [answer] + wrong
    }

    /// The label for a letter's sound in a review question.
    public static func soundLabel(_ char: Character) -> String {
        if char == "ㅇ" { return "silent / ng" }
        return Hangul.jamo(char)?.roman ?? ""
    }

    /// Three sounds for a review question: the right one first, then two from letters of the same kind.
    public static func soundOptions(for char: Character) -> [String] {
        guard let jamo = Hangul.jamo(char) else { return [] }
        let same = Hangul.all.filter { $0.isVowel == jamo.isVowel }
        guard let index = same.firstIndex(of: jamo), same.count > 3 else { return [soundLabel(char)] }
        let first = same[(index + 1) % same.count].char
        let second = same[(index + 3) % same.count].char
        return [soundLabel(char), soundLabel(first), soundLabel(second)]
    }
}
