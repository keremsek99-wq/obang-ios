import Foundation

/// A Japanese name in Hangul. A reader of Japanese does not write a name in Latin letters: the name is typed in
/// kana, or in romaji. Kana says exactly how the name is read, so the spelling comes from the kana table of the
/// Korean loanword rules for Japanese, not from lists: たなか 다나카, しょうた 쇼타, じゅんいち 준이치.
///
/// - The first sound of the name takes the plain letter (가, 다, 지); the same sound later takes the aspirated
///   one (카, 타, 치).
/// - Long vowels are not written: ゆうき 유키, おおたに 오타니. えい stays 에이. Two patterns keep a u that
///   is a sound of its own: まつうら 마쓰우라 and いのうえ 이노우에.
/// - ん is a final ㄴ and っ a final ㅅ: れん 렌, いっせい 잇세이.
/// - Kanji cannot be spelled, because one kanji name has several readings. The name screen asks for kana.
///
/// The same rules are in scripts/names/japanese_rules.py, where they were first written and tested.
extension NameSpelling {
    /// One beat of a Japanese name.
    struct Mora: Equatable {
        enum Kind { case sound, nasal, stop, long }
        var kind: Kind = .sound
        /// k, g, s, z, t, d, n, h, b, p, m, r, f, v, or nothing for a bare vowel.
        var consonant = ""
        /// y or w, or nothing.
        var glide = ""
        var vowel: Character = "a"
        /// Written with a small vowel (ティ, トゥ): the consonant keeps its plain sound.
        var plain = false

        var isBareVowel: Bool { kind == .sound && consonant.isEmpty && glide.isEmpty }
    }

    /// The name as kana or romaji says it, or nil when it is neither (a name in kanji, or Latin letters that are
    /// not romaji, such as Emma or Lisa).
    static func japanese(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let morae: [Mora]?
        if hasKana(trimmed) {
            morae = moraeFromKana(trimmed)
        } else {
            let key = romajiKey(trimmed)
            morae = key.isEmpty ? nil : moraeFromRomaji(key)
        }
        guard let morae, morae.contains(where: { $0.kind == .sound }) else { return nil }
        let spelled = hangulFromMorae(morae)
        return spelled.isEmpty ? nil : spelled
    }

    // MARK: Kana

    /// Katakana as hiragana, so one table serves both.
    static func hiragana(_ text: String) -> String {
        var out = String.UnicodeScalarView()
        for scalar in text.precomposedStringWithCanonicalMapping.unicodeScalars {
            if (0x30A1...0x30F6).contains(scalar.value), let shifted = Unicode.Scalar(scalar.value - 0x60) {
                out.append(shifted)
            } else {
                out.append(scalar)
            }
        }
        return String(out)
    }

    static func hasKana(_ text: String) -> Bool {
        hiragana(text).unicodeScalars.contains { (0x3041...0x3096).contains($0.value) }
    }

    private static let kanaTable: [Character: Mora] = {
        var table: [Character: Mora] = [:]
        let rows: [(String, String)] = [
            ("", "あいうえお"), ("k", "かきくけこ"), ("g", "がぎぐげご"), ("s", "さしすせそ"), ("z", "ざじずぜぞ"),
            ("t", "たちつてと"), ("d", "だぢづでど"), ("n", "なにぬねの"), ("h", "はひふへほ"), ("b", "ばびぶべぼ"),
            ("p", "ぱぴぷぺぽ"), ("m", "まみむめも"), ("r", "らりるれろ"),
        ]
        let vowels = Array("aiueo")
        for (consonant, row) in rows {
            for (index, kana) in row.enumerated() {
                table[kana] = Mora(consonant: consonant, vowel: vowels[index])
            }
        }
        table["や"] = Mora(glide: "y", vowel: "a")
        table["ゆ"] = Mora(glide: "y", vowel: "u")
        table["よ"] = Mora(glide: "y", vowel: "o")
        table["わ"] = Mora(glide: "w", vowel: "a")
        table["を"] = Mora(vowel: "o")
        table["ゔ"] = Mora(consonant: "v", vowel: "u")
        return table
    }()

