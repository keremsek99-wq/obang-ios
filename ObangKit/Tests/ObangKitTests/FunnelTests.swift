import XCTest
@testable import ObangKit

final class FunnelTests: XCTestCase {
    func testAllowedNamesAreTheFunnelAndNothingElse() {
        XCTAssertEqual(
            FunnelEvent.allowedNames,
            [
                "first_launch", "app_open", "name_entered", "lesson_step", "lesson_completed",
                "free_limit_reached", "paywall_shown", "paywall_closed", "buy_tapped",
                "purchase_success", "purchase_failed", "purchase_cancelled", "restore_tapped", "restore_success",
                "notif_allowed", "notif_denied", "reminder_skipped", "practice_done", "pack_completed"
            ]
        )
        XCTAssertEqual(FunnelSource.allowed, ["first", "second", "gate", "map"])
        XCTAssertEqual(FunnelNotif.allowed, ["lesson", "settings"])
        XCTAssertEqual(Set(Course.packs.map(\.id)), ["signs", "menus", "names"])
        XCTAssertEqual(FunnelStep.lessons, 1...2)
        XCTAssertEqual(FunnelDimensions.lessonRange, 1...7)
    }

    func testPayloadCarriesOnlyCoarseDimensions() throws {
        let lesson = FunnelRecord(
            name: "lesson_completed", version: "1.0.0", region: "US", lang: "en",
            env: "appstore", day: "2027-01-02", lesson: 2, source: nil
        )
        let paywall = FunnelRecord(
            name: "paywall_shown", version: "1.0.0", region: "MX", lang: "es",
            env: "testflight", day: "2027-01-02", lesson: nil, source: "first"
        )
        let data = try FunnelEncoding.data(events: [lesson, paywall])
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let events = try XCTUnwrap(json["events"] as? [[String: Any]])

        XCTAssertEqual(Set(json.keys), ["events"])
        XCTAssertEqual(Set(events[0].keys), ["day", "env", "lang", "lesson", "name", "region", "version"])
        XCTAssertEqual(events[0]["lesson"] as? Int, 2)
        XCTAssertNil(events[0]["source"])
        XCTAssertEqual(Set(events[1].keys), ["day", "env", "lang", "name", "region", "source", "version"])
        XCTAssertEqual(events[1]["source"] as? String, "first")
        XCTAssertEqual(events[1]["env"] as? String, "testflight")

        let text = String(decoding: data, as: UTF8.self).lowercased()
        for banned in ["idfa", "idfv", "uuid", "device", "advertising", "fingerprint", "user_id", "userid", "hangul"] {
            XCTAssertFalse(text.contains(banned), banned)
        }
    }

