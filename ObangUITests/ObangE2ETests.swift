import StoreKitTest
import XCTest

/// The app from first launch to a purchase, driven on a simulator. Purchases go through StoreKit Test with
/// Obang/Obang.storekit (the one product, 4.99 USD): no App Store account and no money is involved.
///
/// Every launch asks the app for English, a fresh or seeded start, and a file of the usage counts instead of
/// posting them (Obang/App/TestHooks.swift). Screenshots are kept as attachments; the workflow exports them.
final class ObangE2ETests: XCTestCase {
    private var app: XCUIApplication!
    private var session: SKTestSession!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        let file = try XCTUnwrap(Bundle(for: ObangE2ETests.self).url(forResource: "Obang", withExtension: "storekit"),
                                 "Obang.storekit is not in the test bundle")
        session = try SKTestSession(contentsOf: file)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
    }

    override func tearDownWithError() throws {
        app.terminate()
    }

    // MARK: 1. First launch

    func test01FirstLaunchAndOnboarding() {
        launch("first-launch")
        let make = app.buttons["Make my seal"]
        waitFor(make, "the name screen")
        XCTAssertFalse(make.isEnabled, "the button should wait for a name")
        shot("01-first-launch-name-screen")

        typeName("Emma")
        waitFor(labelled("Your name seal: 엠마"), "the seal for Emma")
        waitFor(app.staticTexts["Stamped. It's official."], "the seal screen")
        shot("02-seal-after-name")

        app.buttons["Learn to read it"].tap()
        waitFor(app.buttons["Close"], "the first lesson")
        waitFor(app.staticTexts["NEW LETTER"], "the first step of day 1")
        shot("03-first-lesson-first-step")

        // Day 1 opens with two letters and then builds the first word from them.
        app.buttons["Got it"].tap()
        pause(1)
        app.buttons["Got it"].tap()
        waitFor(app.staticTexts["BUILD THE WORD"], "the third step of day 1")
        shot("04-first-lesson-build-step")

        // Leaving the first lesson goes back to the seal, and the name can be edited from there.
        app.buttons["Close"].tap()
        waitFor(app.buttons["Learn to read it"], "the seal again")
        app.buttons["Edit"].tap()
        let field = app.textFields.firstMatch
        waitFor(field, "the name field")
        XCTAssertEqual(field.value as? String, "Emma")
    }

    // MARK: 2. Names

    /// One name from each way of spelling: the first checked list, the long list built from how names are
    /// said, a name added to the checked lists later, and a name on no list, spelled by the sound rules.
    func test02NamesOnTheSeal() {
        continueAfterFailure = true
        let names = [("Emma", "엠마"), ("Kathleen", "캐슬린"), ("Jaxson", "잭슨"), ("Brynleigh", "브린리")]
        for (name, expected) in names {
            launch("name-\(name)")
            waitFor(app.buttons["Make my seal"], "the name screen")
            typeName(name)
            let seal = labelled("Your name seal: \(expected)")
            if !seal.waitForExistence(timeout: 15) {
                let shown = app.descendants(matching: .any)
                    .matching(NSPredicate(format: "label BEGINSWITH %@", "Your name seal:")).firstMatch
                XCTFail("\(name): expected \(expected), the screen shows \(shown.exists ? shown.label : "no seal")")
            }
            pause(1)
            shot("name-\(name)-\(expected)")
            app.terminate()
        }
    }

    // MARK: 3 and 4. The offer with its price, and a purchase

    func test03PaywallShowsThePriceAndAPurchaseUnlocks() {
        launch("purchase", seedDays: 2)
        openTheOfferFromTheMap()
        let buy = priceButton()
        waitFor(buy, "the button with the price 4.99 USD")
        XCTAssertTrue(buy.label.contains("Unlock everything"), buy.label)
        waitFor(app.staticTexts["One-time purchase. No subscription."], "the line under the button")
        shot("10-paywall-with-price")

        buy.tap()
        // A purchase at the gate goes straight into the day that was asked for.
        waitUntilGone(app.buttons["Restore purchase"], "the offer, after the purchase")
        waitFor(app.buttons["Close"], "day 3, after the purchase")
        shot("11-after-purchase-day-3-opens")

        app.buttons["Close"].tap()
        waitFor(button(startingWith: "Day 3"), "the map with day 3 open")
        XCTAssertFalse(app.buttons["Unlock day 3"].exists)
        shot("12-after-purchase-map")

        app.buttons["Settings"].tap()
        waitFor(app.staticTexts["Everything is unlocked."], "Settings after the purchase")
        shot("13-after-purchase-settings")
    }

    // MARK: 5. Reset, then the purchase comes back

    func test04ThePurchaseComesBackAfterAReset() {
        launch("restore-before", seedDays: 2)
        waitFor(app.buttons["Unlock day 3"], "the map, locked")
        app.buttons["Settings"].tap()
        waitFor(app.buttons["See the full path"], "Settings, before any purchase")
        app.buttons["See the full path"].tap()
        waitFor(priceButton(), "the offer")

        // Restore with nothing bought: the offer stays, with a line that says so.
        app.buttons["Restore purchase"].tap()
        waitUntilGone(app.staticTexts["One-time purchase. No subscription."], "the usual line, after Restore found nothing")
        XCTAssertTrue(priceButton().exists, "the offer should still be there")
        attachTexts("restore-with-nothing-bought")
        shot("20-restore-with-nothing-bought")

        priceButton().tap()
        waitFor(button(startingWith: "Day 3"), "the map, unlocked by the purchase")
        shot("21-purchased-before-the-reset")
        app.terminate()

        // A fresh start of the app's own files, as after deleting and installing again. The purchase belongs
        // to the store account, so it is found again.
        launch("restore-after", seedDays: 2)
        waitFor(button(startingWith: "Day 3"), "day 3 open after the reset")
        XCTAssertFalse(app.buttons["Unlock day 3"].exists)
        app.buttons["Settings"].tap()
        waitFor(app.staticTexts["Everything is unlocked."], "Settings after the reset")
        app.buttons["Restore purchase"].tap()
        pause(2)
        XCTAssertTrue(app.staticTexts["Everything is unlocked."].exists, "Restore should leave the purchase in place")
        shot("22-after-reset-and-restore")
    }

    // MARK: 6. A payment that fails, and Ask to Buy

    func test05AFailedPaymentLeavesTheOfferOpen() {
        session.failTransactionsEnabled = true
        launch("payment-fails", seedDays: 2)
        openTheOfferFromTheMap()
        waitFor(priceButton(), "the offer")
        priceButton().tap()
        waitFor(app.staticTexts["The payment did not go through. You can try again. If you were charged, tap Restore purchase."],
                "the line that says the payment did not go through")
        XCTAssertTrue(priceButton().exists, "the offer should still be there")
        XCTAssertTrue(priceButton().isEnabled, "another try should be possible")
        shot("30-payment-failed")

        app.buttons["Back to the map"].tap()
        waitFor(app.buttons["Unlock day 3"], "the map, still locked")
    }

    func test06AskToBuyWaitsAndUnlocksWhenApproved() throws {
        session.askToBuyEnabled = true
        launch("ask-to-buy", seedDays: 2)
        openTheOfferFromTheMap()
        waitFor(priceButton(), "the offer")
        priceButton().tap()
        waitFor(app.staticTexts["Waiting for approval."], "the waiting line")
        shot("40-ask-to-buy-waiting")

        let waiting = try XCTUnwrap(session.allTransactions().first, "no transaction is waiting for approval")
        try session.approveAskToBuyTransaction(identifier: waiting.identifier)
        waitUntilGone(app.buttons["Restore purchase"], "the offer, after the approval")
        waitFor(app.buttons["Close"], "day 3, after the approval")
        shot("41-ask-to-buy-approved")
    }

    /// The app normally finds a purchase by itself when it starts, so Restore has nothing left to do. Here it
    /// is told not to look (`-obangTestManualRestore`), as on a phone that has not heard of the purchase yet:
    /// the app is locked, and the Restore button is what opens it.
    func test08RestoreUnlocksALockedApp() throws {
        // Bought earlier, on this store account, outside this install.
        try session.buyProduct(productIdentifier: "com.keremsekerci.obang.full")
        launch("restore-button", seedDays: 2, extra: ["-obangTestManualRestore", "YES"])
        openTheOfferFromTheMap()
        waitFor(priceButton(), "the offer, still locked")
        shot("60-locked-before-restore")

        app.buttons["Restore purchase"].tap()
        waitUntilGone(app.buttons["Restore purchase"], "the offer, after Restore")
        waitFor(app.buttons["Close"], "day 3, after Restore")
        shot("61-restored-day-3-opens")

        app.buttons["Close"].tap()
        waitFor(button(startingWith: "Day 3"), "the map with day 3 open")
        app.buttons["Settings"].tap()
        waitFor(app.staticTexts["Everything is unlocked."], "Settings after Restore")
        shot("62-restored-settings")
    }

    /// The payment sheet belongs to the system, not to the app. The test taps its Cancel when it can reach it,
    /// and is skipped, with a picture of what was on screen, when it cannot.
    func test09CancellingThePaymentLeavesTheOfferOpen() throws {
        session.disableDialogs = false
        launch("payment-cancelled", seedDays: 2)
        openTheOfferFromTheMap()
        waitFor(priceButton(), "the offer")
        priceButton().tap()

        let hosts = [app!, XCUIApplication(bundleIdentifier: "com.apple.springboard")]
        var cancel: XCUIElement?
        let deadline = Date().addingTimeInterval(20)
        search: while Date() < deadline {
            for host in hosts {
                let candidate = host.buttons["Cancel"]
                if candidate.exists {
                    cancel = candidate
                    break search
                }
            }
            pause(0.5)
        }
        shot("50-payment-sheet")
        guard let cancel else {
            let seen = hosts[1].buttons.allElementsBoundByIndex.prefix(40).map { $0.label }.joined(separator: "\n")
            let attachment = XCTAttachment(string: "BUTTONS THE SYSTEM SHOWED\n" + seen)
            attachment.name = "payment-sheet-buttons"
            attachment.lifetime = .keepAlways
            add(attachment)
            throw XCTSkip("The payment sheet has no Cancel button these tests can reach.")
        }
        cancel.tap()
        waitFor(app.staticTexts["One-time purchase. No subscription."], "the usual line, after cancelling")
        XCTAssertTrue(priceButton().exists, "the offer should still be there")
        shot("51-payment-cancelled")

        app.buttons["Back to the map"].tap()
        waitFor(app.buttons["Unlock day 3"], "the map, still locked")
    }

    // MARK: Helpers

    private func launch(_ label: String, seedDays: Int = 0, extra: [String] = []) {
        var arguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US",
                         "-obangFunnelCapture", "YES", "-obangTestReset", "YES", "-obangTestLabel", label] + extra
        if seedDays > 0 {
            arguments += ["-obangTestSeedDays", "\(seedDays)", "-obangTestSeedName", "Emma"]
        }
        app.launchArguments = arguments
        app.launch()
    }

    private func typeName(_ name: String) {
        let field = app.textFields.firstMatch
        waitFor(field, "the name field")
        field.tap()
        field.typeText(name + "\n")
    }

    private func openTheOfferFromTheMap() {
        let unlock = app.buttons["Unlock day 3"]
        waitFor(unlock, "the map with day 3 locked")
        unlock.tap()
        waitFor(app.buttons["Restore purchase"], "the offer")
    }

    private func priceButton() -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "$4.99")).firstMatch
    }

    private func button(startingWith text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    private func labelled(_ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    private func waitFor(_ element: XCUIElement, _ what: String, timeout: TimeInterval = 20,
                         file: StaticString = #filePath, line: UInt = #line) {
        if !element.waitForExistence(timeout: timeout) {
            shot("FAILED-waiting-for-\(what.replacingOccurrences(of: " ", with: "-"))")
            attachTexts("texts-when-\(what.replacingOccurrences(of: " ", with: "-"))-was-missing")
            XCTFail("did not appear: \(what)", file: file, line: line)
        }
    }

    private func waitUntilGone(_ element: XCUIElement, _ what: String, timeout: TimeInterval = 20,
                               file: StaticString = #filePath, line: UInt = #line) {
        let deadline = Date().addingTimeInterval(timeout)
        while element.exists && Date() < deadline {
            pause(0.3)
        }
        if element.exists {
            shot("FAILED-still-there-\(what.replacingOccurrences(of: " ", with: "-"))")
            attachTexts("texts-when-\(what.replacingOccurrences(of: " ", with: "-"))-was-still-there")
            XCTFail("still on screen: \(what)", file: file, line: line)
        }
    }

    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The texts and button titles on screen, as a text attachment: what a line said when a test is unsure of it.
    private func attachTexts(_ name: String) {
        let texts = app.staticTexts.allElementsBoundByIndex.map { $0.label }
        let buttons = app.buttons.allElementsBoundByIndex.map { $0.label }
        let attachment = XCTAttachment(string: "TEXTS\n" + texts.joined(separator: "\n") + "\n\nBUTTONS\n" + buttons.joined(separator: "\n"))
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
