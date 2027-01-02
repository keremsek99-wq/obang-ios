import Foundation

/// A name in Hangul for the seal. Common names come from lists: first the lists checked by hand, then, in
/// English, a longer list built from how each name is said. Any other name is spelled by sound, letter group
/// by letter group. The result is the closest plain spelling, not an official one, and the seal screen says so.
public enum NameSpelling {
    public static let maxLetters = 14
    public static let maxBlocks = 6

    /// The name in Hangul, as a reader of the given language would say it. The order is always the same:
    /// the readings that belong to that language alone, then the checked lists, then (for a language that
    /// uses it) the long list built from English pronunciations, then that language's sound rules.
    public static func hangul(for raw: String, reading: NameReading) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // A name typed in Korean is used as it is.
        let typed = trimmed.filter { Syllable.isBlock($0) }
        if !typed.isEmpty { return String(typed.prefix(maxBlocks)) }
        // A reader of Japanese types kana or romaji, which say how the name is read. Anything else they type
        // in Latin letters (Emma, Lisa) goes the usual way below.
        if reading == .japanese, let fromKana = japanese(trimmed) { return fromKana }
        let key = normalize(trimmed)
        guard !key.isEmpty else { return nil }
        let steps = plan(for: reading)
        if let own = steps.readings[key] { return own }
        if steps.usesCheckedLists, let usual = known[key] { return usual }
        if steps.usesEnglishSoundList, let sounded = knownBySound[key] { return sounded }
        let spelled = steps.rules(trimmed, key)
        return spelled.isEmpty ? nil : spelled
    }

    /// `spanish` is true when the app is shown in Spanish. Some names are written the same in English and
    /// Spanish but said differently (David, Julia, Hugo), and Korean spells a name by how it is said.
    public static func hangul(for raw: String, spanish: Bool = false) -> String? {
        hangul(for: raw, reading: spanish ? .spanish : .english)
    }

    /// What one way of reading needs. A new language is one more case in `plan(for:)`: its own readings
    /// (a list in `NameLists`, or none), whether its readers are served by the long English list, and its
    /// sound rules (its own when its spelling is regular, as Spanish is; otherwise the plain letter rules).
    private struct ReadingPlan {
        let readings: [String: String]
        /// The checked lists hold English and Spanish readings. A language whose own spelling says how a name
        /// is read (Portuguese) goes by its rules instead.
        var usesCheckedLists = true
        let usesEnglishSoundList: Bool
        /// The name as typed, and its letters a to z.
        let rules: (String, String) -> String
    }

    private static func plan(for reading: NameReading) -> ReadingPlan {
        switch reading {
        case .english:
            return ReadingPlan(readings: [:], usesEnglishSoundList: true, rules: { _, key in transliterate(key) })
        case .spanish:
            return ReadingPlan(readings: knownSpanish, usesEnglishSoundList: false,
                               rules: { _, key in transliterateSpanish(key) })
        case .japanese:
            // Only for Latin letters that are not romaji: a name from elsewhere, read as in English.
            return ReadingPlan(readings: [:], usesEnglishSoundList: true, rules: { _, key in transliterate(key) })
        case .portuguese:
            return ReadingPlan(readings: knownPortuguese, usesCheckedLists: false, usesEnglishSoundList: false,
                               rules: { typed, _ in transliteratePortuguese(portugueseKey(typed)) })
        }
    }

    /// First word only, lower case, accents removed, letters a to z. ñ becomes ny, which keeps its sound.
    static func normalize(_ raw: String) -> String {
        let word = raw.split(whereSeparator: { $0 == " " || $0 == "-" }).first.map(String.init) ?? ""
        let first = word.precomposedStringWithCanonicalMapping.lowercased().replacingOccurrences(of: "ñ", with: "ny")
        let folded = first.folding(options: [.diacriticInsensitive, .caseInsensitive],
                                   locale: Locale(identifier: "en_US_POSIX")).lowercased()
        return String(folded.filter { $0 >= "a" && $0 <= "z" }.prefix(maxLetters))
    }

    // MARK: Lists

    private static let known: [String: String] = {
        var map: [String: String] = [:]
        for list in NameLists.base {
            for pair in pairs(list) { map[pair.key] = pair.hangul }
        }
        return map
    }()

    private static let knownSpanish: [String: String] = {
        var map: [String: String] = [:]
        for pair in pairs(NameLists.spanishReadings) { map[pair.key] = pair.hangul }
        return map
    }()

    private static let knownPortuguese: [String: String] = {
        var map: [String: String] = [:]
        for pair in pairs(NameLists.portugueseReadings) { map[pair.key] = pair.hangul }
        return map
    }()

    private static let knownBySound: [String: String] = {
        var map: [String: String] = [:]
        for pair in pairs(NameLists.bySound) { map[pair.key] = pair.hangul }
        return map
    }()

    /// The `name=한글` pairs of a list, in order.
    static func pairs(_ list: String) -> [(key: String, hangul: String)] {
        var out: [(key: String, hangul: String)] = []
        for pair in list.split(whereSeparator: { $0 == " " || $0 == "\n" }) {
            let sides = pair.split(separator: "=")
            if sides.count == 2 { out.append((key: String(sides[0]), hangul: String(sides[1]))) }
        }
        return out
    }

    // MARK: Spelling by sound, English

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

        // A first letter that is written but not said: Knox, Wren, Rhett.
        for (written, said) in [("kn", "n"), ("wr", "r"), ("rh", "r"), ("gn", "n")] where key.hasPrefix(written) {
            s = Array(said) + Array(key.dropFirst(written.count))
        }

        // A silent e at the end of a one-syllable name lengthens its vowel: Nate, Mike, Luke, Clyde.
        if s.count >= 3, s.count <= 5, s[s.count - 1] == "e",
           !isVowelLetter(s[s.count - 2]), "aiouy".contains(s[s.count - 3]),
           s.dropLast(3).allSatisfy({ !isVowelLetter($0) }) {
            let vowel = s[s.count - 3]
            var closing = s[s.count - 2]
            // Before the silent e, c and g are soft: Bryce, Page.
            if closing == "c" { closing = "s" }
            if closing == "g" { closing = "j" }
            var sound: [Character] = [plainVowel(vowel)]
            if vowel == "a" { sound = ["ㅔ", "ㅣ"] }
            if vowel == "i" || vowel == "y" { sound = ["ㅏ", "ㅣ"] }
            s = Array(s.dropLast(3)) + sound + [closing]
        }

        // An ending without stress: Hudson 허드슨, Hayden 헤이든, Paxton 팩스턴, Sheldon 셸던.
        if s.count >= 5, s[s.count - 1] == "n" {
            let ending = String(s[(s.count - 3)...])
            if ending == "son" || ending == "den" { s[s.count - 2] = "ㅡ" }
            if ending == "ton" || ending == "don" { s[s.count - 2] = "ㅓ" }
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

            // A last e after a consonant is not said in most English names: Nadine, Blanche, Nicole.
            // After a consonant and r it is (Andre), and after dn or hn (Ariadne, Daphne).
            if c == "e", i == s.count - 1, i >= 2, !isVowelLetter(s[i - 1]), s[i - 1] != "y",
               units.contains(where: { $0.isVowel }) {
                let before = s[i - 2]
                let saidAfterR = s[i - 1] == "r" && !isVowelLetter(before) && before != "r" && before != "y"
                let saidAfterN = s[i - 1] == "n" && (before == "d" || before == "h")
                // Greek names say it: Persephone, Penelope, Hermione.
                let saidInGreek = key.hasSuffix("phone") || key.hasSuffix("lope") || key.hasSuffix("iope")
                    || key.hasSuffix("ione")
                if !saidAfterR && !saidAfterN && !saidInGreek {
                    i += 1
                    continue
                }
            }

            if "aeiou".contains(c) {
                var jamo: [Character] = [plainVowel(c)]
                var used = 1
                if c == "e", peek(1) == "i", peek(2) == "g", peek(3) == "h" {
                    // eigh: Everleigh 에벌리 at the end of a longer name, Leighton 레이턴 elsewhere.
                    let ending = i + 4 == s.count && units.contains(where: { $0.isVowel })
                    jamo = ending ? ["ㅣ"] : ["ㅔ", "ㅣ"]
                    used = 4
                } else if let next = peek(1) {
                    let afterPair = peek(2)
                    switch String([c, next]) {
                    case "ee", "ea", "ie": jamo = ["ㅣ"]; used = 2
                    case "oo", "ou", "ue": jamo = ["ㅜ"]; used = 2
                    case "ai": jamo = ["ㅏ", "ㅣ"]; used = 2
                    case "ei": jamo = ["ㅔ", "ㅣ"]; used = 2
                    case "au", "oa": jamo = ["ㅗ"]; used = 2
                    case "oi": jamo = ["ㅗ", "ㅣ"]; used = 2
                    case "ay", "ey":
                        if c == "e", afterPair == nil, units.contains(where: { $0.isVowel }) {
                            // ey at the end of a longer name: Wrenley 렌리, Harvey 하비.
                            jamo = ["ㅣ"]; used = 2
                        } else if !isVowelLetter(afterPair) { jamo = ["ㅔ", "ㅣ"]; used = 2 }
                    case "oy":
                        if !isVowelLetter(afterPair) { jamo = ["ㅗ", "ㅣ"]; used = 2 }
                    case "aw":
                        if !isVowelLetter(afterPair) { jamo = ["ㅗ"]; used = 2 }
                    default: break
                    }
                }
                var long = used >= 2
                // An r that no vowel follows is not said; it colours the vowel before it: Kirk 커크, Bert 버트.
                if i + used < s.count, s[i + used] == "r", !isVowelLetter(peek(used + 1)), peek(used + 1) != "y" {
                    if used == 1, "eiu".contains(c) { jamo = ["ㅓ"] }
                    // eer and ier keep their vowel and add one: Greer 그리어, Pierce 피어스.
                    if used == 2, jamo == ["ㅣ"], s[i + 1] == "e" { jamo = ["ㅣ", "ㅓ"] }
                    long = true
                    used += 1
                }
                addVowels(jamo, long: long)
                i += used
                continue
            }

            // A doubled consonant is said once. l, n and m can close one block and open the next, but only
            // when a vowel that is said follows: Anna 안나 and Ella 엘라, but Lynn 린 and Estelle 에스텔.
            while let next = peek(1), next == c {
                let after = peek(2)
                let saidVowelFollows = isVowelLetter(after) && !(after == "e" && i + 2 == s.count - 1)
                if "lnm".contains(c) && saidVowelFollows { break }
                i += 1
            }

            switch c {
            case "y":
                if isVowelLetter(peek(1)) {
                    pendingY = true
                } else if peek(1) == "r", !isVowelLetter(peek(2)) {
                    // yr with no vowel after it: Zephyr 제퍼, Myrtle 머틀.
                    addVowels(["ㅓ"], long: true)
                    i += 1
                } else {
                    addVowels(["ㅣ"], long: false)
                }
            case "w":
                if isVowelLetter(peek(1)) { pendingW = true } else { addVowels(["ㅜ"], long: false) }
            case "h":
                if isVowelLetter(peek(1)) { units.append(Unit(jamo: "ㅎ")) }
            case "r":
                if isVowelLetter(peek(1)) || peek(1) == "y" { units.append(Unit(jamo: "ㄹ")) }
            case "c":
                if peek(1) == "h" {
                    // ch before r or l is a k: Christa, Chloe.
                    if peek(2) == "r" || peek(2) == "l" {
                        units.append(Unit(jamo: "ㅋ"))
                    } else {
                        units.append(Unit(jamo: "ㅊ", alone: "ㅣ"))
                    }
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
                    // th is ㅅ by the loanword rules (Thad, Thea). Thomas and Theresa are on the lists.
                    units.append(Unit(jamo: "ㅅ"))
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
                // The s of xs is already written: Jaxson.
                if peek(1) == "s" { i += 1 }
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
            case "d":
                // dg before e, i or y is one sound: Ledger 레저.
                if peek(1) == "g", let after = peek(2), "eiy".contains(after) { break }
                units.append(Unit(jamo: "ㄷ"))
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

    // MARK: Spelling by sound, Spanish

    private enum SpanishKind {
        case plain, nasalN, nasalM, liquidL, liquidR, hardK, hardG, softG, stopP, ex, che
    }

    private struct SpanishUnit {
        var jamo: Character
        var isVowel = false
        var kind: SpanishKind = .plain
    }

    private struct SpanishBlock {
        var initial: Character
        var medial: Character
        var batchim: Character?
    }

    /// Spanish is written the way it is said, so a name can be spelled letter by letter with the Korean
    /// loanword rules for Spanish: j and soft g are ㅎ, h is silent, c and z before e or i are ㅅ, ll is a y,
    /// an r or s that no vowel follows takes ㅡ (카를로스), n, m and l close the block before them (페르난도).
    static func transliterateSpanish(_ key: String) -> String {
        var text = key
        for pair in [("ck", "k"), ("th", "t"), ("ph", "f")] {
            text = text.replacingOccurrences(of: pair.0, with: pair.1)
        }
        // A doubled letter is said once. ll is its own sound, and nn closes one block and opens the next.
        var s: [Character] = []
        for c in text {
            if let last = s.last, last == c, c != "l", c != "n" { continue }
            s.append(c)
        }

        func letter(_ index: Int) -> Character? { index < s.count ? s[index] : nil }
        func isVowel(_ index: Int) -> Bool {
            guard let c = letter(index) else { return false }
            return "aeiou".contains(c)
        }

        var units: [SpanishUnit] = []
        var glideY = false
        var glideW = false
        var i = 0
        while i < s.count {
            let c = s[i]
            let next = letter(i + 1)
            let after = letter(i + 2)

            if "aeiou".contains(c) {
                var v = plainVowel(c)
                if glideY { v = withY(v) }
                if glideW { v = withW(v) }
                glideY = false
                glideW = false
                units.append(SpanishUnit(jamo: v, isVowel: true))
                i += 1
                continue
            }

            switch c {
            case "h":
                i += 1
            case "c":
                if next == "h" {
                    units.append(SpanishUnit(jamo: "ㅊ", kind: .che))
                    i += 2
                } else if next == "e" || next == "i" || next == "y" {
                    units.append(SpanishUnit(jamo: "ㅅ"))
                    i += 1
                } else {
                    units.append(SpanishUnit(jamo: "ㅋ", kind: .hardK))
                    i += 1
                }
            case "q":
                units.append(SpanishUnit(jamo: "ㅋ", kind: .hardK))
                i += next == "u" ? 2 : 1
            case "g":
                if next == "e" || next == "i" {
                    units.append(SpanishUnit(jamo: "ㅎ", kind: .softG))
                    i += 1
                } else if next == "u", after == "e" || after == "i" {
                    // gue, gui: the u is not said.
                    units.append(SpanishUnit(jamo: "ㄱ", kind: .hardG))
                    i += 2
                } else if next == "u", after == "a" || after == "o" {
                    // gua, guo: the u glides into the vowel (과달루페).
                    units.append(SpanishUnit(jamo: "ㄱ", kind: .hardG))
                    glideW = true
                    i += 2
                } else {
                    units.append(SpanishUnit(jamo: "ㄱ", kind: .hardG))
                    i += 1
                }
            case "l":
                if next == "l", isVowel(i + 2) {
                    glideY = true
                    i += 2
                } else {
                    units.append(SpanishUnit(jamo: "ㄹ", kind: .liquidL))
                    i += 1
                }
            case "y":
                if isVowel(i + 1) { glideY = true } else { units.append(SpanishUnit(jamo: "ㅣ", isVowel: true)) }
                i += 1
            case "w":
                if isVowel(i + 1) { glideW = true } else { units.append(SpanishUnit(jamo: "ㅜ", isVowel: true)) }
                i += 1
            case "x":
                // At the start it is an s; inside a name it is k and s (알렉시스).
                units.append(SpanishUnit(jamo: "ㅅ", kind: i == 0 ? .plain : .ex))
                i += 1
            case "n":
                units.append(SpanishUnit(jamo: "ㄴ", kind: .nasalN))
                i += 1
            case "m":
                units.append(SpanishUnit(jamo: "ㅁ", kind: .nasalM))
                i += 1
            case "r":
                units.append(SpanishUnit(jamo: "ㄹ", kind: .liquidR))
                i += 1
            case "k":
                units.append(SpanishUnit(jamo: "ㅋ", kind: .hardK))
                i += 1
            case "p":
                units.append(SpanishUnit(jamo: "ㅍ", kind: .stopP))
                i += 1
            case "b", "v":
                units.append(SpanishUnit(jamo: "ㅂ"))
                i += 1
            case "d":
                units.append(SpanishUnit(jamo: "ㄷ"))
                i += 1
            case "f":
                units.append(SpanishUnit(jamo: "ㅍ"))
                i += 1
            case "t":
                units.append(SpanishUnit(jamo: "ㅌ"))
                i += 1
            case "s", "z":
                units.append(SpanishUnit(jamo: "ㅅ"))
                i += 1
            case "j":
                units.append(SpanishUnit(jamo: "ㅎ"))
                i += 1
            default:
                i += 1
            }
        }

        var blocks: [SpanishBlock] = []
        var onset: Character?
        for index in units.indices {
            let unit = units[index]
            let following: SpanishUnit? = index + 1 < units.count ? units[index + 1] : nil
            let open = blocks.last.map { $0.batchim == nil } ?? false

            if unit.isVowel {
                blocks.append(SpanishBlock(initial: onset ?? "ㅇ", medial: unit.jamo, batchim: nil))
                onset = nil
                continue
            }

            if let following, following.isVowel {
                // l between vowels is written twice (알레한드로); x leaves its k under the block before it.
                if open, unit.kind == .liquidL { blocks[blocks.count - 1].batchim = "ㄹ" }
                if open, unit.kind == .ex { blocks[blocks.count - 1].batchim = "ㄱ" }
                onset = unit.jamo
                continue
            }

            // No vowel follows: the letter closes the block before it, or takes ㅡ.
            let beforeLiquid = following.map { $0.kind == .liquidL || $0.kind == .liquidR } ?? false
            let isLast = index == units.count - 1
            switch unit.kind {
            case .nasalN where open:
                let velar = following.map { $0.kind == .hardK || $0.kind == .hardG || $0.kind == .softG } ?? false
                blocks[blocks.count - 1].batchim = velar ? "ㅇ" : "ㄴ"
            case .nasalM where open:
                blocks[blocks.count - 1].batchim = "ㅁ"
            case .liquidL where open:
                blocks[blocks.count - 1].batchim = "ㄹ"
            case .hardK where open && !isLast && !beforeLiquid:
                blocks[blocks.count - 1].batchim = "ㄱ"
            case .stopP where open && !isLast && !beforeLiquid:
                blocks[blocks.count - 1].batchim = "ㅂ"
            case .ex:
                if open { blocks[blocks.count - 1].batchim = "ㄱ" }
                blocks.append(SpanishBlock(initial: "ㅅ", medial: "ㅡ", batchim: nil))
            case .che:
                blocks.append(SpanishBlock(initial: "ㅊ", medial: "ㅣ", batchim: nil))
            default:
                blocks.append(SpanishBlock(initial: unit.jamo, medial: "ㅡ", batchim: nil))
            }
        }

        let composed = blocks.prefix(maxBlocks).compactMap { block in
            Syllable.compose(Syllable.Parts(initial: block.initial, medial: block.medial, batchim: block.batchim))
        }
        return String(composed)
    }
}
