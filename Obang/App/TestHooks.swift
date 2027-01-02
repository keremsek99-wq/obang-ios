#if DEBUG
import Foundation
import ObangKit

/// Debug-only switches for the end-to-end tests on a simulator (ObangUITests). None of this is in a release build.
///
///     -obangTestReset YES        forget the learner and the usage counts, as a new install would
///     -obangTestSeedDays 2       start with a name and that many finished days, saved as real progress
///     -obangTestSeedName Emma    the name for the seed
///     -obangTestLabel name       written into the capture file, to tell the launches apart
///     -obangFunnelCapture YES    write the usage counts to a file instead of sending them
///     -obangTestManualRestore YES  do not look for a purchase on its own; only Restore finds one (Store.swift)
///
/// The capture file is Library/Caches/funnel-capture.jsonl in the app's container: one line for each batch that
/// would have been posted, in the order it would have been sent, and one `{"note": ...}` line per launch.
enum TestHooks {
    private static var prepared = false

    static var capturesFunnel: Bool { UserDefaults.standard.bool(forKey: "obangFunnelCapture") }

    private static var support: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    }

    private static var captureFile: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("funnel-capture.jsonl")
    }

    /// Runs once, before the saved progress is read and before anything is counted.
    static func prepare() {
        guard !prepared else { return }
        prepared = true
        let defaults = UserDefaults.standard
        let files = FileManager.default
        try? files.createDirectory(at: support, withIntermediateDirectories: true)

        let reset = defaults.bool(forKey: "obangTestReset")
        let days = defaults.integer(forKey: "obangTestSeedDays")
        if reset {
            try? files.removeItem(at: support.appendingPathComponent("progress.json"))
            try? files.removeItem(at: support.appendingPathComponent("funnel.json"))
        }
        if days > 0 {
            let name = defaults.string(forKey: "obangTestSeedName") ?? "Emma"
            var progress = LearnerProgress()
            progress.setName(name, hangul: NameSpelling.hangul(for: name) ?? "엠마", now: Date())
            for day in 1...min(days, Course.days) {
                progress.finishLesson(day: day, now: Date())
            }
            progress.reminderAsked = true
            if let data = try? JSONEncoder().encode(progress) {
                try? data.write(to: support.appendingPathComponent("progress.json"), options: .atomic)
            }
        }
        if capturesFunnel {
            let label = defaults.string(forKey: "obangTestLabel") ?? ""
            let note: [String: String] = ["note": "launch", "test": label, "reset": reset ? "yes" : "no", "seedDays": "\(days)"]
            if let line = try? JSONSerialization.data(withJSONObject: note, options: [.sortedKeys]) {
                append(line)
            }
        }
    }

    static func append(_ line: Data) {
        var data = line
        data.append(0x0A)
        if let handle = try? FileHandle(forWritingTo: captureFile) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: captureFile)
        }
    }
}

/// Keeps the usage counts on the phone: each batch that would have been posted becomes one line of the capture file.
struct CapturingFunnelTransport: FunnelTransport {
    func send(_ body: Data, to endpoint: URL) async -> FunnelSendResult {
        TestHooks.append(body)
        return .accepted
    }
}
#endif