    static func moraeFromKana(_ text: String) -> [Mora]? {
        var out: [Mora] = []
        for kana in hiragana(text) {
            if let mora = kanaTable[kana] {
                out.append(mora)
                continue
            }
            switch kana {
            case "ん":
                out.append(Mora(kind: .nasal))
            case "っ":
                out.append(Mora(kind: .stop))
            case "ー":
                out.append(Mora(kind: .long))
            case "ゃ", "ゅ", "ょ":
                guard let last = out.indices.last, out[last].kind == .sound else { return nil }
                out[last].glide = "y"
                out[last].vowel = kana == "ゃ" ? "a" : (kana == "ゅ" ? "u" : "o")
            case "ぁ", "ぃ", "ぅ", "ぇ", "ぉ":
                guard let last = out.indices.last, out[last].kind == .sound else { return nil }
                let vowel: Character
                switch kana {
                case "ぁ": vowel = "a"
                case "ぃ": vowel = "i"
                case "ぅ": vowel = "u"
                case "ぇ": vowel = "e"
                default: vowel = "o"
                }
                let before = out[last]
                if before.isBareVowel, before.vowel == "u" {
                    // うぃ, うぇ, うぉ
                    out[last].glide = "w"
                    out[last].vowel = vowel
                } else if before.consonant == "h", before.vowel == "u" {
                    // ふぁ
                    out[last].consonant = "f"
                    out[last].vowel = vowel
                } else if ["s", "z", "t"].contains(before.consonant), before.vowel == "i", vowel == "e" {
                    // しぇ, じぇ, ちぇ
                    out[last].glide = "y"
                    out[last].vowel = "e"
                } else {
                    // てぃ, でぃ, とぅ
                    out[last].vowel = vowel
                    out[last].plain = true
                }
            case " ", "　", "・":
                // The first word only.
                return out
            default:
                return nil
            }
        }
        return out
    }

    // MARK: Romaji

    /// First word only, lower case, accents removed, letters a to z and the apostrophe of Jun'ichi.
    static func romajiKey(_ raw: String) -> String {
        let word = raw.split(whereSeparator: { $0 == " " || $0 == "-" }).first.map(String.init) ?? ""
        let folded = word.folding(options: [.diacriticInsensitive, .caseInsensitive],
                                  locale: Locale(identifier: "en_US_POSIX")).lowercased()
        let kept = folded.map { $0 == "\u{2019}" ? Character("'") : $0 }.filter { ($0 >= "a" && $0 <= "z") || $0 == "'" }
        return String(kept.prefix(maxLetters))
    }

    private static let romajiTokens: [(String, String, String)] = [
        ("sh", "s", "y"), ("ch", "t", "y"), ("ts", "t", ""), ("j", "z", "y"),
        ("ky", "k", "y"), ("gy", "g", "y"), ("sy", "s", "y"), ("zy", "z", "y"), ("jy", "z", "y"),
        ("ty", "t", "y"), ("dy", "d", "y"), ("ny", "n", "y"), ("hy", "h", "y"), ("by", "b", "y"),
        ("py", "p", "y"), ("my", "m", "y"), ("ry", "r", "y"),
        ("k", "k", ""), ("g", "g", ""), ("s", "s", ""), ("z", "z", ""), ("t", "t", ""), ("d", "d", ""),
        ("n", "n", ""), ("h", "h", ""), ("b", "b", ""), ("p", "p", ""), ("m", "m", ""), ("r", "r", ""),
        ("f", "f", ""), ("v", "v", ""), ("y", "", "y"), ("w", "", "w"),
    ]

