#if DEBUG
import SwiftUI
import ObangKit

/// Debug-only screenshot mode: `-demoScreen <name> [-demoDays N] [-demoDaysAgo N] [-demoName Sofia]` opens one
/// screen in a fixed state, so scripts/screenshots.sh can capture every screen on a simulator.
/// Nothing is saved while it is on.
enum Demo {
    static var screen: String? { UserDefaults.standard.string(forKey: "demoScreen") }

    static let stepScreens = ["meet", "meetchild", "derive", "build", "buildfinal", "read", "write", "recall", "info"]

    static func progress() -> LearnerProgress {
        let defaults = UserDefaults.standard
        var progress = LearnerProgress()
        guard screen != "name" else { return progress }
        let name = defaults.string(forKey: "demoName") ?? "Sofia"
        let days = defaults.integer(forKey: "demoDays")
        // Done a few days ago by default, so some letters show as low on ink; -demoDaysAgo 0 keeps them all solid.
        let daysAgo = defaults.object(forKey: "demoDaysAgo") == nil ? 2 : defaults.integer(forKey: "demoDaysAgo")
        let start = Date().addingTimeInterval(-Double(daysAgo) * 86_400)
        progress.setName(name, hangul: NameSpelling.hangul(for: name) ?? "소피아", now: Date())
        if days > 0 {
            for day in 1...min(days, Course.days) {
                progress.finishLesson(day: day, now: start)
            }
        }
        progress.reminderAsked = days > 0
        return progress
    }

    static func startScreen() -> AppModel.Screen {
        switch screen ?? "" {
        case "name": return .name
        case "seal": return .seal
        case "paywall": return .paywall(.afterFirst)
        case "gate": return .paywall(.gate)
        case "reminder": return .reminder
        case "lesson": return .lesson(1)
        default: return .map
        }
    }
}

/// One lesson step on its own, under the lesson's header.
struct DemoStep: View {
    let screen: String

    var body: some View {
        ZStack {
            Palette.paper.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 44, height: 44)
                    Segments(total: 10, done: 4)
                }
                .padding(.leading, 12)
                .padding(.trailing, 24)
                .padding(.top, 4)
                step
            }
        }
    }

    @ViewBuilder private var step: some View {
        switch screen {
        case "meet":
            MeetStepView(char: "ㄱ", onNext: {})
        case "meetchild":
            MeetStepView(char: "ㅂ", onNext: {})
        case "derive":
            if let derivation = Course.derivation(to: "ㅋ") {
                DeriveStepView(derivation: derivation, onNext: {})
            }
        case "build":
            BuildStepView(word: Word("커피", "coffee", "café"), onNext: {})
        case "buildfinal":
            BuildStepView(word: Word("한글", "Hangul", "hangul"), onNext: {})
        case "read":
            ReadStepView(word: Word("피아노", "piano", "piano"),
                         options: Course.romanOptions(for: Word("피아노", "piano", "piano"), pool: Course.words(through: 2)),
                         onNext: {})
        case "write":
            WriteStepView(char: "ㅂ", onNext: {})
        case "recall":
            RecallStepView(char: "ㅋ", onResult: { _ in }, onNext: {})
        default:
            InfoStepView(card: .batchim, onNext: {})
        }
    }
}
#endif
