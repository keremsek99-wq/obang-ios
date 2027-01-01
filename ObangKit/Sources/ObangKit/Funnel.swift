import Foundation

/// Anonymous funnel counts. A record is an event name plus coarse dimensions
/// (app version, region code, UI language, distribution, UTC day, and sometimes
/// a day number or a source). It never carries an identifier, and never the learner's name.
public struct FunnelEvent: Equatable, Sendable {
    public var name: String
    public var lesson: Int?
    public var source: String?

    public init(name: String, lesson: Int? = nil, source: String? = nil) {
        self.name = name
        self.lesson = lesson
        self.source = source
    }

    /// The only names the queue will store. The worker allow-list (telemetry-worker/src/validate.ts) is the same set.
    public static let allowedNames: Set<String> = [
        "first_launch", "app_open", "name_entered", "lesson_step", "lesson_completed",
        "free_limit_reached", "paywall_shown", "paywall_closed", "buy_tapped",
        "purchase_success", "purchase_failed", "purchase_cancelled", "restore_tapped", "restore_success",
        "notif_allowed", "notif_denied", "reminder_skipped", "practice_done", "pack_completed"
    ]

    public static let firstLaunch = FunnelEvent(name: "first_launch")
    public static let appOpen = FunnelEvent(name: "app_open")
    /// A seal was made. The name itself is never sent.
    public static let nameEntered = FunnelEvent(name: "name_entered")
    /// The learner tried to start a day that needs the purchase.
    public static let freeLimitReached = FunnelEvent(name: "free_limit_reached")
    public static let buyTapped = FunnelEvent(name: "buy_tapped")
    public static let purchaseSuccess = FunnelEvent(name: "purchase_success")
    public static let purchaseFailed = FunnelEvent(name: "purchase_failed")
    public static let purchaseCancelled = FunnelEvent(name: "purchase_cancelled")
    public static let restoreTapped = FunnelEvent(name: "restore_tapped")
    public static let restoreSuccess = FunnelEvent(name: "restore_success")
    /// "No reminders" on the reminder screen.
    public static let reminderSkipped = FunnelEvent(name: "reminder_skipped")
    public static let practiceDone = FunnelEvent(name: "practice_done")

    public static func lessonCompleted(_ day: Int) -> FunnelEvent {
        FunnelEvent(name: "lesson_completed", lesson: day)
    }

    /// A step of a free day reached for the first time, by kind and round ("meet1", "build2"),
    /// so the funnel shows where inside a day learners stop.
    public static func lessonStep(_ day: Int, _ step: String) -> FunnelEvent {
        FunnelEvent(name: "lesson_step", lesson: day, source: step)
    }

    public static func paywallShown(_ source: String) -> FunnelEvent {
        FunnelEvent(name: "paywall_shown", source: source)
    }

    /// The offer was closed without a purchase, by where it was opened from (FunnelSource).
    public static func paywallClosed(_ source: String) -> FunnelEvent {
        FunnelEvent(name: "paywall_closed", source: source)
    }

    /// The answer to the system notification prompt, by where it was asked (FunnelNotif).
    public static func notifAnswered(_ allowed: Bool, _ source: String) -> FunnelEvent {
        FunnelEvent(name: allowed ? "notif_allowed" : "notif_denied", source: source)
    }

    public static func packCompleted(_ id: String) -> FunnelEvent {
        FunnelEvent(name: "pack_completed", source: id)
    }
}

/// The steps of a free day that `lesson_step` may name: a kind with its round (1 to 9), or the step a day has once.
public enum FunnelStep {
    /// Days 1 and 2. The worker's STEP_LESSON_MAX is the same number.
    public static let lessons = 1...Course.freeDays
    public static let single: Set<String> = ["info"]
    public static let numbered: Set<String> = ["meet", "derive", "build", "read", "write", "recall"]

    public static func isValid(_ key: String) -> Bool {
        if single.contains(key) { return true }
        guard let last = key.last, let round = last.wholeNumberValue, (1...9).contains(round) else { return false }
        return numbered.contains(String(key.dropLast()))
    }

    /// The step at `index`, named by its kind and how many steps of that kind came before it, or nil past round 9.
    public static func key(for steps: [Step], at index: Int) -> String? {
        guard steps.indices.contains(index) else { return nil }
        let kind = Self.kind(of: steps[index])
        if single.contains(kind) { return kind }
        let round = steps[...index].filter { Self.kind(of: $0) == kind }.count
        guard (1...9).contains(round) else { return nil }
        return "\(kind)\(round)"
    }