    func testTheNameIsNeverPartOfARecord() async throws {
        let harness = Harness()
        harness.transport.set(.accepted)
        await harness.log.record(.nameEntered)
        let sent = harness.transport.sent
        XCTAssertEqual(sent.count, 1)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: sent[0]) as? [String: Any])
        let events = try XCTUnwrap(json["events"] as? [[String: Any]])
        XCTAssertEqual(Set(events[0].keys), ["day", "env", "lang", "name", "region", "version"])
        XCTAssertEqual(events[0]["name"] as? String, "name_entered")
    }

    func testDimensionsAreCoarseAndEnvIsOnlyTheKnownSet() {
        XCTAssertEqual(FunnelDimensions.region("us"), "US")
        XCTAssertEqual(FunnelDimensions.region(" MX "), "MX")
        XCTAssertEqual(FunnelDimensions.region("419"), "ZZ")
        XCTAssertEqual(FunnelDimensions.region("USA"), "ZZ")
        XCTAssertEqual(FunnelDimensions.region(nil), "ZZ")

        XCTAssertEqual(FunnelDimensions.language("es-MX"), "es")
        XCTAssertEqual(FunnelDimensions.language("en_US"), "en")
        XCTAssertEqual(FunnelDimensions.language("EN"), "en")
        XCTAssertEqual(FunnelDimensions.language(""), "und")
        XCTAssertEqual(FunnelDimensions.language(nil), "und")
        XCTAssertEqual(FunnelDimensions.language("english"), "und")

        XCTAssertEqual(FunnelDimensions.version("1.0.0"), "1.0.0")
        XCTAssertEqual(FunnelDimensions.version("1.0.0 (101)"), "1.0.0101")
        XCTAssertEqual(FunnelDimensions.version(""), "0")
        XCTAssertEqual(FunnelDimensions.version(String(repeating: "9", count: 40)).count, 20)

        XCTAssertEqual(FunnelDimensions.env("appstore"), "appstore")
        XCTAssertEqual(FunnelDimensions.env("testflight"), "testflight")
        XCTAssertEqual(FunnelDimensions.env("debug"), "debug")
        XCTAssertNil(FunnelDimensions.env("prod"))

        XCTAssertEqual(FunnelDimensions.utcDay(Date(timeIntervalSince1970: 1_798_848_000)), "2027-01-02")
        XCTAssertTrue(FunnelDimensions.isDay("2027-01-02"))
        XCTAssertFalse(FunnelDimensions.isDay("2027-02-30"))
        XCTAssertFalse(FunnelDimensions.isDay("02.01.2027"))
        XCTAssertFalse(FunnelDimensions.isDay("1999-01-01"))
    }

    func testEndpointMustBeHTTPSAndBlankDisablesSending() {
        XCTAssertNil(FunnelEndpoint.url(from: nil))
        XCTAssertNil(FunnelEndpoint.url(from: ""))
        XCTAssertNil(FunnelEndpoint.url(from: "   "))
        XCTAssertNil(FunnelEndpoint.url(from: "http://counts.example/e"))
        XCTAssertEqual(FunnelEndpoint.url(from: " https://counts.example/e ")?.absoluteString, "https://counts.example/e")
    }

    func testDisabledOrUnconfiguredLogStoresNothing() async {
        let off = Harness(enabled: false, endpoint: "https://counts.example/e")
        await off.log.record(.firstLaunch)
        XCTAssertTrue(off.store.memory.pending.isEmpty)
        XCTAssertFalse(off.store.memory.firstLaunch)
        XCTAssertTrue(off.transport.sent.isEmpty)

        let unconfigured = Harness(enabled: true, endpoint: nil)
        await unconfigured.log.record(.appOpen)
        XCTAssertTrue(unconfigured.store.memory.pending.isEmpty)
        XCTAssertTrue(unconfigured.transport.sent.isEmpty)
    }

    func testOncePerInstallAndOncePerDay() async {
        let harness = Harness()
        for event in [FunnelEvent.firstLaunch, .firstLaunch, .appOpen, .appOpen, .nameEntered, .nameEntered,
                      .freeLimitReached, .freeLimitReached, .reminderSkipped, .reminderSkipped,
                      .practiceDone, .practiceDone, .buyTapped, .buyTapped] {
            await harness.log.record(event)
        }
        XCTAssertEqual(
            harness.store.memory.pending.map(\.name),
            ["first_launch", "app_open", "name_entered", "free_limit_reached", "reminder_skipped",
             "practice_done", "buy_tapped"]
        )

        harness.clock.set("2027-01-03")
        await harness.log.record(.appOpen)
        await harness.log.record(.practiceDone)
        await harness.log.record(.firstLaunch)
        await harness.log.record(.buyTapped)
        XCTAssertEqual(Array(harness.store.memory.pending.map(\.name).suffix(2)), ["app_open", "practice_done"])
        XCTAssertEqual(
            harness.store.memory.pending.filter { $0.name == "app_open" }.map(\.day),
            ["2027-01-02", "2027-01-03"]
        )
    }

    func testDaysAreOncePerDayNumberAndOnlyInsideTheCourse() async {
        let harness = Harness()
        await harness.log.record(.lessonCompleted(1))
        await harness.log.record(.lessonCompleted(1))
        await harness.log.record(.lessonCompleted(7))
        await harness.log.record(.lessonCompleted(0))
        await harness.log.record(.lessonCompleted(8))
        await harness.log.record(FunnelEvent(name: "lesson_completed"))
        XCTAssertEqual(harness.store.memory.pending.map(\.lesson), [1, 7])
        XCTAssertEqual(harness.store.memory.pending.map(\.source), [nil, nil])
    }

    func testStepsAreOncePerStepAndOnlyInTheFreeDays() async {
        let harness = Harness()
        await harness.log.record(.lessonStep(1, "meet1"))
        await harness.log.record(.lessonStep(1, "meet1"))
        await harness.log.record(.lessonStep(2, "meet1"))
        await harness.log.record(.lessonStep(2, "read3"))
        await harness.log.record(.lessonStep(3, "meet1"))
        await harness.log.record(.lessonStep(1, "win"))
        await harness.log.record(.lessonStep(1, "meet0"))
        XCTAssertEqual(
            harness.store.memory.pending.map { "\($0.lesson ?? 0):\($0.source ?? "")" },
            ["1:meet1", "2:meet1", "2:read3"]
        )
    }

    func testStepKeysCountRoundsPerKind() throws {
        XCTAssertTrue(FunnelStep.isValid("meet1"))
        XCTAssertTrue(FunnelStep.isValid("recall9"))
        XCTAssertTrue(FunnelStep.isValid("info"))
        XCTAssertFalse(FunnelStep.isValid("meet"))
        XCTAssertFalse(FunnelStep.isValid("meet10"))
        XCTAssertFalse(FunnelStep.isValid("pick1"))
        XCTAssertFalse(FunnelStep.isValid(""))

        let first = try XCTUnwrap(Course.lesson(day: 1)).steps
        let keys = first.indices.compactMap { FunnelStep.key(for: first, at: $0) }
        XCTAssertEqual(keys, ["meet1", "meet2", "build1", "derive1", "meet3", "read1", "meet4", "meet5", "build2", "read2"])
        XCTAssertNil(FunnelStep.key(for: first, at: first.count))
        XCTAssertNil(FunnelStep.key(for: first, at: -1))

        // Every step of a free day has a key the worker accepts, and no key repeats inside a day.
        for day in FunnelStep.lessons {
            let steps = try XCTUnwrap(Course.lesson(day: day)).steps
            let all = steps.indices.map { FunnelStep.key(for: steps, at: $0) }
            XCTAssertFalse(all.contains(nil), "day \(day)")
            XCTAssertEqual(Set(all.compactMap { $0 }).count, steps.count, "day \(day)")
            XCTAssertTrue(all.compactMap { $0 }.allSatisfy(FunnelStep.isValid), "day \(day)")
        }
    }

    func testOffersKeepTheirSourceOncePerPersonAndOutcomesAreCountedEveryTime() async {
        let harness = Harness()
        await harness.log.record(.paywallShown(FunnelSource.first))
        await harness.log.record(.paywallShown(FunnelSource.first))
        await harness.log.record(.paywallClosed(FunnelSource.first))
        await harness.log.record(.paywallClosed(FunnelSource.first))
        await harness.log.record(.paywallShown(FunnelSource.gate))
        await harness.log.record(.paywallShown("onboarding"))
        await harness.log.record(FunnelEvent(name: "paywall_shown"))
        await harness.log.record(.purchaseCancelled)
        await harness.log.record(.purchaseCancelled)
        await harness.log.record(.purchaseFailed)
        await harness.log.record(.purchaseSuccess)
        await harness.log.record(.restoreTapped)
        await harness.log.record(.restoreTapped)
        await harness.log.record(.restoreSuccess)
        XCTAssertEqual(
            harness.store.memory.pending.map { record in record.source.map { "\(record.name):\($0)" } ?? record.name },
            ["paywall_shown:first", "paywall_closed:first", "paywall_shown:gate",
             "purchase_cancelled", "purchase_cancelled", "purchase_failed", "purchase_success",
             "restore_tapped", "restore_tapped", "restore_success"]
        )
    }

    func testNotificationAnswersKeepWhereAskedAndPacksAreOncePerPack() async {
        let harness = Harness()
        await harness.log.record(.notifAnswered(true, FunnelNotif.lesson))
        await harness.log.record(.notifAnswered(false, FunnelNotif.settings))
        await harness.log.record(.notifAnswered(true, "trial"))
        await harness.log.record(.packCompleted("menus"))
        await harness.log.record(.packCompleted("menus"))
        await harness.log.record(.packCompleted("recipes"))
        XCTAssertEqual(
            harness.store.memory.pending.map { "\($0.name):\($0.source ?? "")" },
            ["notif_allowed:lesson", "notif_denied:settings", "pack_completed:menus"]
        )
    }

    func testUnknownNamesAndBadContextAreDropped() async {
        let harness = Harness()
        await harness.log.record(FunnelEvent(name: "screen_viewed"))
        await harness.log.record(FunnelEvent(name: "name_entered_sofia"))
        XCTAssertTrue(harness.store.memory.pending.isEmpty)

        let bad = Harness(env: "prod")
        await bad.log.record(.appOpen)
        XCTAssertTrue(bad.store.memory.pending.isEmpty)

        let odd = Harness(region: "419", language: nil)
        await odd.log.record(.appOpen)
        XCTAssertEqual(odd.store.memory.pending.first?.region, "ZZ")
        XCTAssertEqual(odd.store.memory.pending.first?.lang, "und")
        XCTAssertEqual(odd.store.memory.pending.first?.version, "1.0.0")
    }

    func testAcceptedFlushClearsTheBatchAndRejectedDropsIt() async throws {
        let harness = Harness()
        harness.transport.set(.accepted)
        await harness.log.record(.paywallShown(FunnelSource.map))
        XCTAssertTrue(harness.store.memory.pending.isEmpty)
        XCTAssertEqual(harness.transport.sent.count, 1)
        let sent = try XCTUnwrap(JSONSerialization.jsonObject(with: harness.transport.sent[0]) as? [String: Any])
        let events = try XCTUnwrap(sent["events"] as? [[String: Any]])
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0]["name"] as? String, "paywall_shown")
        XCTAssertEqual(events[0]["source"] as? String, "map")
        XCTAssertEqual(events[0]["env"] as? String, "appstore")
        XCTAssertEqual(harness.transport.endpoints, ["https://counts.example/e"])

        harness.transport.set(.rejected)
        await harness.log.record(.restoreTapped)
        XCTAssertTrue(harness.store.memory.pending.isEmpty)
        XCTAssertEqual(harness.transport.sent.count, 2)
    }

    func testRetryKeepsTheQueueAndTheNextFlushSendsIt() async throws {
        let harness = Harness()
        await harness.log.record(.buyTapped)
        XCTAssertEqual(harness.store.memory.pending.map(\.name), ["buy_tapped"])

        harness.transport.set(.accepted)
        await harness.log.record(.restoreTapped)
        XCTAssertTrue(harness.store.memory.pending.isEmpty)
        XCTAssertEqual(harness.transport.sent.count, 2)
        let second = try XCTUnwrap(JSONSerialization.jsonObject(with: harness.transport.sent[1]) as? [String: Any])
        let events = try XCTUnwrap(second["events"] as? [[String: Any]])
        XCTAssertEqual(events.map { $0["name"] as? String }, ["buy_tapped", "restore_tapped"])
    }

    func testTheQueueStopsGrowingWhenItIsFullAndBatchesStayUnderTheWorkerLimit() async throws {
        let harness = Harness()
        for _ in 0..<(FunnelLog.pendingCap + 5) {
            await harness.log.record(.purchaseCancelled)
        }
        XCTAssertEqual(harness.store.memory.pending.count, FunnelLog.pendingCap)

        harness.transport.set(.accepted)
        await harness.log.flush()
        XCTAssertTrue(harness.store.memory.pending.isEmpty)
        for body in harness.transport.sent.suffix(3) {
            let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
            let events = try XCTUnwrap(json["events"] as? [[String: Any]])
            XCTAssertLessThanOrEqual(events.count, FunnelLog.batchLimit)
            XCTAssertLessThan(body.count, 8192)
        }
    }

    func testMemoryRoundTripsThroughAFileAndAnOlderFileStillLoads() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("obang-funnel-\(UUID().uuidString)")
        let url = dir.appendingPathComponent("funnel.json")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = FileFunnelStore(url: url)
        XCTAssertEqual(store.load(), FunnelMemory())

        var memory = FunnelMemory()
        memory.firstLaunch = true
        memory.appOpenDay = "2027-01-02"
        memory.nameEntered = true
        memory.lessons = [1, 2]
        memory.steps = ["1:meet1", "1:build1"]
        memory.paywallSources = ["first"]
        memory.paywallClosed = ["first"]
        memory.buyTapped = true
        memory.packs = ["signs"]
        memory.pending = [
            FunnelRecord(
                name: "paywall_shown", version: "1.0.0", region: "MX", lang: "es",
                env: "appstore", day: "2027-01-02", lesson: nil, source: "first"
            )
        ]
        store.save(memory)
        XCTAssertEqual(store.load(), memory)

        try Data(#"{"firstLaunch":true,"lessons":[1]}"#.utf8).write(to: url)
        let older = store.load()
        XCTAssertTrue(older.firstLaunch)
        XCTAssertEqual(older.lessons, [1])
        XCTAssertFalse(older.nameEntered)
        XCTAssertTrue(older.pending.isEmpty)
    }
}