    /// Hepburn and the school spelling both (shi and si, tsu and tu, ja and zya). nil when a letter does not
    /// fit, which is how a name that is not Japanese is told apart.
    static func moraeFromRomaji(_ key: String) -> [Mora]? {
        let s = Array(key)
        var out: [Mora] = []
        var i = 0

        func at(_ k: Int) -> Character? { k < s.count ? s[k] : nil }
        func isVowel(_ c: Character?) -> Bool {
            guard let c else { return false }
            return "aiueo".contains(c)
        }
        func starts(_ token: String, _ k: Int) -> Bool {
            let letters = Array(token)
            guard k + letters.count <= s.count else { return false }
            return Array(s[k..<(k + letters.count)]) == letters
        }

        scan: while i < s.count {
            let c = s[i]
            let afterSound = out.last?.kind == .sound
            if isVowel(c) {
                out.append(Mora(vowel: c))
                i += 1
                continue
            }
            if c == "'" {
                i += 1
                continue
            }
            // oh before a consonant or the end is a long o: Ohtani.
            if c == "h", afterSound, out.last?.vowel == "o", !isVowel(at(i + 1)), at(i + 1) != "y" {
                i += 1
                continue
            }
            if c == "n" {
                let next = at(i + 1)
                if next == "'" {
                    out.append(Mora(kind: .nasal))
                    i += 2
                    continue
                }
                if next == nil || (!isVowel(next) && next != "y") {
                    out.append(Mora(kind: .nasal))
                    i += 1
                    continue
                }
                // Shin'ya and Jun'ichi are usually typed without the apostrophe.
                if next == "y", afterSound, isVowel(at(i + 2)) {
                    out.append(Mora(kind: .nasal))
                    i += 1
                    continue
                }
                if afterSound, starts("nichi", i) {
                    out.append(Mora(kind: .nasal))
                    i += 1
                    continue
                }
            }
            if c == "m", let next = at(i + 1), "bp".contains(next) {
                out.append(Mora(kind: .nasal))
                i += 1
                continue
            }
            // A doubled consonant, and tch, are the small っ.
            if "kstpgdzbjcf".contains(c), at(i + 1) == c || (c == "t" && starts("tch", i)) {
                out.append(Mora(kind: .stop))
                i += 1
                continue
            }
            for (token, consonant, glide) in romajiTokens where starts(token, i) {
                guard let vowel = at(i + token.count), isVowel(vowel) else { continue }
                var mora = Mora(consonant: consonant, glide: glide, vowel: vowel)
                switch token {
                case "sh", "ch", "j":
                    // shi, chi and ji are the plain し, ち, じ.
                    if vowel == "i" { mora.glide = "" }
                case "ts":
                    if vowel != "u" { return nil }
                case "f":
                    if vowel == "u" { mora.consonant = "h" }
                case "y":
                    if vowel == "i" || vowel == "e" { return nil }
                case "w":
                    if vowel == "u" { return nil }
                    if vowel == "o" { mora.glide = "" }
                default:
                    break
                }
                out.append(mora)
                i += token.count + 1
                continue scan
            }
            return nil
        }
        return out
    }

    // MARK: Beats to Hangul

    private static func kanaVowel(_ v: Character) -> Character {
        switch v {
        case "a": return "ㅏ"
        case "i": return "ㅣ"
        case "u": return "ㅜ"
        case "e": return "ㅔ"
        default: return "ㅗ"
        }
    }

    private static func kanaWithY(_ v: Character) -> Character {
        switch v {
        case "a": return "ㅑ"
        case "u": return "ㅠ"
        case "o": return "ㅛ"
        case "e": return "ㅖ"
        default: return "ㅣ"
        }
    }

    private static func kanaWithW(_ v: Character) -> Character {
        switch v {
        case "a": return "ㅘ"
        case "i": return "ㅟ"
        case "e": return "ㅞ"
        case "o": return "ㅝ"
        default: return "ㅜ"
        }
    }