    static func kind(of step: Step) -> String {
        switch step {
        case .meet: return "meet"
        case .derive: return "derive"
        case .build: return "build"
        case .read: return "read"
        case .write: return "write"
        case .recall: return "recall"
        case .info: return "info"
        }
    }
}

/// Where the offer was opened from. Anything else is dropped, not stored.
public enum FunnelSource {
    /// After the first day: "You just read Korean."
    public static let first = "first"
    /// After the second day.
    public static let second = "second"
    /// The learner tried to start a day that needs the purchase.
    public static let gate = "gate"
    /// A locked letter, a reading pack, writing practice or Settings.
    public static let map = "map"
    public static let allowed: Set<String> = [first, second, gate, map]
}

/// Where the system notification prompt was asked: the reminder screen after a lesson, or Settings.
public enum FunnelNotif {
    public static let lesson = "lesson"
    public static let settings = "settings"
    public static let allowed: Set<String> = [lesson, settings]
}

public enum FunnelDimensions {
    /// ISO region code, or `ZZ` when the setting is missing or more specific than a country.
    public static func region(_ identifier: String?) -> String {
        let raw = (identifier ?? "").trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard raw.count == 2, raw.allSatisfy({ $0.isASCII && $0.isLetter }) else { return "ZZ" }
        return raw
    }

    /// The language the UI is shown in: the first subtag, two or three letters, or `und`.
    public static func language(_ code: String?) -> String {
        let primary = code?
            .split(whereSeparator: { $0 == "-" || $0 == "_" })
            .first
            .map { String($0).lowercased() } ?? ""
        guard (2...3).contains(primary.count), primary.allSatisfy({ $0.isASCII && $0.isLetter }) else { return "und" }
        return primary
    }

    /// Marketing version, with spaces and build punctuation removed, capped at 20 characters.
    public static func version(_ raw: String) -> String {
        let cleaned = raw.filter { ($0.isASCII && ($0.isLetter || $0.isNumber)) || $0 == "." || $0 == "_" || $0 == "-" }
        let clipped = String(cleaned.prefix(20))
        return clipped.isEmpty ? "0" : clipped
    }

    /// `appstore`, `testflight`, or `debug`. Anything else is refused so a typo cannot land in the counts.
    public static func env(_ raw: String) -> String? {
        switch raw {
        case "appstore", "testflight", "debug": return raw
        default: return nil
        }
    }

    private static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }

    public static func utcDay(_ date: Date) -> String {
        let parts = utc.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 1970, parts.month ?? 1, parts.day ?? 1)
    }

    /// A real calendar day, written `yyyy-MM-dd`, inside the years the counts are willing to store.
    public static func isDay(_ value: String) -> Bool {
        let parts = value.split(separator: "-")
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              (2024...2100).contains(year) else { return false }
        guard let date = utc.date(from: DateComponents(year: year, month: month, day: day)) else { return false }
        let back = utc.dateComponents([.year, .month, .day], from: date)
        return back.year == year && back.month == month && back.day == day
    }

    /// Days the queue will attach to `lesson_completed`.
    public static let lessonRange = 1...Course.days
}

public enum FunnelEndpoint {
    /// The ingest URL, or nil when the setting is empty or not HTTPS. Empty means sending is off.
    public static func url(from raw: String?) -> URL? {
        let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty,
              let url = URL(string: trimmed),
              url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty else { return nil }
        return url
    }
}

/// One stored count, already normalised. Absent lesson and source are omitted from the JSON.
public struct FunnelRecord: Codable, Equatable, Sendable {
    public var name: String
    public var version: String
    public var region: String
    public var lang: String
    public var env: String
    public var day: String
    public var lesson: Int?
    public var source: String?

    public init(
        name: String, version: String, region: String, lang: String, env: String, day: String,
        lesson: Int?, source: String?
    ) {
        self.name = name
        self.version = version
        self.region = region
        self.lang = lang
        self.env = env
        self.day = day
        self.lesson = lesson
        self.source = source
    }

    enum CodingKeys: String, CodingKey {
        case name, version, region, lang, env, day, lesson, source
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(version, forKey: .version)
        try container.encode(region, forKey: .region)
        try container.encode(lang, forKey: .lang)
        try container.encode(env, forKey: .env)
        try container.encode(day, forKey: .day)
        try container.encodeIfPresent(lesson, forKey: .lesson)
        try container.encodeIfPresent(source, forKey: .source)
    }
}

