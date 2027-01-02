import XCTest
@testable import ObangKit

final class ObangKitTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    func testFortyLettersInFiveFamiliesAndVowels() {
        XCTAssertEqual(Hangul.all.count, 40)
        XCTAssertEqual(Hangul.consonants.count, 19)
        XCTAssertEqual(Hangul.vowels.count, 21)
        XCTAssertEqual(Set(Hangul.all.map(\.char)).count, 40)
        XCTAssertEqual(Set(Hangul.columns.flatMap { $0 }), Set(Hangul.consonants.map(\.char)))
        XCTAssertEqual(Set(Hangul.vowelOrder), Set(Hangul.vowels.map(\.char)))
        XCTAssertEqual(Hangul.roots.count, 5)
        for root in Hangul.roots {
            XCTAssertEqual(Hangul.jamo(root)?.isRoot, true)
        }
        for (index, column) in Hangul.columns.enumerated() {
            XCTAssertEqual(column.first, Hangul.roots[index])
            XCTAssertEqual(Set(column.compactMap { Hangul.jamo($0)?.family }).count, 1)
        }
    }

    func testEveryLetterHasStrokesAndANote() {
        for jamo in Hangul.all {
            XCTAssertFalse(Glyph.strokes(jamo.char).isEmpty, "no strokes for \(jamo.char)")
            let note = Hangul.note(jamo.char)
            XCTAssertFalse(note.key.isEmpty, "no note for \(jamo.char)")
            for lang in Lang.allCases where lang != .en {
                XCTAssertNotNil(Catalog.translation(of: note.key, in: lang), "no \(lang.rawValue) note for \(jamo.char)")
            }
            XCTAssertFalse(jamo.roman.isEmpty)
        }
        XCTAssertEqual(Glyph.strokes("ㅂ").count, 4)
        XCTAssertEqual(Glyph.strokes("ㄲ").count, 2)
    }

    func testComposeAndDecompose() {
        XCTAssertEqual(Syllable.compose(Syllable.Parts(initial: "ㅋ", medial: "ㅓ")), "커")
        XCTAssertEqual(Syllable.compose(Syllable.Parts(initial: "ㅎ", medial: "ㅏ", batchim: "ㄴ")), "한")
        XCTAssertEqual(Syllable.decompose("글"), Syllable.Parts(initial: "ㄱ", medial: "ㅡ", batchim: "ㄹ"))
        XCTAssertNil(Syllable.decompose("a"))
        XCTAssertNil(Syllable.decompose("ㄱ"))
        for block in "가힣뷁서울한국" {
            let parts = Syllable.decompose(block)
            XCTAssertNotNil(parts)
            XCTAssertEqual(parts.flatMap(Syllable.compose), block)
        }
        XCTAssertEqual(Syllable.layout(for: "ㅏ"), .sideBySide)
        XCTAssertEqual(Syllable.layout(for: "ㅗ"), .stacked)
        XCTAssertEqual(Syllable.layout(for: "ㅘ"), .sideBySide)
    }

    func testRomanization() {
        XCTAssertEqual(Syllable.roman(of: "커"), "keo")
        XCTAssertEqual(Word("커피", "coffee").roman, "keopi")
        XCTAssertEqual(Word("서울", "Seoul").roman, "seoul")
        XCTAssertEqual(Word("한글", "Hangul").roman, "hangeul")
        XCTAssertEqual(Word("밥", "rice").roman, "bap")
        XCTAssertEqual(Hangul.spoken("ㄱ"), "가")
        XCTAssertEqual(Hangul.spoken("ㅑ"), "야")
        XCTAssertEqual(Hangul.spokenRoman("ㅋ"), "ka")
    }

    func testCourseTeachesEveryLetterOnce() {
        let taught = Course.lessons.flatMap(\.newLetters)
        XCTAssertEqual(taught.count, 40)
        XCTAssertEqual(Set(taught), Set(Hangul.all.map(\.char)))
        XCTAssertEqual(Course.lessons.map(\.day), Array(1...Course.days))
    }

    func testFreeDaysCoverTheFiveRootsAndSixBasicVowels() {
        let free = Set(Course.lessons.filter { !Course.needsFull(day: $0.day) }.flatMap(\.newLetters))
        XCTAssertTrue(free.isSuperset(of: Hangul.roots))
        XCTAssertTrue(free.isSuperset(of: Array("ㅏㅓㅗㅜㅡㅣ")))
        XCTAssertEqual(free.count, 13)
        XCTAssertFalse(Course.needsFull(day: 2))
        XCTAssertTrue(Course.needsFull(day: 3))
    }

    func testEveryStepUsesOnlyLettersAlreadyIntroduced() {
        var known = Set<Character>()
        for lesson in Course.lessons {
            for step in lesson.steps {
                switch step {
                case .meet(let char):
                    XCTAssertTrue(lesson.newLetters.contains(char), "\(char) is met on day \(lesson.day) but not listed as new")
                    known.insert(char)
                case .derive(let derivation):
                    XCTAssertTrue(known.contains(derivation.from), "\(derivation.to) grows from \(derivation.from) before it is known")
                    XCTAssertTrue(lesson.newLetters.contains(derivation.to))
                    known.insert(derivation.to)
                case .build(let word), .read(let word):
                    for letter in Syllable.letters(in: word.hangul) {
                        XCTAssertTrue(known.contains(letter), "\(word.hangul) on day \(lesson.day) uses \(letter) too early")
                    }
                    XCTAssertFalse(word.blocks.isEmpty)
                case .write(let char), .recall(let char):
                    XCTAssertTrue(known.contains(char))
                case .info:
                    break
                }
            }
            XCTAssertTrue(known.isSuperset(of: lesson.newLetters), "day \(lesson.day) lists a letter it never shows")
        }
    }

    func testDerivationsPointAtRealStrokes() {
        for derivation in Course.derivations {
            let strokes = Glyph.strokes(derivation.to)
            XCTAssertFalse(derivation.added.isEmpty)
            XCTAssertTrue(derivation.added.allSatisfy { $0 < strokes.count })
            XCTAssertTrue(derivation.added.count < strokes.count)
            XCTAssertEqual(Hangul.jamo(derivation.to)?.parent, derivation.from)
        }
    }

    func testQuestionOptions() {
        for word in Course.allWords {
            let options = Course.romanOptions(for: word, pool: Course.words(through: 2))
            XCTAssertEqual(options.count, 3)
            XCTAssertEqual(options.first, word.roman)
            XCTAssertEqual(Set(options).count, 3)
        }
        for jamo in Hangul.all {
            let options = Course.soundOptions(for: jamo.char)
            XCTAssertEqual(options.count, 3)
            XCTAssertEqual(Set(options).count, 3)
        }
    }

    func testPacks() {
        XCTAssertEqual(Course.packs.count, 3)
        for pack in Course.packs {
            XCTAssertEqual(pack.words.count, 8)
            for word in pack.words {
                XCTAssertEqual(word.blocks.count, word.hangul.count, "\(word.hangul) has something that is not a block")
            }
        }
    }

    func testUsualNameSpellings() {
        XCTAssertEqual(NameSpelling.hangul(for: "Sofia"), "소피아")
        XCTAssertEqual(NameSpelling.hangul(for: "  sofía "), "소피아")
        XCTAssertEqual(NameSpelling.hangul(for: "JOSÉ"), "호세")
        XCTAssertEqual(NameSpelling.hangul(for: "Emma Smith"), "엠마")
        XCTAssertEqual(NameSpelling.hangul(for: "민지"), "민지")
        XCTAssertNil(NameSpelling.hangul(for: ""))
        XCTAssertNil(NameSpelling.hangul(for: "123"))
    }

    func testSpanishReadingsAreUsedOnlyInSpanish() {
        XCTAssertEqual(NameSpelling.hangul(for: "David"), "데이비드")
        XCTAssertEqual(NameSpelling.hangul(for: "David", spanish: true), "다비드")
        XCTAssertEqual(NameSpelling.hangul(for: "Julia", spanish: true), "훌리아")
        XCTAssertEqual(NameSpelling.hangul(for: "Hugo", spanish: false), "휴고")
        XCTAssertEqual(NameSpelling.hangul(for: "Óscar", spanish: true), "오스카르")
        XCTAssertEqual(NameSpelling.hangul(for: "Ángel", spanish: true), "앙헬")
        // A name said the same way in both languages has one spelling.
        XCTAssertEqual(NameSpelling.hangul(for: "Sofía", spanish: true), "소피아")
        XCTAssertEqual(NameSpelling.hangul(for: "Guadalupe"), "과달루페")
        XCTAssertEqual(NameSpelling.hangul(for: "Guadalupe", spanish: true), "과달루페")
    }

    /// Every word shown with a reading must read the way Korean is romanized as a whole word, so a learner
    /// never sees a spelling that the letter-by-letter rule gets wrong (a final consonant carried over to a
    /// following vowel, as in 떡볶이).
    func testNoWordCarriesAFinalConsonantIntoAVowel() {
        for word in Course.allWords {
            let blocks = word.blocks
            for (a, b) in zip(blocks, blocks.dropFirst()) where a.batchim != nil && b.initial == "ㅇ" {
                // ㅇ and ㄴ, ㅁ, ㄹ read the same either way in this teaching romanization (서울, 편의점).
                XCTAssertTrue("ㅇㄴㅁㄹ".contains(a.batchim ?? " "), "\(word.hangul): \(word.roman)")
            }
        }
    }

    func testNameListsAreWellFormed() {
        var seen: Set<String> = []
        var count = 0
        for list in NameLists.base + [NameLists.spanishReadings] {
            let isBase = list != NameLists.spanishReadings
            for pair in NameSpelling.pairs(list) {
                count += 1
                XCTAssertTrue(pair.key.allSatisfy { $0 >= "a" && $0 <= "z" }, pair.key)
                XCTAssertLessThanOrEqual(pair.key.count, NameSpelling.maxLetters, pair.key)
                XCTAssertFalse(pair.hangul.isEmpty, pair.key)
                XCTAssertTrue(pair.hangul.allSatisfy { Syllable.isBlock($0) }, "\(pair.key)=\(pair.hangul)")
                XCTAssertLessThanOrEqual(pair.hangul.count, NameSpelling.maxBlocks, pair.key)
                // A name is on one list only, so no spelling silently replaces another.
                if isBase { XCTAssertTrue(seen.insert(pair.key).inserted, "twice: \(pair.key)") }
            }
        }
        XCTAssertGreaterThan(count, 800)
        // The long list built from how names are said: well formed, and never a name a checked list has.
        var sounded = 0
        for pair in NameSpelling.pairs(NameLists.bySound) {
            sounded += 1
            XCTAssertTrue(pair.key.allSatisfy { $0 >= "a" && $0 <= "z" }, pair.key)
            XCTAssertLessThanOrEqual(pair.key.count, NameSpelling.maxLetters, pair.key)
            XCTAssertTrue(pair.hangul.allSatisfy { Syllable.isBlock($0) }, "\(pair.key)=\(pair.hangul)")
            XCTAssertFalse(pair.hangul.isEmpty, pair.key)
            XCTAssertLessThanOrEqual(pair.hangul.count, NameSpelling.maxBlocks, pair.key)
            XCTAssertTrue(seen.insert(pair.key).inserted, "on two lists: \(pair.key)")
        }
        XCTAssertGreaterThan(sounded, 2500)
        // A Spanish reading is only worth listing when it differs from the spelling used in English.
        for pair in NameSpelling.pairs(NameLists.spanishReadings) {
            XCTAssertTrue(seen.contains(pair.key), "no English entry for \(pair.key)")
            XCTAssertNotEqual(NameSpelling.hangul(for: pair.key), pair.hangul, pair.key)
            XCTAssertEqual(NameSpelling.hangul(for: pair.key, spanish: true), pair.hangul, pair.key)
        }
    }

    /// The Spanish rules and the Spanish lists were written separately. Where they disagree, one is wrong,
    /// apart from names that are not spelled the Spanish way.
    func testSpanishRulesAgreeWithTheSpanishLists() {
        let notSpanishSpelling: Set<String> = ["christian", "xavier", "brian", "christopher"]
        for list in [NameLists.spanishOrigin, NameLists.spanishReadings] {
            for pair in NameSpelling.pairs(list) where !notSpanishSpelling.contains(pair.key) {
                XCTAssertEqual(NameSpelling.transliterateSpanish(pair.key), pair.hangul, pair.key)
            }
        }
    }

    func testSpanishNamesSpelledBySound() {
        XCTAssertEqual(NameSpelling.transliterateSpanish("guillermo"), "기예르모")
        XCTAssertEqual(NameSpelling.transliterateSpanish("guadalupe"), "과달루페")
        XCTAssertEqual(NameSpelling.transliterateSpanish("hector"), "엑토르")
        XCTAssertEqual(NameSpelling.transliterateSpanish("concepcion"), "콘셉시온")
        XCTAssertEqual(NameSpelling.transliterateSpanish("maximiliano"), "막시밀리아노")
        XCTAssertEqual(NameSpelling.transliterateSpanish("angelica"), "앙헬리카")
        XCTAssertEqual(NameSpelling.transliterateSpanish("isaac"), "이사크")
        XCTAssertEqual(NameSpelling.transliterateSpanish("abraham"), "아브라암")
        // Names on no list, spelled by the rules when the app is in Spanish.
        XCTAssertEqual(NameSpelling.hangul(for: "Horacio", spanish: true), "오라시오")
        XCTAssertEqual(NameSpelling.hangul(for: "Rigoberto", spanish: true), "리고베르토")
        XCTAssertEqual(NameSpelling.hangul(for: "Begoña", spanish: true), "베고냐")
        XCTAssertEqual(NameSpelling.hangul(for: "Núñez", spanish: true), "누녜스")
        // An English name keeps its list spelling in Spanish unless a Spanish reading is listed.
        XCTAssertEqual(NameSpelling.hangul(for: "Kevin", spanish: true), "케빈")
        XCTAssertEqual(NameSpelling.hangul(for: "Jennifer", spanish: true), "제니퍼")
        XCTAssertEqual(NameSpelling.hangul(for: "Paula"), "폴라")
        XCTAssertEqual(NameSpelling.hangul(for: "Paula", spanish: true), "파울라")
    }

    func testTheLanguageIsPickedAsThePhoneWould() {
        XCTAssertEqual(Lang.pick(["es-MX", "en-US"]), .es)
        XCTAssertEqual(Lang.pick(["en-GB", "es-ES"]), .en)
        // The first preferred language the app is written in, not only the first in the list.
        XCTAssertEqual(Lang.pick(["fr-FR", "es-419", "en"]), .es)
        XCTAssertEqual(Lang.pick(["ja-JP", "en-US"]), .ja)
        XCTAssertEqual(Lang.pick(["pt-BR", "en"]), .pt)
        XCTAssertEqual(Lang.pick(["pt-PT"]), .pt)
        XCTAssertEqual(Lang.pick(["de-DE"]), .en)
        XCTAssertEqual(Lang.pick([]), .en)
        // A language is matched by its own code, not by a word that starts the same way.
        XCTAssertEqual(Lang.pick(["est"]), .en)
        for lang in Lang.allCases {
            XCTAssertEqual(Lang.pick([lang.rawValue]), lang)
            // The usage counts take two or three lower-case letters.
            XCTAssertTrue((2...3).contains(lang.code.count) && lang.code.allSatisfy { $0 >= "a" && $0 <= "z" })
        }
    }

    /// The kana table of the Korean loanword rules for Japanese. The same cases pass in
    /// scripts/names/japanese_rules.py, where the rules were first written.
    func testAJapaneseNameIsSpelledFromItsKana() {
        let cases = """
        たなか=다나카 さくら=사쿠라 はると=하루토 ゆい=유이 しょうた=쇼타 ゆうき=유키 けいこ=게이코 りょう=료
        じゅんいち=준이치 しんや=신야 てつや=데쓰야 ちひろ=지히로 つばさ=쓰바사 かずき=가즈키 みづき=미즈키
        ふみや=후미야 きょうこ=교코 いっせい=잇세이 てっぺい=뎃페이 れん=렌 こうへい=고헤이 とおる=도루 まあや=마야
        けいいち=게이이치 おおたに=오타니 あつし=아쓰시 しゅん=슌 じゅり=주리 あおい=아오이 だいすけ=다이스케
        サクラ=사쿠라 エマ=에마 ジョン=존 ティナ=티나 ソフィア=소피아 ユーキ=유키 ウィル=위루 シェリー=셰리
        Tanaka=다나카 Shota=쇼타 Shouta=쇼타 Syouta=쇼타 Yuki=유키 Yuuki=유키 Yūki=유키 Keiko=게이코 Ryo=료
        Junichi=준이치 Jun'ichi=준이치 Shinya=신야 Tetsuya=데쓰야 Chihiro=지히로 Tsubasa=쓰바사 Kyoko=교코
        Issei=잇세이 Teppei=뎃페이 Kohei=고헤이 Tooru=도루 Ohtani=오타니 Jumpei=준페이 Junpei=준페이 Kenta=겐타
        Daichi=다이치 Keiichi=게이이치 Shinichiro=신이치로 Naomi=나오미 Anna=안나 Takeshi=다케시 Matcha=맛차
        いのうえ=이노우에 Inoue=이노우에 まつうら=마쓰우라 Matsuura=마쓰우라 こうえい=고에이 ふじい=후지
        すずき=스즈키 たかはし=다카하시 さとう=사토 Kentarou=겐타로 Shimbashi=신바시 Honma=혼마
        """
        for pair in cases.split(whereSeparator: { $0 == " " || $0 == "\n" }) {
            let sides = pair.split(separator: "=")
            XCTAssertEqual(NameSpelling.hangul(for: String(sides[0]), reading: .japanese), String(sides[1]), String(pair))
        }
        // Latin letters that are not romaji are a name from elsewhere and go the usual way, by the lists.
        XCTAssertNil(NameSpelling.japanese("Emma"))
        XCTAssertNil(NameSpelling.japanese("Lisa"))
        XCTAssertNil(NameSpelling.japanese("George"))
        XCTAssertEqual(NameSpelling.hangul(for: "Emma", reading: .japanese), "엠마")
        XCTAssertEqual(NameSpelling.hangul(for: "Lisa", reading: .japanese), "리사")
        // Kanji has no single reading, so it is not spelled; the name screen asks for kana.
        XCTAssertNil(NameSpelling.hangul(for: "山田", reading: .japanese))
        XCTAssertNil(NameSpelling.hangul(for: "山田はると", reading: .japanese))
        // Kana is only read as Japanese by a reader of Japanese.
        XCTAssertNil(NameSpelling.hangul(for: "さくら", reading: .english))
        // The first word only, as for every name.
        XCTAssertEqual(NameSpelling.hangul(for: "はると たなか", reading: .japanese), "하루토")
    }

    /// The Korean loanword rules for Portuguese, in their Brazilian form. The same cases pass in
    /// scripts/names/portuguese_rules.py, where the rules were first written.
    func testAPortugueseNameIsSpelledByItsOwnRules() {
        let cases = """
        Pedro=페드루 Paulo=파울루 Gabriel=가브리에우 Rafael=하파에우 Miguel=미게우 Lucas=루카스 Matheus=마테우스
        Guilherme=길례르미 Felipe=펠리피 Gustavo=구스타부 Rodrigo=호드리구 Bruno=브루누 Thiago=치아구 Tiago=치아구
        Leonardo=레오나르두 Eduardo=에두아르두 Vinícius=비니시우스 Henrique=엔히키 Caio=카이우 Diego=지에구
        Daniel=다니에우 Marcelo=마르셀루 André=안드레 Luiz=루이스 Carlos=카를루스 Fernando=페르난두 Ricardo=히카르두
        Roberto=호베르투 Maria=마리아 Ana=아나 Júlia=줄리아 Beatriz=베아트리스 Larissa=라리사 Camila=카밀라
        Letícia=레치시아 Mariana=마리아나 Gabriela=가브리엘라 Amanda=아만다 Fernanda=페르난다 Patrícia=파트리시아
        Aline=알리니 Jéssica=제시카 Vitória=비토리아 Isabela=이자벨라 Alice=알리시 Helena=엘레나 Valentina=발렌치나
        Sophia=소피아 Laura=라우라 Heloísa=엘로이자 Luiza=루이자 Cecília=세실리아 Giovanna=지오바나 Raquel=하케우
        Renata=헤나타 Rosa=호자 Sérgio=세르지우 Jorge=조르지 José=조제 Joaquim=조아킹 Antônio=안토니우
        Francisco=프란시스쿠 Marcos=마르쿠스 Arthur=아르투르 Davi=다비 Bernardo=베르나르두 Heitor=에이토르
        Samuel=사무에우 Neymar=네이마르 Pelé=펠레 Ronaldinho=호나우지뉴 Ronaldo=호나우두 Romário=호마리우
        Sócrates=소크라치스 Garrincha=가힌샤 Silva=시우바 Santos=산투스 Xavier=샤비에르 Alexandre=알레샨드리
        Vicente=비센치 Robson=호브송 William=윌리앙 Cláudia=클라우지아 Carla=카를라 Tatiana=타치아나 Ester=이스테르
        Raul=하울 Israel=이즈하에우 Yuri=유리 Thaís=타이스 Moisés=모이제스 Jesus=제주스 Cauã=카우앙 Gisele=지젤리
        Carvalho=카르발류 Cunha=쿠냐 Ferreira=페헤이라 Sousa=소자 Fernandes=페르난지스 Domingos=도밍구스
        Ângelo=안젤루 Léo=레우 Noah=노아 Kevin=케빙 Enzo=엔주 Victor=빅토르 Isaac=이자크 Guimarães=기마랑이스
        Gomes=고메스 Lopes=로페스 Neves=네베스 Chaves=샤베스 Alves=아우베스 Gonçalves=곤사우베스 Esteves=이스테베스
        Soares=소아리스 Mendes=멘지스 Dias=지아스 Marcos=마르쿠스
        """
        for pair in cases.split(whereSeparator: { $0 == " " || $0 == "\n" }) {
            let sides = pair.split(separator: "=")
            XCTAssertEqual(NameSpelling.hangul(for: String(sides[0]), reading: .portuguese), String(sides[1]), String(pair))
        }
        // The accent that keeps a last e is often left out; these names are listed.
        XCTAssertEqual(NameSpelling.hangul(for: "Jose", reading: .portuguese), "조제")
        XCTAssertEqual(NameSpelling.hangul(for: "Andre", reading: .portuguese), "안드레")
        XCTAssertEqual(NameSpelling.hangul(for: "João", reading: .portuguese), "주앙")
        XCTAssertEqual(NameSpelling.hangul(for: "Joao", reading: .portuguese), "주앙")
        // The checked lists hold other languages' readings of the same letters, and are not used here.
        XCTAssertEqual(NameSpelling.hangul(for: "Pedro", reading: .spanish), "페드로")
        XCTAssertEqual(NameSpelling.hangul(for: "Daniel", reading: .english), "다니엘")
        for pair in NameSpelling.pairs(NameLists.portugueseReadings) {
            XCTAssertTrue(pair.key.allSatisfy { $0 >= "a" && $0 <= "z" }, pair.key)
            XCTAssertTrue(pair.hangul.allSatisfy { Syllable.isBlock($0) }, pair.key)
            XCTAssertLessThanOrEqual(pair.hangul.count, NameSpelling.maxBlocks, pair.key)
            XCTAssertEqual(NameSpelling.hangul(for: pair.key, reading: .portuguese), pair.hangul, pair.key)
        }
    }

    func testTextIsLookedUpByItsEnglishForm() {
        XCTAssertEqual(Catalog.text("One stroke", in: .en), "One stroke")
        XCTAssertEqual(Catalog.text("One stroke", in: .es), "Un trazo")
        XCTAssertEqual(Line("One stroke").text(in: .es), "Un trazo")
        // A word meaning is looked up in its own table.
        XCTAssertEqual(Word("키", "key").meaning.text(in: .es), "llave")
        XCTAssertEqual(Word("키", "key").meaning.text(in: .en), "key")
        // A text no table has is shown in English; an empty text stays empty.
        XCTAssertEqual(Catalog.text("No table has this.", in: .es), "No table has this.")
        XCTAssertEqual(Line("").text(in: .es), "")
        // Numbered places are filled in order, wherever the translation puts them.
        XCTAssertEqual(Catalog.text("Day {0} · 4 min", in: .es, args: [3]), "Día 3 · 4 min")
        XCTAssertEqual(Catalog.fill("{1} before {0}", ["a", 2]), "2 before a")
    }

    func testEveryTableKeepsTheNumberedPlacesOfItsKeys() {
        for lang in Lang.allCases where lang != .en {
            guard let table = Catalog.tables[lang] else { return XCTFail("no table for \(lang.rawValue)") }
            XCTAssertGreaterThan(table.text.count, 150, lang.rawValue)
            XCTAssertGreaterThan(table.words.count, 60, lang.rawValue)
            for (key, value) in table.text.merging(table.words, uniquingKeysWith: { first, _ in first }) {
                XCTAssertFalse(value.isEmpty, "\(lang.rawValue): \(key)")
                XCTAssertEqual(Catalog.places(in: value), Catalog.places(in: key), "\(lang.rawValue): \(key)")
            }
            // Every word of the course has a meaning in this language.
            for word in Course.allWords {
                XCTAssertNotNil(Catalog.translation(of: word.meaning.key, in: lang, kind: .word), word.hangul)
            }
        }
    }

    func testANameIsReadInTheLanguageOfItsReader() {
        XCTAssertEqual(Lang.en.nameReading, .english)
        XCTAssertEqual(Lang.es.nameReading, .spanish)
        XCTAssertEqual(Lang.ja.nameReading, .japanese)
        XCTAssertEqual(Lang.pt.nameReading, .portuguese)
        XCTAssertEqual(NameSpelling.hangul(for: "David", reading: .english), "데이비드")
        XCTAssertEqual(NameSpelling.hangul(for: "David", reading: .spanish), "다비드")
        for reading in NameReading.allCases {
            // Every way of reading spells this name the same and accepts a name typed in Korean.
            XCTAssertEqual(NameSpelling.hangul(for: "Sofia", reading: reading), "소피아")
            XCTAssertEqual(NameSpelling.hangul(for: "민지", reading: reading), "민지")
            XCTAssertNil(NameSpelling.hangul(for: "", reading: reading))
        }
    }

    func testTheLongListComesLastAndOnlyInEnglish() {
        // On the long list only.
        XCTAssertEqual(NameSpelling.hangul(for: "Kathleen"), "캐슬린")
        XCTAssertEqual(NameSpelling.hangul(for: "Kathleen", spanish: true), NameSpelling.transliterateSpanish("kathleen"))
        // A checked list wins over the rules and is used in both languages.
        XCTAssertEqual(NameSpelling.hangul(for: "Mabel"), "메이블")
        XCTAssertEqual(NameSpelling.hangul(for: "Mabel", spanish: true), "메이블")
    }

    func testEnglishRulesForNamesOnNoList() {
        // Letters that are written but not said.
        XCTAssertEqual(NameSpelling.transliterate("knox"), "녹스")
        XCTAssertEqual(NameSpelling.transliterate("rhett"), "렛")
        XCTAssertEqual(NameSpelling.transliterate("nadine"), "나딘")
        XCTAssertEqual(NameSpelling.transliterate("blanche"), "블란치")
        // A silent e after y, and the soft c before it.
        XCTAssertEqual(NameSpelling.transliterate("clyde"), "클라이드")
        XCTAssertEqual(NameSpelling.transliterate("bryce"), "브라이스")
        // An e that is said.
        XCTAssertEqual(NameSpelling.transliterate("andre"), "안드레")
        XCTAssertEqual(NameSpelling.transliterate("christa"), "크리스타")
        XCTAssertEqual(NameSpelling.transliterate("thad"), "사드")
        XCTAssertEqual(NameSpelling.transliterate("persephone"), "퍼세포네")
        // A doubled letter at the end is said once.
        XCTAssertEqual(NameSpelling.transliterate("oaklynn"), "오클린")
        XCTAssertEqual(NameSpelling.transliterate("estelle"), "에스텔")
        XCTAssertEqual(NameSpelling.transliterate("anna"), "안나")
        // Endings of newer names.
        XCTAssertEqual(NameSpelling.transliterate("wrenley"), "렌리")
        XCTAssertEqual(NameSpelling.transliterate("everleigh"), "에벌리")
        XCTAssertEqual(NameSpelling.transliterate("zayden"), "제이든")
        XCTAssertEqual(NameSpelling.transliterate("jaxson"), "작슨")
        XCTAssertEqual(NameSpelling.transliterate("greer"), "그리어")
        XCTAssertEqual(NameSpelling.transliterate("zephyr"), "제퍼")
        XCTAssertEqual(NameSpelling.transliterate("ledger"), "레저")
    }

    /// Not a check of correctness: prints how the sound rules spell names that are on no list, in both
    /// languages, so the output can be read in the CI log and reviewed by a person. The English names are a
    /// random draw from the names of the United States rankings that no list has yet.
    func testPrintsRuleSpellingsForReview() {
        let english = ["alisson", "allisson", "amirah", "braedon", "brandee", "brandin", "charlee",
                       "christion", "davian", "diya", "jahiem", "jahir", "jaleesa", "jalynn", "jarret", "jase",
                       "jeramie", "joana", "joshuah", "kaeden", "kandace", "kanisha", "katheryn", "keandre",
                       "keenen", "kerrie", "keyon", "khiry", "kyara", "markita", "mikala", "mychal", "natalya",
                       "nery", "neveah", "odalis", "payten", "racquel", "rhianna", "shatara", "shavon",
                       "shyheim", "tamra", "taurean", "tegan", "treyton", "tyreese", "yadiel"]
        let spanish = ["adan", "anahi", "aldo", "baltazar", "camilo", "citlali", "dayana", "eloy", "fausto", "genaro",
                       "heriberto", "horacio", "itzel", "jacinto", "lazaro", "lisandro", "macario", "nayeli", "nicanor",
                       "pascual", "refugio", "reynaldo", "rigoberto", "rosendo", "socorro", "tadeo", "ubaldo",
                       "wenceslao", "xochitl", "yahir", "yaretzi", "zacarias"]
        var listed: Set<String> = []
        for list in NameLists.base + [NameLists.bySound] {
            for pair in NameSpelling.pairs(list) { listed.insert(pair.key) }
        }
        for (tag, names, inSpanish) in [("EN", english, false), ("ES", spanish, true)] {
            for name in names {
                // The sample only says something about the rules while its names are on no list.
                if !inSpanish { XCTAssertFalse(listed.contains(name), "\(name) is on a list now") }
                let spelled = NameSpelling.hangul(for: name, spanish: inSpanish) ?? ""
                print("REVIEW-NAME-\(tag) \(name)=\(spelled)")
                XCTAssertFalse(spelled.isEmpty, name)
                XCTAssertTrue(spelled.allSatisfy { Syllable.isBlock($0) }, "\(name) gave \(spelled)")
                XCTAssertLessThanOrEqual(spelled.count, NameSpelling.maxBlocks)
            }
        }
    }

    func testTheSealCountsItsLettersAsLearned() {
        var progress = LearnerProgress()
        progress.setName(" Sofia ", hangul: "소피아", now: start)
        XCTAssertEqual(progress.name, "Sofia")
        XCTAssertEqual(progress.learnedCount, 6)
        progress.finishLesson(day: 1, now: start)
        // Day 1 teaches ㄱ ㅏ ㅋ ㅣ ㅓ ㅍ; ㅏ, ㅣ and ㅍ were already in the name.
        XCTAssertEqual(progress.learnedCount, 9)
        XCTAssertEqual(progress.completedLessons, 1)
        XCTAssertEqual(progress.nextDay, 2)
    }

    func testLettersRunLowOnInkAndComeBack() {
        var progress = LearnerProgress()
        progress.finishLesson(day: 1, now: start)
        XCTAssertTrue(progress.lowOnInk(now: start).isEmpty)
        let nextDay = start.addingTimeInterval(20 * 3600)
        XCTAssertEqual(progress.lowOnInk(now: nextDay).count, 6)
        progress.recordReview("ㄱ", success: true, now: nextDay)
        XCTAssertFalse(progress.isLowOnInk("ㄱ", now: nextDay))
        XCTAssertFalse(progress.isLowOnInk("ㄱ", now: nextDay.addingTimeInterval(2 * 86_400)))
        XCTAssertTrue(progress.isLowOnInk("ㄱ", now: nextDay.addingTimeInterval(3 * 86_400)))
        progress.recordReview("ㅋ", success: false, now: nextDay)
        XCTAssertFalse(progress.isLowOnInk("ㅋ", now: nextDay))
        XCTAssertTrue(progress.isLowOnInk("ㅋ", now: nextDay.addingTimeInterval(86_400)))
        XCTAssertEqual(progress.practiceLetters(now: nextDay, limit: 4).count, 4)
        XCTAssertEqual(progress.practiceLetters(now: start, limit: 8).count, 6)
    }

    func testDaysAreFinishedInOrder() {
        var progress = LearnerProgress()
        progress.finishLesson(day: 2, now: start)
        XCTAssertEqual(progress.completedLessons, 0)
        for day in 1...Course.days { progress.finishLesson(day: day, now: start) }
        XCTAssertEqual(progress.completedLessons, 7)
        XCTAssertNil(progress.nextDay)
        XCTAssertEqual(progress.currentDay, 7)
        XCTAssertEqual(progress.learnedCount, 40)
        XCTAssertNotNil(progress.reminderWord())
    }

    func testProgressSurvivesSaving() throws {
        var progress = LearnerProgress()
        progress.setName("Mina", hangul: "미나", now: start)
        progress.finishLesson(day: 1, now: start)
        progress.reminderHour = 20
        let data = try JSONEncoder().encode(progress)
        XCTAssertEqual(try JSONDecoder().decode(LearnerProgress.self, from: data), progress)
    }

    func testTracingFollowsAStroke() {
        let stroke = Glyph.strokes("ㄱ")[0]
        let samples = Glyph.samples(stroke)
        XCTAssertEqual(samples.first, stroke.first)
        XCTAssertEqual(samples.last, stroke.last)
        XCTAssertGreaterThan(samples.count, 10)
        var progress = 0
        for point in samples {
            progress = Glyph.advance(progress, along: samples, to: point, tolerance: 8)
        }
        XCTAssertEqual(progress, samples.count)
        XCTAssertEqual(Glyph.advance(0, along: samples, to: Pt(x: 78, y: 84)), 0)
        XCTAssertEqual(Glyph.advance(0, along: [], to: Pt(x: 0, y: 0)), 0)
    }
}