    private static func kanaInitial(_ consonant: String) -> Character {
        switch consonant {
        case "k": return "ㅋ"
        case "g": return "ㄱ"
        case "s": return "ㅅ"
        case "z": return "ㅈ"
        case "t": return "ㅌ"
        case "d": return "ㄷ"
        case "n": return "ㄴ"
        case "h": return "ㅎ"
        case "b", "v": return "ㅂ"
        case "p", "f": return "ㅍ"
        case "m": return "ㅁ"
        case "r": return "ㄹ"
        default: return "ㅇ"
        }
    }

    static func hangulFromMorae(_ morae: [Mora]) -> String {
        // Long vowels are not written.
        var kept: [Mora] = []
        for (index, mora) in morae.enumerated() {
            if mora.kind == .long { continue }
            if mora.isBareVowel, let before = kept.last, before.kind == .sound {
                let next: Mora? = index + 1 < morae.count ? morae[index + 1] : nil
                let afterEi = mora.vowel == "i" && before.isBareVowel && kept.count >= 2
                    && kept[kept.count - 2].kind == .sound && kept[kept.count - 2].vowel == "e"
                let sameVowel = before.vowel == mora.vowel && !afterEi
                let longO = before.vowel == "o" && mora.vowel == "u"
                // Two places where a u after u or o is a sound of its own: つ + う (まつうら 마쓰우라)
                // and の + うえ (いのうえ 이노우에).
                let afterTsu = mora.vowel == "u" && before.consonant == "t" && before.glide.isEmpty
                    && before.vowel == "u" && !before.plain
                let beforeUe = mora.vowel == "u" && before.consonant == "n" && before.glide.isEmpty
                    && before.vowel == "o" && next?.isBareVowel == true && next?.vowel == "e"
                if (sameVowel || longO) && !afterTsu && !beforeUe { continue }
            }
            kept.append(mora)
        }

        var blocks: [(initial: Character, medial: Character, batchim: Character?)] = []
        for (index, mora) in kept.enumerated() {
            if mora.kind == .nasal {
                if let last = blocks.indices.last, blocks[last].batchim == nil {
                    blocks[last].batchim = "ㄴ"
                } else {
                    blocks.append(("ㅇ", "ㅡ", "ㄴ"))
                }
                continue
            }
            if mora.kind == .stop {
                if let last = blocks.indices.last, blocks[last].batchim == nil { blocks[last].batchim = "ㅅ" }
                continue
            }
            if mora.kind != .sound { continue }

            let first = index == 0
            let v = mora.vowel
            var initial = kanaInitial(mora.consonant)
            var medial = mora.glide == "y" ? kanaWithY(v) : (mora.glide == "w" ? kanaWithW(v) : kanaVowel(v))
            switch mora.consonant {
            case "k":
                initial = first ? "ㄱ" : "ㅋ"
            case "t":
                if mora.plain {
                    initial = "ㅌ"
                } else if mora.glide == "y" || v == "i" {
                    // 자, 주, 조 and 지 at the start; 차, 추, 초 and 치 later. No y is written.
                    initial = first ? "ㅈ" : "ㅊ"
                    medial = kanaVowel(v)
                } else if v == "u" {
                    initial = "ㅆ"
                    medial = "ㅡ"
                } else {
                    initial = first ? "ㄷ" : "ㅌ"
                }
            case "d":
                if !mora.plain, mora.glide == "y" || v == "i" {
                    initial = "ㅈ"
                    medial = kanaVowel(v)
                } else if !mora.plain, v == "u" {
                    initial = "ㅈ"
                    medial = "ㅡ"
                }
            case "z":
                // 자, 지, 주, 제, 조, and 즈 for ず.
                medial = kanaVowel(v)
                if mora.glide.isEmpty, v == "u" { medial = "ㅡ" }
            case "s":
                if mora.glide.isEmpty, v == "u" { medial = "ㅡ" }
            default:
                break
            }
            blocks.append((initial, medial, nil))
        }

        let composed = blocks.prefix(maxBlocks).compactMap {
            Syllable.compose(Syllable.Parts(initial: $0.initial, medial: $0.medial, batchim: $0.batchim))
        }
        return String(composed)
    }
}