public enum FunnelEncoding {
    /// `{"events":[...]}`. Keys are sorted so a test can read them back.
    public static func data(events: [FunnelRecord]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(Body(events: events))
    }

    private struct Body: Encodable {
        var events: [FunnelRecord]
    }
}

/// What this install has already counted, plus the events still waiting to be sent.
/// Kept on the device only. Nothing in here is an identifier.
public struct FunnelMemory: Codable, Equatable, Sendable {
    public var firstLaunch = false
    public var appOpenDay: String?
    public var nameEntered = false
    public var freeLimit = false
    public var lessons: [Int] = []
    /// "day:step" pairs already reported.
    public var steps: [String] = []
    /// Offer sources this install has reported: an offer counts once per person and source, not per opening.
    public var paywallSources: [String] = []
    public var paywallClosed: [String] = []
    /// Whether this install has tapped Buy: counted once per person; the outcomes are counted every time.
    public var buyTapped = false
    public var reminderSkipped = false
    public var practiceDay: String?
    public var packs: [String] = []
    public var pending: [FunnelRecord] = []

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case firstLaunch, appOpenDay, nameEntered, freeLimit, lessons, steps, paywallSources, paywallClosed,
             buyTapped, reminderSkipped, practiceDay, packs, pending
    }

    /// A memory saved by an older build has no entry for newer fields. Keep what it has,
    /// so an update never counts a person's first launch or days a second time.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        firstLaunch = try c.decodeIfPresent(Bool.self, forKey: .firstLaunch) ?? false
        appOpenDay = try c.decodeIfPresent(String.self, forKey: .appOpenDay)
        nameEntered = try c.decodeIfPresent(Bool.self, forKey: .nameEntered) ?? false
        freeLimit = try c.decodeIfPresent(Bool.self, forKey: .freeLimit) ?? false
        lessons = try c.decodeIfPresent([Int].self, forKey: .lessons) ?? []
        steps = try c.decodeIfPresent([String].self, forKey: .steps) ?? []
        paywallSources = try c.decodeIfPresent([String].self, forKey: .paywallSources) ?? []
        paywallClosed = try c.decodeIfPresent([String].self, forKey: .paywallClosed) ?? []
        buyTapped = try c.decodeIfPresent(Bool.self, forKey: .buyTapped) ?? false
        reminderSkipped = try c.decodeIfPresent(Bool.self, forKey: .reminderSkipped) ?? false
        practiceDay = try c.decodeIfPresent(String.self, forKey: .practiceDay)
        packs = try c.decodeIfPresent([String].self, forKey: .packs) ?? []
        pending = try c.decodeIfPresent([FunnelRecord].self, forKey: .pending) ?? []
    }
}

public struct FunnelContext: Equatable, Sendable {
    public var version: String
    public var region: String?
    public var language: String?
    public var env: String
    public var day: String

    public init(version: String, region: String?, language: String?, env: String, day: String) {
        self.version = version
        self.region = region
        self.language = language
        self.env = env
        self.day = day
    }
}

public protocol FunnelStoring: Sendable {
    func load() -> FunnelMemory
    func save(_ memory: FunnelMemory)
}

/// Keeps the funnel memory as a small JSON file in the app's own storage.
public struct FileFunnelStore: FunnelStoring, Sendable {
    private let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load() -> FunnelMemory {
        guard let data = try? Data(contentsOf: url),
              let memory = try? JSONDecoder().decode(FunnelMemory.self, from: data) else { return FunnelMemory() }
        return memory
    }

    public func save(_ memory: FunnelMemory) {
        guard let data = try? JSONEncoder().encode(memory) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
    }
}

public enum FunnelSendResult: Equatable, Sendable {
    /// The server accepted the batch (including a batch it chose to ignore). Drop it.
    case accepted
    /// The body was refused and will never be accepted. Drop it.
    case rejected
    /// Network, or the server asked us to try later. Keep the batch.
    case retry
}

public protocol FunnelTransport: Sendable {
    func send(_ body: Data, to endpoint: URL) async -> FunnelSendResult
}