/// A fixed clock and an in-memory queue, so tests never touch the network or the device.
private final class Harness: @unchecked Sendable {
    let store = MemoryFunnelStore()
    let transport = ScriptedTransport()
    let clock = Clock()
    let log: FunnelLog

    init(
        enabled: Bool = true, endpoint: String? = "https://counts.example/e",
        env: String = "appstore", region: String? = "US", language: String? = "en"
    ) {
        let clock = self.clock
        log = FunnelLog(
            endpoint: endpoint.flatMap { FunnelEndpoint.url(from: $0) },
            enabled: enabled,
            context: {
                FunnelContext(version: "1.0.0", region: region, language: language, env: env, day: clock.day)
            },
            store: store,
            transport: transport
        )
    }
}

private final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var value = "2027-01-02"

    var day: String {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func set(_ day: String) {
        lock.lock()
        value = day
        lock.unlock()
    }
}

private final class MemoryFunnelStore: FunnelStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var saved = FunnelMemory()

    var memory: FunnelMemory {
        lock.lock()
        defer { lock.unlock() }
        return saved
    }

    func load() -> FunnelMemory { memory }

    func save(_ memory: FunnelMemory) {
        lock.lock()
        saved = memory
        lock.unlock()
    }
}

/// Answers `retry` until told otherwise, and keeps what it was asked to send.
private final class ScriptedTransport: FunnelTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var result = FunnelSendResult.retry
    private var bodies: [Data] = []
    private var urls: [String] = []

    var sent: [Data] {
        lock.lock()
        defer { lock.unlock() }
        return bodies
    }

    var endpoints: [String] {
        lock.lock()
        defer { lock.unlock() }
        return Array(Set(urls))
    }

    func set(_ next: FunnelSendResult) {
        lock.lock()
        result = next
        lock.unlock()
    }

    func send(_ body: Data, to endpoint: URL) async -> FunnelSendResult {
        record(body, endpoint)
    }

    private func record(_ body: Data, _ endpoint: URL) -> FunnelSendResult {
        lock.lock()
        defer { lock.unlock() }
        bodies.append(body)
        urls.append(endpoint.absoluteString)
        return result
    }
}
