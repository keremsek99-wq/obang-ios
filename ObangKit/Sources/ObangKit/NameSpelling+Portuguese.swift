import Foundation

/// A name in Hangul as a reader of Brazilian Portuguese says it, by the Korean loanword rules for Portuguese
/// in their Brazilian form. Portuguese spelling says how a name is read, so rules come first and the checked
/// lists (which hold English and Spanish readings) are not used: Pedro 페드루, Rafael 하파에우, Ricardo 히카르두.
///
/// - A last e is 이 and a last o is 우: Felipe 펠리피, Paulo 파울루. An accent keeps the e: José 조제. So does
///   a last -es after p, b, m, f or v: Gomes 고메스, Alves 아우베스; elsewhere it is 이스: Fernandes 페르난지스.
/// - d and t before i, and before that last e, are ㅈ and ㅊ: Diego 지에구, Vicente 비센치.
/// - r at the start, rr, and r after n, l or s are ㅎ: Roberto 호베르투, Ferreira 페헤이라, Henrique 엔히키.
/// - l before a consonant or at the end is 우: Silva 시우바, Gabriel 가브리에우. After u it stays ㄹ: Raul 하울.
/// - A last m or n closes the block with ㅇ: Joaquim 조아킹, Robson 호브송. ão is 앙.
/// - s between vowels is ㅈ: Isabela 이자벨라. nh and lh take a y: Cunha 쿠냐, Carvalho 카르발류.
///
/// The same rules are in scripts/names/portuguese_rules.py, where they were first written and tested.
extension NameSpelling {
    /// First word, lower case. Keeps what Portuguese spelling needs: ã, õ, ç, and é for any stressed e.
    static func portugueseKey(_ raw: String) -> String {
        let word = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0 == " " || $0 == "-" }).first.map(String.init) ?? ""
        var out = ""
        for ch in word.precomposedStringWithCanonicalMapping.lowercased() {
            switch ch {
            case "ã", "õ", "ç":
                out.append(ch)
            case "é", "ê":
                out.append("é")
            default:
                let plain = String(ch).folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX"))
                if plain.count == 1, let letter = plain.first, letter >= "a", letter <= "z" { out.append(letter) }
            }
        }
        return String(out.prefix(maxLetters))
    }

    private static func ptVowel(_ c: Character) -> Character {
        switch c {
        case "a", "ã": return "ㅏ"
        case "e", "é": return "ㅔ"
        case "i": return "ㅣ"
        case "o", "õ": return "ㅗ"
        default: return "ㅜ"
        }
    }

    private static func ptWithY(_ v: Character) -> Character {
        switch v {
        case "ㅏ": return "ㅑ"
        case "ㅔ": return "ㅖ"
        case "ㅗ": return "ㅛ"
        case "ㅜ": return "ㅠ"
        default: return v
        }
    }

    private static func ptWithW(_ v: Character) -> Character {
        switch v {
        case "ㅏ": return "ㅘ"
        case "ㅔ": return "ㅞ"
        case "ㅣ": return "ㅟ"
        case "ㅗ": return "ㅝ"
        default: return v
        }
    }

    /// `key` comes from `portugueseKey`.
    static func transliteratePortuguese(_ key: String) -> String {
        let folded = key.replacingOccurrences(of: "th", with: "t")
            .replacingOccurrences(of: "ph", with: "f")
            .replacingOccurrences(of: "ck", with: "k")
        let s = Array(folded)
        let n = s.count
        let vowels = "aeiouãõé"
        var blocks: [(initial: Character, medial: Character, batchim: Character?)] = []
        var waiting: Character?
        var glide: Character?

        func at(_ k: Int) -> Character? { k >= 0 && k < n ? s[k] : nil }
        func isVowel(_ k: Int) -> Bool {
            guard let c = at(k) else { return false }
            return vowels.contains(c)
        }
        func yIsVowel(_ k: Int) -> Bool { at(k) == "y" && !isVowel(k + 1) }
        func vowelLike(_ k: Int) -> Bool { isVowel(k) || yIsVowel(k) }
        func isFront(_ c: Character?) -> Bool { c == "e" || c == "i" || c == "é" }
        func isOpen() -> Bool { !blocks.isEmpty && blocks[blocks.count - 1].batchim == nil }
        func flush() {
            if let initial = waiting {
                blocks.append((initial, "ㅡ", nil))
                waiting = nil
            }
            glide = nil
        }
        func lone(_ initial: Character) {
            flush()
            blocks.append((initial, "ㅡ", nil))
        }
        func vowel(_ plain: Character) {
            var medial = plain
            if glide == "y" { medial = ptWithY(medial) }
            if glide == "w" { medial = ptWithW(medial) }
            blocks.append((waiting ?? "ㅇ", medial, nil))
            waiting = nil
            glide = nil
        }
        func coda(_ jamo: Character) {
            if isOpen() { blocks[blocks.count - 1].batchim = jamo }
        }
        func onset(_ jamo: Character, _ gliding: Character? = nil) {
            flush()
            waiting = jamo
            glide = gliding
        }
        func hasVowelBefore(_ k: Int) -> Bool {
            s.prefix(max(k, 0)).contains { vowels.contains($0) || $0 == "y" }
        }
        /// An unstressed e or o at the end of the name, or before a last s.
        func weakFinal(_ k: Int) -> Bool {
            guard let c = at(k), c == "e" || c == "o", hasVowelBefore(k) else { return false }
            if k == n - 1 { return true }
            guard k == n - 2, at(n - 1) == "s" else { return false }
            // After p, b, m, f and v a last -es keeps its e: Lopes 로페스, Gomes 고메스, Neves 네베스.
            if c == "e", let before = at(k - 1), "pbmfv".contains(before) { return false }
            return true
        }

        var i = 0
        while i < n {
            let c = s[i]
            var next = at(i + 1)

            if vowels.contains(c) {
                if next == c {
                    // Isaac, Aaron
                    i += 1
                    continue
                }
                if c == "ã" {
                    vowel("ㅏ")
                    coda("ㅇ")
                    if next == "o" { i += 1 }
                    i += 1
                    continue
                }
                if c == "õ" {
                    vowel("ㅗ")
                    coda("ㅇ")
                    i += 1
                    continue
                }
                if c == "o", next == "u" {
                    vowel("ㅗ")
                    i += 2
                    continue
                }
                if c == "e", i == 0, next == "s", at(2) != nil, !isVowel(2) {
                    // Ester 이스테르
                    vowel("ㅣ")
                    i += 1
                    continue
                }
                if weakFinal(i) {
                    vowel(c == "e" ? "ㅣ" : "ㅜ")
                    i += 1
                    continue
                }
                vowel(ptVowel(c))
                i += 1
                continue
            }
            if c == "y" {
                if isVowel(i + 1) {
                    if waiting == nil { waiting = "ㅇ" }
                    glide = "y"
                } else {
                    vowel("ㅣ")
                }
                i += 1
                continue
            }
            if c == "w" {
                if isVowel(i + 1) {
                    flush()
                    waiting = "ㅇ"
                    glide = "w"
                } else {
                    vowel("ㅜ")
                }
                i += 1
                continue
            }
            if c == "h" {
                i += 1
                continue
            }
            // A doubled letter is said once; rr and ss have a sound of their own.
            if next == c, c != "r", c != "s" {
                i += 1
                continue
            }
            let beforeVowel = vowelLike(i + 1) || (next == "h" && vowelLike(i + 2) && !"cln".contains(c))

            if c == "c", next == "h" {
                // Christian: ch before a consonant is a k.
                if vowelLike(i + 2) { onset("ㅅ", "y") } else { onset("ㅋ") }
                i += 2
                continue
            }
            if c == "l", next == "h", vowelLike(i + 2) {
                coda("ㄹ")
                onset("ㄹ", "y")
                i += 2
                continue
            }
            if c == "n", next == "h", vowelLike(i + 2) {
                onset("ㄴ", "y")
                i += 2
                continue
            }
            if c == "s", next == "h", vowelLike(i + 2) {
                onset("ㅅ", "y")
                i += 2
                continue
            }
            if c == "c" || c == "ç" || c == "k" || c == "q" {
                if c == "ç" {
                    onset("ㅅ")
                } else if c == "c", isFront(next) || next == "y" {
                    onset("ㅅ")
                } else if c == "q", next == "u", isVowel(i + 2) {
                    if isFront(at(i + 2)) { onset("ㅋ") } else { onset("ㅋ", "w") }
                    i += 2
                    continue
                } else if beforeVowel {
                    onset("ㅋ")
                } else if next == "l" || next == "r" || next == nil {
                    lone("ㅋ")
                } else if isOpen() {
                    coda("ㄱ")
                } else {
                    lone("ㅋ")
                }
                i += 1
                continue
            }
            if c == "g" {
                if isFront(next) || next == "y" {
                    onset("ㅈ")
                } else if next == "u", isVowel(i + 2) {
                    if isFront(at(i + 2)) { onset("ㄱ") } else { onset("ㄱ", "w") }
                    i += 2
                    continue
                } else if beforeVowel {
                    onset("ㄱ")
                } else {
                    lone("ㄱ")
                }
                i += 1
                continue
            }
            if c == "d" || c == "t" {
                let soft = next == "i" || (next == "y" && yIsVowel(i + 1)) || (next == "e" && weakFinal(i + 1))
                let hard: Character = c == "d" ? "ㄷ" : "ㅌ"
                let softened: Character = c == "d" ? "ㅈ" : "ㅊ"
                if beforeVowel { onset(soft ? softened : hard) } else { lone(hard) }
                i += 1
                continue
            }
            if c == "l" {
                if beforeVowel {
                    coda("ㄹ")
                    onset("ㄹ")
                } else if at(i - 1) == "u", isOpen() {
                    // Raul 하울
                    coda("ㄹ")
                } else {
                    // Rafael 하파에우, Silva 시우바
                    flush()
                    blocks.append(("ㅇ", "ㅜ", nil))
                }
                i += 1
                continue
            }
            if c == "m" {
                if beforeVowel {
                    onset("ㅁ")
                } else if next == nil {
                    coda("ㅇ")
                } else {
                    coda("ㅁ")
                }
                i += 1
                continue
            }
            if c == "n" {
                if beforeVowel {
                    onset("ㄴ")
                } else if next == nil || (next == "s" && i + 2 == n) {
                    coda("ㅇ")
                } else if next == "g", !vowelLike(i + 2), at(i + 2) != "u" {
                    // Washington
                    coda("ㅇ")
                    i += 2
                    continue
                } else if next == "k" || next == "q"
                            || ((next == "c" || next == "g") && !(isFront(at(i + 2)) || at(i + 2) == "h")) {
                    coda("ㅇ")
                } else {
                    coda("ㄴ")
                }
                i += 1
                continue
            }
            if c == "r" {
                let double = next == "r"
                if double { i += 1 }
                let first = double ? i - 1 : i
                if vowelLike(i + 1) || (at(i + 1) == "h" && vowelLike(i + 2)) {
                    let before = at(first - 1)
                    let strong = first == 0 || double || before == "n" || before == "l" || before == "s"
                    onset(strong ? "ㅎ" : "ㄹ")
                } else {
                    lone("ㄹ")
                }
                i += 1
                continue
            }
            if c == "s" {
                let doubled = next == "s"
                if doubled {
                    i += 1
                    next = at(i + 1)
                }
                if next == "c", isFront(at(i + 2)) {
                    onset("ㅅ")
                    i += 2
                    continue
                }
                if vowelLike(i + 1) {
                    let before = at(i - 1)
                    let between = !doubled && i >= 1 && before != nil && (vowels.contains(before ?? " ") || before == "y")
                    onset(between ? "ㅈ" : "ㅅ")
                } else if let following = next, "bdgmnlrvzj".contains(following) {
                    lone("ㅈ")
                } else {
                    lone("ㅅ")
                }
                i += 1
                continue
            }
            if c == "x" {
                if vowelLike(i + 1) {
                    onset("ㅅ", "y")
                } else {
                    coda("ㄱ")
                    lone("ㅅ")
                }
                i += 1
                continue
            }
            if c == "z" {
                if vowelLike(i + 1) {
                    onset("ㅈ")
                } else if next == nil {
                    lone("ㅅ")
                } else {
                    lone("ㅈ")
                }
                i += 1
                continue
            }
            let simple: Character?
            switch c {
            case "b", "v": simple = "ㅂ"
            case "p", "f": simple = "ㅍ"
            case "j": simple = "ㅈ"
            default: simple = nil
            }
            if let simple {
                if beforeVowel { onset(simple) } else { lone(simple) }
            }
            i += 1
        }
        flush()

        let composed = blocks.prefix(maxBlocks).compactMap {
            Syllable.compose(Syllable.Parts(initial: $0.initial, medial: $0.medial, batchim: $0.batchim))
        }
        return String(composed)
    }
}