/// Queues events on device and posts them when it can. Recording never throws.
/// `first_launch`, `name_entered`, `free_limit_reached`, `reminder_skipped`, each day, each step of a free day,
/// each offer source shown or closed, each reading pack and the first Buy tap are kept once per install.
/// `app_open` and `practice_done` are kept once per UTC day. The other events are kept every time.
public actor FunnelLog {
    public static let pendingCap = 50
    public static let batchLimit = 20

    private let endpoint: URL?
    private let enabled: Bool
    private let context: @Sendable () -> FunnelContext
    private let store: any FunnelStoring
    private let transport: any FunnelTransport
    private var memory: FunnelMemory
    private var flushing = false

    public init(
        endpoint: URL?,
        enabled: Bool,
        context: @escaping @Sendable () -> FunnelContext,
        store: any FunnelStoring,
        transport: any FunnelTransport
    ) {
        self.endpoint = endpoint
        self.enabled = enabled
        self.context = context
        self.store = store
        self.transport = transport
        self.memory = store.load()
    }

    public func record(_ event: FunnelEvent) async {
        guard enabled, endpoint != nil else { return }
        guard memory.pending.count < Self.pendingCap else { return }
        guard let record = Self.make(event, context: context(), memory: &memory) else { return }
        memory.pending.append(record)
        store.save(memory)
        await flush()
    }

    public func flush() async {
        guard enabled, let endpoint, !flushing else { return }
        flushing = true
        defer { flushing = false }
        while !memory.pending.isEmpty {
            let batch = Array(memory.pending.prefix(Self.batchLimit))
            let body: Data
            do {
                body = try FunnelEncoding.data(events: batch)
            } catch {
                return
            }
            let result = await transport.send(body, to: endpoint)
            // A record that arrived while this post was in flight sits after the batch.
            guard memory.pending.starts(with: batch) else { return }
            switch result {
            case .accepted, .rejected:
                memory.pending.removeFirst(batch.count)
                store.save(memory)
            case .retry:
                return
            }
        }
    }

    private static func make(_ event: FunnelEvent, context: FunnelContext, memory: inout FunnelMemory) -> FunnelRecord? {
        guard FunnelEvent.allowedNames.contains(event.name),
              let env = FunnelDimensions.env(context.env),
              FunnelDimensions.isDay(context.day) else { return nil }

        var lesson: Int?
        var source: String?
        switch event.name {
        case "first_launch":
            if memory.firstLaunch { return nil }
            memory.firstLaunch = true
        case "app_open":
            if memory.appOpenDay == context.day { return nil }
            memory.appOpenDay = context.day
        case "name_entered":
            if memory.nameEntered { return nil }
            memory.nameEntered = true
        case "free_limit_reached":
            if memory.freeLimit { return nil }
            memory.freeLimit = true
        case "reminder_skipped":
            if memory.reminderSkipped { return nil }
            memory.reminderSkipped = true
        case "practice_done":
            if memory.practiceDay == context.day { return nil }
            memory.practiceDay = context.day
        case "buy_tapped":
            if memory.buyTapped { return nil }
            memory.buyTapped = true
        case "lesson_completed":
            guard let number = event.lesson, FunnelDimensions.lessonRange.contains(number) else { return nil }
            if memory.lessons.contains(number) { return nil }
            memory.lessons.append(number)
            lesson = number
        case "lesson_step":
            guard let number = event.lesson, FunnelStep.lessons.contains(number),
                  let key = event.source, FunnelStep.isValid(key) else { return nil }
            let mark = "\(number):\(key)"
            if memory.steps.contains(mark) { return nil }
            memory.steps.append(mark)
            lesson = number
            source = key
        case "paywall_shown":
            guard let raw = event.source, FunnelSource.allowed.contains(raw) else { return nil }
            if memory.paywallSources.contains(raw) { return nil }
            memory.paywallSources.append(raw)
            source = raw
        case "paywall_closed":
            guard let raw = event.source, FunnelSource.allowed.contains(raw) else { return nil }
            if memory.paywallClosed.contains(raw) { return nil }
            memory.paywallClosed.append(raw)
            source = raw
        case "notif_allowed", "notif_denied":
            // The system asks once per install, so the answer needs no memory of its own.
            guard let raw = event.source, FunnelNotif.allowed.contains(raw) else { return nil }
            source = raw
        case "pack_completed":
            guard let raw = event.source, Course.pack(id: raw) != nil else { return nil }
            if memory.packs.contains(raw) { return nil }
            memory.packs.append(raw)
            source = raw
        default:
            // purchase_success, purchase_failed, purchase_cancelled, restore_tapped, restore_success: every time.
            break
        }

        return FunnelRecord(
            name: event.name,
            version: FunnelDimensions.version(context.version),
            region: FunnelDimensions.region(context.region),
            lang: FunnelDimensions.language(context.language),
            env: env,
            day: context.day,
            lesson: lesson,
            source: source
        )
    }
}
