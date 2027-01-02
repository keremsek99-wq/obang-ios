import StoreKitTest
import SwiftUI
import UIKit
import XCTest
@testable import Obang

/// The app's own `Store` against StoreKit Test, inside the app on a simulator. This is the same purchase code
/// the screens use, without the screens: what the price is, what a purchase, a failure, Ask to Buy and a refund
/// do to it, and whether a later start finds the purchase again.
@MainActor
final class StoreTests: XCTestCase {
    private var session: SKTestSession!

    override func setUp() async throws {
        let file = try XCTUnwrap(Bundle(for: StoreTests.self).url(forResource: "Obang", withExtension: "storekit"),
                                 "Obang.storekit is not in the test bundle")
        session = try SKTestSession(contentsOf: file)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
    }

    func testThePriceComesFromTheStore() async {
        let store = Store()
        await wait("the product to load") { store.phase == .ready }
        XCTAssertEqual(store.displayPrice, "$4.99")
        XCTAssertFalse(store.hasFull)
        XCTAssertTrue(store.canBuy)
        await snapshot(PaywallView(context: .map).environmentObject(AppModel()).environmentObject(store),
                       named: "store-paywall-with-price")
    }

    func testAPurchaseUnlocksAndALaterStartFindsIt() async {
        let store = Store()
        await wait("the product to load") { store.phase == .ready }
        await store.buy()
        XCTAssertTrue(store.hasFull, "phase after buying: \(store.phase)")
        XCTAssertEqual(store.phase, .ready)
        XCTAssertFalse(store.canBuy, "a second purchase should not be offered")

        // A new Store is what a later start of the app, or a new install on the same account, begins with.
        let later = Store()
        await wait("the later start to load") { later.phase == .ready }
        XCTAssertTrue(later.hasFull, "the purchase should be found without tapping Restore")
        await later.restore()
        XCTAssertTrue(later.hasFull)
        XCTAssertEqual(later.phase, .ready)
    }

    func testRestoreWithNothingBoughtSaysSo() async {
        let store = Store()
        await wait("the product to load") { store.phase == .ready }
        await store.restore()
        XCTAssertFalse(store.hasFull)
        guard case .failed(let message) = store.phase else {
            return XCTFail("expected a message, the phase is \(store.phase)")
        }
        print("E2E-NOTE restore with nothing bought says: \(message)")
        XCTAssertTrue(store.canBuy, "the offer should stay open")
    }

    func testAPurchaseMadeElsewhereArrivesWithoutRestore() async throws {
        let store = Store()
        await wait("the product to load") { store.phase == .ready }
        try session.buyProduct(productIdentifier: Store.fullID)
        await wait("the purchase to arrive") { store.hasFull }
    }

    func testAFailedPaymentLeavesTheOfferOpen() async {
        session.failTransactionsEnabled = true
        let store = Store()
        await wait("the product to load") { store.phase == .ready }
        await store.buy()
        XCTAssertFalse(store.hasFull)
        guard case .failed(let message) = store.phase else {
            return XCTFail("expected a failure, the phase is \(store.phase)")
        }
        XCTAssertEqual(message, "The payment did not go through. You can try again. If you were charged, tap Restore purchase.")
        XCTAssertTrue(store.canBuy, "the learner should be able to try again")
    }

    func testAskToBuyWaitsAndUnlocksWhenApproved() async throws {
        session.askToBuyEnabled = true
        let store = Store()
        await wait("the product to load") { store.phase == .ready }
        await store.buy()
        XCTAssertEqual(store.phase, .pending)
        XCTAssertFalse(store.hasFull)
        XCTAssertFalse(store.canBuy, "no second request while one is waiting")

        let waiting = try XCTUnwrap(session.allTransactions().first, "no transaction is waiting for approval")
        try session.approveAskToBuyTransaction(identifier: waiting.identifier)
        await wait("the approved purchase to arrive") { store.hasFull }
        XCTAssertEqual(store.phase, .ready)
    }

    func testAskToBuyDeclinedAllowsAnotherTry() async throws {
        session.askToBuyEnabled = true
        let store = Store()
        await wait("the product to load") { store.phase == .ready }
        await store.buy()
        XCTAssertEqual(store.phase, .pending)

        let waiting = try XCTUnwrap(session.allTransactions().first, "no transaction is waiting for approval")
        try session.declineAskToBuyTransaction(identifier: waiting.identifier)
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        XCTAssertFalse(store.hasFull)
        // Coming back to the offer opens it again.
        store.beginOffer()
        XCTAssertEqual(store.phase, .ready)
        XCTAssertTrue(store.canBuy)
    }

    func testARefundTakesTheFullPathAway() async throws {
        let store = Store()
        await wait("the product to load") { store.phase == .ready }
        await store.buy()
        XCTAssertTrue(store.hasFull)
        let bought = try XCTUnwrap(session.allTransactions().first, "no transaction after the purchase")
        try session.refundTransaction(identifier: bought.identifier)
        await wait("the refund to arrive") { !store.hasFull }
    }

    // MARK: Helpers

    private func wait(_ what: String, timeout: TimeInterval = 20, until condition: () -> Bool,
                      file: StaticString = #filePath, line: UInt = #line) async {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() && Date() < deadline {
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        XCTAssertTrue(condition(), "timed out waiting for \(what)", file: file, line: line)
    }

    /// Draws a screen of the app in a window of its own and keeps the picture.
    private func snapshot(_ view: some View, named name: String) async {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            return XCTFail("the app has no window scene to draw in")
        }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view)
        window.makeKeyAndVisible()
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        let renderer = UIGraphicsImageRenderer(bounds: window.bounds)
        let image = renderer.image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        window.isHidden = true
    }
}
