import Foundation

/// When a learned letter comes back. On the map a due letter is "low on ink".
public struct ReviewItem: Codable, Hashable, Sendable {
    /// 0 before the first successful review; grows by one with each success.
    public var stage: Int
    public var due: Date

    public init(stage: Int, due: Date) {
        self.stage = stage
        self.due = due
    }
}

/// Expanding waits of 1, 3, 7, 16 and 35 days. A miss brings the letter back the next day. Nothing is ever lost.
public enum ReviewSchedule {
    public static let intervalsInDays = [1, 3, 7, 16, 35]
    /// A letter is due a few hours before the full day is over, so "same time tomorrow" finds it ready.
    static let slack: TimeInterval = 6 * 3600

    static func wait(forStage stage: Int) -> TimeInterval {
        let index = max(0, min(stage, intervalsInDays.count - 1))
        return Double(intervalsInDays[index]) * 86_400 - slack
    }

    public static func first(now: Date) -> ReviewItem {
        ReviewItem(stage: 0, due: now.addingTimeInterval(wait(forStage: 0)))
    }

    public static func next(_ item: ReviewItem, success: Bool, now: Date) -> ReviewItem {
        if success {
            let stage = min(item.stage + 1, intervalsInDays.count - 1)
            return ReviewItem(stage: stage, due: now.addingTimeInterval(wait(forStage: stage)))
        }
        return ReviewItem(stage: max(item.stage - 1, 0), due: now.addingTimeInterval(wait(forStage: 0)))
    }

    public static func isDue(_ item: ReviewItem, now: Date) -> Bool { now >= item.due }
}

/// Everything the app remembers about the learner. Saved on the phone only.
public struct LearnerProgress: Codable, Equatable, Sendable {
    /// The name as typed, and its Hangul spelling on the seal.
    public var name: String?
    public var nameHangul: String?
    /// How many of the seven days are finished.
    public var completedLessons: Int
    /// Learned letters in the order they were learned, one letter per string.
    public var learned: [String]
    public var reviews: [String: ReviewItem]
    /// Hour of the one daily reminder, or nil when reminders are off.
    public var reminderHour: Int?
    public var reminderAsked: Bool
    public var finishedPacks: [String]

    public init() {
        name = nil
        nameHangul = nil
        completedLessons = 0
        learned = []
        reviews = [:]
        reminderHour = nil
        reminderAsked = false
        finishedPacks = []
    }

    public var learnedCount: Int { learned.count }

    public func isLearned(_ char: Character) -> Bool { learned.contains(String(char)) }

    /// The next day of the path, or nil once all seven are done.
    public var nextDay: Int? {
        completedLessons < Course.days ? completedLessons + 1 : nil
    }

    /// The day shown on the map: the one in progress, or the last one once the path is finished.
    public var currentDay: Int { min(completedLessons + 1, Course.days) }

    public mutating func learn(_ letters: [Character], now: Date) {
        for letter in letters where Hangul.jamo(letter) != nil {
            let key = String(letter)
            if !learned.contains(key) {
                learned.append(key)
                reviews[key] = ReviewSchedule.first(now: now)
            }
        }
    }

    /// Saves the name and its seal. The letters of the name count as learned from the first minute.
    public mutating func setName(_ typed: String, hangul: String, now: Date) {
        name = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        nameHangul = hangul
        learn(Syllable.letters(in: hangul), now: now)
    }

    /// Marks a day as done. Days are finished in order; repeating an earlier day changes nothing.
    public mutating func finishLesson(day: Int, now: Date) {
        guard let lesson = Course.lesson(day: day), day <= completedLessons + 1 else { return }
        learn(lesson.newLetters, now: now)
        if day == completedLessons + 1 { completedLessons = day }
    }

    public mutating func finishPack(_ id: String) {
        if !finishedPacks.contains(id) { finishedPacks.append(id) }
    }

    public mutating func recordReview(_ letter: Character, success: Bool, now: Date) {
        let key = String(letter)
        guard let item = reviews[key] else { return }
        reviews[key] = ReviewSchedule.next(item, success: success, now: now)
    }

    public func isLowOnInk(_ letter: Character, now: Date) -> Bool {
        guard let item = reviews[String(letter)] else { return false }
        return ReviewSchedule.isDue(item, now: now)
    }

    /// Learned letters that are due, oldest first.
    public func lowOnInk(now: Date) -> [Character] {
        learned
            .compactMap { key -> (Character, Date)? in
                guard let item = reviews[key], ReviewSchedule.isDue(item, now: now), let char = key.first else { return nil }
                return (char, item.due)
            }
            .sorted { $0.1 == $1.1 ? String($0.0) < String($1.0) : $0.1 < $1.1 }
            .map { $0.0 }
    }

    /// Letters for a practice round: the due ones first, then the ones due soonest.
    public func practiceLetters(now: Date, limit: Int) -> [Character] {
        let due = lowOnInk(now: now)
        if due.count >= limit { return Array(due.prefix(limit)) }
        let rest = learned
            .compactMap { key -> (Character, Date)? in
                guard let item = reviews[key], let char = key.first, !due.contains(char) else { return nil }
                return (char, item.due)
            }
            .sorted { $0.1 == $1.1 ? String($0.0) < String($1.0) : $0.1 < $1.1 }
            .map { $0.0 }
        return Array((due + rest).prefix(limit))
    }

    /// A word for the daily reminder: one the learner has already met.
    public func reminderWord() -> Word? {
        let words = Course.words(through: max(completedLessons, 1))
        guard !words.isEmpty else { return nil }
        return words[(completedLessons + learned.count) % words.count]
    }
}
