import SwiftUI
import ObangKit

/// Where a paywall was opened from. It decides the headline and where closing it leads.
enum PaywallContext: Equatable {
    /// After the first lesson: "You just read Korean."
    case afterFirst
    /// After the second lesson.
    case afterSecond
    /// The learner tried to start a paid day.
    case gate
    /// From a locked letter, a reading pack or writing practice on the map.
    case map
}

/// The learner's progress, saved as JSON in Application Support after every change, and the screen on show.
/// The name and the progress never leave the phone; only anonymous counts do (Services/Telemetry.swift).
@MainActor
final class AppModel: ObservableObject {
    enum Screen: Equatable {
        case name
        case seal
        case lesson(Int)
        case practice
        case pack(String)
        case paywall(PaywallContext)
        case reminder
        case map
    }

    @Published var progress: LearnerProgress {
        didSet { save() }
    }
    @Published var screen: Screen

    private let url: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("progress.json")
    }()

    init() {
        #if DEBUG
        // The end-to-end tests can ask for a fresh or a seeded start (TestHooks.swift).
        TestHooks.prepare()
        if Demo.screen != nil {
            progress = Demo.progress()
            screen = Demo.startScreen()
            return
        }
        #endif
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let file = dir.appendingPathComponent("progress.json")
        var saved = LearnerProgress()
        if let data = try? Data(contentsOf: file),
           let decoded = try? JSONDecoder().decode(LearnerProgress.self, from: data) {
            saved = decoded
        }
        progress = saved
        if saved.nameHangul == nil {
            screen = .name
        } else if saved.completedLessons == 0 {
            screen = .seal
        } else {
            screen = .map
        }
    }

    private func save() {
        #if DEBUG
        // Screenshot fixtures are not the learner's real progress.
        guard Demo.screen == nil else { return }
        #endif
        if let data = try? JSONEncoder().encode(progress) {
            try? data.write(to: url, options: .atomic)
        }
    }

    private func go(_ next: Screen) {
        withAnimation(.easeInOut(duration: 0.25)) { screen = next }
    }

    // MARK: Name and seal

    /// Returns false when the name has no letters the app can spell.
    func submitName(_ typed: String) -> Bool {
        guard let hangul = NameSpelling.hangul(for: typed, spanish: L.isSpanish) else { return false }
        var updated = progress
        updated.setName(typed, hangul: hangul, now: Date())
        progress = updated
        Telemetry.record(.nameEntered)
        Haptic.stamp()
        go(.seal)
        return true
    }

    func editName() { go(.name) }

    func showSeal() { go(.seal) }

    func leaveSeal() {
        go(progress.completedLessons == 0 ? .lesson(1) : .map)
    }

    // MARK: Lessons

    /// The map's main button: the next day, or practice once the path is done.
    func startToday(hasFull: Bool) {
        guard let day = progress.nextDay else {
            go(.practice)
            return
        }
        if Course.needsFull(day: day) && !hasFull {
            Telemetry.record(.freeLimitReached)
            go(.paywall(.gate))
        } else {
            go(.lesson(day))
        }
    }

    func startPractice() { go(.practice) }

    func startPack(_ id: String, hasFull: Bool) {
        go(hasFull ? .pack(id) : .paywall(.map))
    }

    func openPaywallFromMap() { go(.paywall(.map)) }

    func recordReview(_ letter: Character, success: Bool) {
        progress.recordReview(letter, success: success, now: Date())
    }

    func closeLesson() {
        go(progress.completedLessons == 0 ? .seal : .map)
    }

    func finishLesson(day: Int, hasFull: Bool) {
        var updated = progress
        updated.finishLesson(day: day, now: Date())
        progress = updated
        Telemetry.record(.lessonCompleted(day))
        Task { await Reminders.reschedule(progress) }
        if !hasFull && day == 1 {
            go(.paywall(.afterFirst))
        } else if !hasFull && day == 2 {
            go(.paywall(.afterSecond))
        } else {
            afterPaywall(.afterSecond)
        }
    }

    func finishPractice() {
        Telemetry.record(.practiceDone)
        go(.map)
    }

    func finishPack(_ id: String) {
        progress.finishPack(id)
        Telemetry.record(.packCompleted(id))
        go(.map)
    }

    // MARK: Paywall and reminder

    /// "Not now", the close button, or "Back to the map" on the offer.
    func dismissPaywall(_ context: PaywallContext) {
        Telemetry.record(.paywallClosed(Telemetry.source(context)))
        afterPaywall(context)
    }

    /// Leaving the paywall, with or without a purchase.
    func afterPaywall(_ context: PaywallContext) {
        if !progress.reminderAsked && progress.completedLessons >= 1 {
            go(.reminder)
        } else {
            go(.map)
        }
        _ = context
    }

    /// After a purchase at the gate the learner goes straight into the day they asked for.
    func afterPurchase(_ context: PaywallContext) {
        if context == .gate, let day = progress.nextDay {
            go(.lesson(day))
        } else {
            afterPaywall(context)
        }
    }

    /// `asked` is where the question was put: the reminder screen after a lesson, or Settings.
    func setReminder(hour: Int?, asked: String = FunnelNotif.lesson) async {
        var granted = false
        if hour != nil {
            let firstAsk = await Reminders.notDetermined()
            granted = await Reminders.requestPermission()
            // The system asks only once; later calls return the old answer and are not counted again.
            if firstAsk { Telemetry.record(.notifAnswered(granted, asked)) }
        } else if asked == FunnelNotif.lesson {
            Telemetry.record(.reminderSkipped)
        }
        var updated = progress
        updated.reminderAsked = true
        updated.reminderHour = granted ? hour : nil
        progress = updated
        await Reminders.reschedule(progress)
    }

    func finishReminder() { go(.map) }

    // MARK: Map

    func look(of char: Character, hasFull: Bool, now: Date = Date()) -> TileLook {
        if progress.isLearned(char) {
            return progress.isLowOnInk(char, now: now) ? .fading : .learned
        }
        _ = hasFull
        return .waiting
    }

    var lowOnInkCount: Int { progress.lowOnInk(now: Date()).count }

    #if DEBUG
    func resetForTesting() {
        progress = LearnerProgress()
        screen = .name
    }
    #endif
}
