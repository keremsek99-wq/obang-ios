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
            XCTAssertFalse(Hangul.note(jamo.char).en.isEmpty, "no note for \(jamo.char)")
            XCTAssertFalse(Hangul.note(jamo.char).es.isEmpty, "no Spanish note for \(jamo.char)")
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
        XCTAssertEqual(Word("커피", "coffee", "café").roman, "keopi")
        XCTAssertEqual(Word("서울", "Seoul", "Seúl").roman, "seoul")
        XCTAssertEqual(Word("한글", "Hangul", "hangul").roman, "hangeul")
        XCTAssertEqual(Word("밥", "rice", "arroz").roman, "bap")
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

    /// Not a check of correctness: prints how the sound rules spell names that are not on the list,
    /// so the output can be read in the CI log and reviewed by a person.
    func testPrintsRuleSpellingsForReview() {
        let names = ["aaron", "adrian", "alan", "albert", "amanda", "angela", "arthur", "barbara", "bella", "brandon",
                     "bruno", "carla", "cesar", "claire", "cristina", "dylan", "edgar", "elias", "erika", "esteban",
                     "felipe", "frank", "gloria", "hector", "ian", "irene", "isaac", "ivy", "jasmine", "jason",
                     "joel", "jonathan", "karla", "kyle", "lorena", "megan", "monica", "nathan", "nicole", "nora",
                     "olga", "owen", "patricia", "rachel", "ramon", "raul", "rebecca", "rodrigo", "ruth", "salma",
                     "sandra", "scott", "sean", "silvia", "simon", "stella", "teresa", "tyler", "vanessa", "walter",
                     "wendy", "xavier", "yolanda", "zachary"]
        for name in names {
            let spelled = NameSpelling.hangul(for: name) ?? ""
            print("REVIEW-NAME \(name)=\(spelled)")
            XCTAssertFalse(spelled.isEmpty, name)
            XCTAssertTrue(spelled.allSatisfy { Syllable.isBlock($0) }, "\(name) gave \(spelled)")
            XCTAssertLessThanOrEqual(spelled.count, NameSpelling.maxBlocks)
        }
    }

    func testNamesSpelledBySound() {
        XCTAssertEqual(NameSpelling.transliterate("mina"), "미나")
        XCTAssertEqual(NameSpelling.transliterate("ken"), "켄")
        XCTAssertEqual(NameSpelling.transliterate("lola"), "롤라")
        XCTAssertEqual(NameSpelling.transliterate("nora"), "노라")
        XCTAssertEqual(NameSpelling.transliterate("tomi"), "토미")
        XCTAssertEqual(NameSpelling.transliterate("nate"), "네이트")
        XCTAssertEqual(NameSpelling.transliterate("kirk"), "커크")
        XCTAssertEqual(NameSpelling.transliterate("yara"), "야라")
        for name in ["zoltan", "xiomara", "wojciech", "qq", "rhys", "bjorn", "ng"] {
            let spelled = NameSpelling.hangul(for: name) ?? ""
            XCTAssertTrue(spelled.allSatisfy { Syllable.isBlock($0) }, "\(name) gave \(spelled)")
            XCTAssertLessThanOrEqual(spelled.count, NameSpelling.maxBlocks)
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
