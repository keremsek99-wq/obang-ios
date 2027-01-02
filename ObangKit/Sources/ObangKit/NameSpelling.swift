import Foundation

/// A name in Hangul for the seal. Common names come from a list of their usual Korean spellings;
/// any other name is spelled by sound, letter group by letter group. The result is the closest
/// plain spelling, not an official one, and the seal screen says so.
public enum NameSpelling {
    public static let maxLetters = 14
    public static let maxBlocks = 6

    /// `spanish` is true when the app is shown in Spanish. Some names are written the same in English and
    /// Spanish but said differently (David, Julia, Hugo), and Korean spells a name by how it is said.
    public static func hangul(for raw: String, spanish: Bool = false) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // A name typed in Korean is used as it is.
        let typed = trimmed.filter { Syllable.isBlock($0) }
        if !typed.isEmpty { return String(typed.prefix(maxBlocks)) }
        let key = normalize(trimmed)
        guard !key.isEmpty else { return nil }
        if spanish, let usual = knownSpanish[key] { return usual }
        if let usual = known[key] { return usual }
        let spelled = transliterate(key)
        return spelled.isEmpty ? nil : spelled
    }

    /// First word only, lower case, accents removed, letters a to z.
    static func normalize(_ raw: String) -> String {
        let first = raw.split(whereSeparator: { $0 == " " || $0 == "-" }).first.map(String.init) ?? ""
        let folded = first.folding(options: [.diacriticInsensitive, .caseInsensitive],
                                   locale: Locale(identifier: "en_US_POSIX")).lowercased()
        return String(folded.filter { $0 >= "a" && $0 <= "z" }.prefix(maxLetters))
    }

    // MARK: Usual spellings

    private static let known: [String: String] = table(usualSpellings)
    private static let knownSpanish: [String: String] = table(spanishSpellings)

    private static func table(_ pairs: String) -> [String: String] {
        var map: [String: String] = [:]
        for pair in pairs.split(whereSeparator: { $0 == " " || $0 == "\n" }) {
            let sides = pair.split(separator: "=")
            if sides.count == 2 { map[String(sides[0])] = String(sides[1]) }
        }
        return map
    }

    /// Names that a Spanish speaker says differently from an English speaker, in their Spanish reading.
    /// Used only when the app is shown in Spanish.
    private static let spanishSpellings = """
    david=다비드 julia=훌리아 laura=라우라 hugo=우고 oscar=오스카르 victor=빅토르 martin=마르틴 \
    benjamin=벤하민 sebastian=세바스티안 angel=앙헬 jesus=헤수스 regina=레히나
    """

    private static let usualSpellings = """
    sofia=소피아 sophia=소피아 maria=마리아 mary=메리 james=제임스 john=존 michael=마이클 david=데이비드 \
    daniel=다니엘 emma=엠마 olivia=올리비아 emily=에밀리 sarah=사라 sara=사라 anna=안나 ana=아나 \
    jessica=제시카 ashley=애슐리 jose=호세 juan=후안 carlos=카를로스 luis=루이스 miguel=미겔 \
    alejandro=알레한드로 diego=디에고 camila=카밀라 valentina=발렌티나 isabella=이사벨라 isabel=이사벨 \
    lucia=루시아 mateo=마테오 santiago=산티아고 sebastian=세바스찬 leo=레오 noah=노아 liam=리암 \
    oliver=올리버 william=윌리엄 benjamin=벤자민 lucas=루카스 henry=헨리 alexander=알렉산더 ethan=이선 \
    jacob=제이콥 mason=메이슨 logan=로건 jackson=잭슨 aiden=에이든 ella=엘라 ava=에이바 mia=미아 \
    charlotte=샬럿 amelia=아멜리아 harper=하퍼 evelyn=에블린 abigail=애비게일 elizabeth=엘리자베스 \
    grace=그레이스 chloe=클로이 zoe=조이 lily=릴리 hannah=한나 natalie=나탈리 victoria=빅토리아 \
    julia=줄리아 laura=로라 linda=린다 jennifer=제니퍼 kevin=케빈 brian=브라이언 ryan=라이언 \
    justin=저스틴 andrew=앤드류 joshua=조슈아 chris=크리스 christopher=크리스토퍼 matthew=매튜 \
    anthony=앤서니 mark=마크 paul=폴 steven=스티븐 stephen=스티븐 peter=피터 tom=톰 thomas=토마스 \
    george=조지 charles=찰스 robert=로버트 richard=리처드 joseph=조셉 eric=에릭 adam=아담 sam=샘 \
    samuel=사무엘 max=맥스 alex=알렉스 ben=벤 nick=닉 jake=제이크 luke=루크 jack=잭 kate=케이트 \
    amy=에이미 lisa=리사 nancy=낸시 karen=캐런 susan=수잔 helen=헬렌 alice=앨리스 lucy=루시 \
    molly=몰리 ruby=루비 elena=엘레나 pablo=파블로 pedro=페드로 rafael=라파엘 fernando=페르난도 \
    javier=하비에르 andres=안드레스 gabriel=가브리엘 gabriela=가브리엘라 daniela=다니엘라 \
    mariana=마리아나 paula=파울라 carmen=카르멘 rosa=로사 ali=알리 aisha=아이샤 fatima=파티마 \
    omar=오마르 mike=마이크 jane=제인 rose=로즈 dave=데이브 bob=밥 nina=니나 jenny=제니 tony=토니 \
    andy=앤디 danny=대니 harry=해리 charlie=찰리 oscar=오스카 hugo=휴고 ivan=이반 victor=빅터 \
    martin=마틴 marco=마르코 antonio=안토니오 manuel=마누엘 francisco=프란시스코 jorge=호르헤 \
    ricardo=리카르도 eduardo=에두아르도 roberto=로베르토 sergio=세르히오 ximena=히메나 \
    valeria=발레리아 natalia=나탈리아 andrea=안드레아 fernanda=페르난다 renata=레나타 \
    emilia=에밀리아 martina=마르티나 julieta=훌리에타 antonella=안토넬라 luna=루나 clara=클라라 \
    guadalupe=과달루페 alejandra=알레한드라 leonardo=레오나르도 emiliano=에밀리아노 veronica=베로니카 \
    margarita=마르가리타 leticia=레티시아 juana=후아나
    """

    // MARK: Spelling by sound

    private struct Unit {
        var jamo: Character
        var isVowel = false
        /// A vowel written with two letters, or one that swallowed an r. A weak final consonant does not close it.
        var long = false
        /// The vowel a consonant takes when it has none of its own: 스, 크, but 치, 지, 시.
        var alone: Character = "ㅡ"
        /// The final consonant it becomes whenever it can: n, m, ng, l.
        var closes: Character?
        /// The final consonant it becomes only at the end of the name after a short vowel: 잭, 밥, 맷.
        var weakClose: Character?
        /// The letter l between two vowels is written twice: 엘라, 올리비아.
        var liquid = false
    }

    private static func isVowelLetter(_ c: Character?) -> Bool {
        guard let c else { return false }
        return "aeiou".contains(c) || Syllable.medials.contains(c)
    }

    private static func plainVowel(_ c: Character) -> Character {
        switch c {
        case "a": return "ㅏ"
        case "e": return "ㅔ"
        case "i": return "ㅣ"
        case "o": return "ㅗ"
        default: return "ㅜ"
        }
    }

    private static func withY(_ v: Character) -> Character {
        switch v {
        case "ㅏ": return "ㅑ"
        case "ㅓ": return "ㅕ"
        case "ㅗ": return "ㅛ"
        case "ㅜ": return "ㅠ"
        case "ㅔ": return "ㅖ"
        default: return v
        }
    }

    private static func withW(_ v: Character) -> Character {
        switch v {
        case "ㅏ": return "ㅘ"
        case "ㅓ", "ㅗ": return "ㅝ"
        case "ㅔ": return "ㅞ"
        case "ㅣ": return "ㅟ"
        default: return v
        }
    }

    static func transliterate(_ key: String) -> String {
        var s = Array(key)

        // A silent e at the end of a one-syllable name lengthens its vowel: Nate, Mike, Luke.
        if s.count >= 3, s.count <= 5, s[s.count - 1] == "e",
           !isVowelLetter(s[s.count - 2]), "aiou".contains(s[s.count - 3]),
           s.dropLast(3).allSatisfy({ !isVowelLetter($0) }) {
            let vowel = s[s.count - 3]
            let closing = s[s.count - 2]
            var sound: [Character] = [plainVowel(vowel)]
            if vowel == "a" { sound = ["ㅔ", "ㅣ"] }
            if vowel == "i" { sound = ["ㅏ", "ㅣ"] }
            s = Array(s.dropLast(3)) + sound + [closing]
        }

        var units: [Unit] = []
        var pendingY = false
        var pendingW = false
        var i = 0

        func peek(_ offset: Int) -> Character? {
            i + offset < s.count ? s[i + offset] : nil
        }

        func addVowels(_ jamo: [Character], long: Bool) {
            var list = jamo
            if pendingY, let first = list.first { list[0] = withY(first) }
            if pendingW, let first = list.first { list[0] = withW(first) }
            pendingY = false
            pendingW = false
            for v in list { units.append(Unit(jamo: v, isVowel: true, long: long)) }
        }

        while i < s.count {
            let c = s[i]

            if Syllable.medials.contains(c) {
                addVowels([c], long: true)
                i += 1
                continue
            }

            if "aeiou".contains(c) {
                var jamo: [Character] = [plainVowel(c)]
                var used = 1
                if let next = peek(1) {
                    let afterPair = peek(2)
                    switch String([c, next]) {
                    case "ee", "ea", "ie": jamo = ["ㅣ"]; used = 2
                    case "oo", "ou", "ue": jamo = ["ㅜ"]; used = 2
                    case "ai": jamo = ["ㅏ", "ㅣ"]; used = 2
                    case "ei": jamo = ["ㅔ", "ㅣ"]; used = 2
                    case "au", "oa": jamo = ["ㅗ"]; used = 2
                    case "oi": jamo = ["ㅗ", "ㅣ"]; used = 2
                    case "ay", "ey":
                        if !isVowelLetter(afterPair) { jamo = ["ㅔ", "ㅣ"]; used = 2 }
                    case "oy":
                        if !isVowelLetter(afterPair) { jamo = ["ㅗ", "ㅣ"]; used = 2 }
                    case "aw":
                        if !isVowelLetter(afterPair) { jamo = ["ㅗ"]; used = 2 }
                    default: break
                    }
                }
                var long = used == 2
                // An r that no vowel follows is not said; it colours the vowel before it: Kirk 커크, Bert 버트.
                if i + used < s.count, s[i + used] == "r", !isVowelLetter(peek(used + 1)), peek(used + 1) != "y" {
                    if used == 1, "eiu".contains(c) { jamo = ["ㅓ"] }
                    long = true
                    used += 1
                }
                addVowels(jamo, long: long)
                i += used
                continue
            }

            // A doubled consonant is said once. l, n and m can close one block and open the next.
            while let next = peek(1), next == c, !"lnm".contains(c) { i += 1 }

            switch c {
            case "y":
                if isVowelLetter(peek(1)) { pendingY = true } else { addVowels(["ㅣ"], long: false) }
            case "w":
                if isVowelLetter(peek(1)) { pendingW = true } else { addVowels(["ㅜ"], long: false) }
            case "h":
                if isVowelLetter(peek(1)) { units.append(Unit(jamo: "ㅎ")) }
            case "r":
                if isVowelLetter(peek(1)) || peek(1) == "y" { units.append(Unit(jamo: "ㄹ")) }
            case "c":
                if peek(1) == "h" {
                    units.append(Unit(jamo: "ㅊ", alone: "ㅣ"))
                    i += 1
                } else if peek(1) == "k" {
                    units.append(Unit(jamo: "ㅋ", weakClose: "ㄱ"))
                    i += 1
                } else if let next = peek(1), "eiy".contains(next) {
                    units.append(Unit(jamo: "ㅅ"))
                } else {
                    units.append(Unit(jamo: "ㅋ", weakClose: "ㄱ"))
                }
            case "s":
                if peek(1) == "h" {
                    if isVowelLetter(peek(2)) { pendingY = true }
                    units.append(Unit(jamo: "ㅅ", alone: "ㅣ"))
                    i += 1
                } else {
                    units.append(Unit(jamo: "ㅅ"))
                }
            case "p":
                if peek(1) == "h" {
                    units.append(Unit(jamo: "ㅍ"))
                    i += 1
                } else {
                    units.append(Unit(jamo: "ㅍ", weakClose: "ㅂ"))
                }
            case "t":
                if peek(1) == "h" {
                    units.append(Unit(jamo: units.isEmpty ? "ㅌ" : "ㅅ"))
                    i += 1
                } else {
                    units.append(Unit(jamo: "ㅌ", weakClose: "ㅅ"))
                }
            case "q":
                units.append(Unit(jamo: "ㅋ", weakClose: "ㄱ"))
                if peek(1) == "u", isVowelLetter(peek(2)) {
                    pendingW = true
                    i += 1
                }
            case "x":
                units.append(Unit(jamo: "ㅋ", closes: "ㄱ"))
                units.append(Unit(jamo: "ㅅ"))
            case "n":
                if peek(1) == "g", !isVowelLetter(peek(2)) {
                    units.append(Unit(jamo: "ㅇ", closes: "ㅇ"))
                    i += 1
                } else {
                    units.append(Unit(jamo: "ㄴ", closes: "ㄴ"))
                }
            case "m": units.append(Unit(jamo: "ㅁ", closes: "ㅁ"))
            case "l": units.append(Unit(jamo: "ㄹ", closes: "ㄹ", liquid: true))
            case "b": units.append(Unit(jamo: "ㅂ", weakClose: "ㅂ"))
            case "d": units.append(Unit(jamo: "ㄷ"))
            case "f": units.append(Unit(jamo: "ㅍ"))
            case "g":
                if let next = peek(1), "eiy".contains(next) {
                    units.append(Unit(jamo: "ㅈ", alone: "ㅣ"))
                } else {
                    units.append(Unit(jamo: "ㄱ"))
                }
            case "j": units.append(Unit(jamo: "ㅈ", alone: "ㅣ"))
            case "k": units.append(Unit(jamo: "ㅋ", weakClose: "ㄱ"))
            case "v": units.append(Unit(jamo: "ㅂ"))
            case "z": units.append(Unit(jamo: "ㅈ"))
            default: break
            }
            i += 1
        }

        var blocks: [(initial: Character, medial: Character, batchim: Character?)] = []
        var onset: Character?
        var lastLong = false

        for (index, unit) in units.enumerated() {
            let next: Unit? = index + 1 < units.count ? units[index + 1] : nil
            if unit.isVowel {
                blocks.append((onset ?? "ㅇ", unit.jamo, nil))
                onset = nil
                lastLong = unit.long
                continue
            }
            let open = !blocks.isEmpty && blocks[blocks.count - 1].batchim == nil
            if let next, next.isVowel {
                if unit.liquid, open { blocks[blocks.count - 1].batchim = "ㄹ" }
                onset = unit.jamo
            } else if open, let close = unit.closes {
                blocks[blocks.count - 1].batchim = close
            } else if open, next == nil, !lastLong, let close = unit.weakClose {
                blocks[blocks.count - 1].batchim = close
            } else {
                blocks.append((unit.jamo == "ㅇ" ? "ㄴ" : unit.jamo, unit.alone, nil))
                lastLong = true
            }
        }

        let composed = blocks.prefix(maxBlocks).compactMap {
            Syllable.compose(Syllable.Parts(initial: $0.initial, medial: $0.medial, batchim: $0.batchim))
        }
        return String(composed)
    }
}
