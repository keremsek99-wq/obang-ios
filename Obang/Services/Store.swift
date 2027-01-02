import StoreKit
import SwiftUI
import ObangKit

/// The one purchase, with StoreKit 2 and no server: a non-consumable that unlocks everything.
/// The price shown is always the App Store's own.
@MainActor
final class Store: ObservableObject {
    static let fullID = "com.keremsekerci.obang.full"

    enum Phase: Equatable {
        case loading, ready, unavailable, purchasing, pending
        case failed(String)
    }

    @Published private(set) var product: Product?
    @Published private(set) var hasFull = false
    @Published private(set) var phase: Phase = .loading
    @Published private(set) var restoring = false

    private var updates: Task<Void, Never>?

    /// Set while an Ask to Buy request made on this phone has no answer yet. It is saved, because the answer
    /// can come days later, after the app was closed.
    private static let askedKey = "obang.askToBuyWaiting"

    /// Debug-only, for the end-to-end tests (`-obangTestManualRestore YES`): the app does not look for a
    /// purchase on its own, so that only the Restore button can find one.
    private let restoreOnly: Bool = {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "obangTestManualRestore")
        #else
        return false
        #endif
    }()

    init() {
        updates = Task { [weak self] in
            // Transactions that come on their own: an approved Ask to Buy request, a refund, a purchase made on
            // another device, or one shared by the family.
            for await update in StoreKit.Transaction.updates {
                if case .verified(let transaction) = update, transaction.productID == Store.fullID {
                    await transaction.finish()
                    await self?.refresh()
                }
            }
        }
        Task { await load() }
    }

    deinit { updates?.cancel() }

    func load() async {
        guard phase != .purchasing, phase != .pending else { return }
        phase = .loading
        await refresh()
        do {
            let found = try await Product.products(for: [Store.fullID])
            product = found.first
            phase = found.isEmpty ? .unavailable : .ready
        } catch {
            product = nil
            phase = .unavailable
        }
    }

    /// `asked` is true when the learner asked for it, by buying or by tapping Restore.
    func refresh(asked: Bool = false) async {
        if restoreOnly && !asked { return }
        var owned = false
        for await entitlement in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               transaction.productID == Store.fullID, transaction.revocationDate == nil {
                owned = true
                countAnApprovedRequest(transaction)
            }
        }
        hasFull = owned
        if owned && phase == .pending { phase = .ready }
    }

    /// An Ask to Buy request this phone made, now approved, is this phone's purchase and is counted once.
    /// A purchase made on another device, or shared by the family, unlocks the app and is not counted:
    /// nobody bought anything here.
    private func countAnApprovedRequest(_ transaction: StoreKit.Transaction) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: Store.askedKey), transaction.ownershipType == .purchased else { return }
        defaults.set(false, forKey: Store.askedKey)
        Telemetry.record(.purchaseSuccess)
    }

    var displayPrice: String? { product?.displayPrice }

    var canBuy: Bool {
        guard !restoring, !hasFull, product != nil else { return false }
        switch phase {
        case .ready, .failed: return true
        case .loading, .unavailable, .purchasing, .pending: return false
        }
    }

    /// A declined Ask to Buy request may never deliver a transaction; a fresh visit allows another try.
    func beginOffer() {
        if phase == .pending { phase = .ready }
        if phase == .unavailable { Task { await load() } }
    }

    func buy() async {
        guard canBuy, let product else { return }
        phase = .purchasing
        // A new try replaces an earlier request that was never answered.
        UserDefaults.standard.set(false, forKey: Store.askedKey)
        do {
            switch try await product.purchase() {
            case .success(let result):
                guard case .verified(let transaction) = result, transaction.productID == Store.fullID else {
                    Telemetry.record(.purchaseFailed)
                    phase = .failed(L.t("The purchase could not be verified.", "No se pudo verificar la compra."))
                    return
                }
                await transaction.finish()
                await refresh(asked: true)
                Telemetry.record(hasFull ? .purchaseSuccess : .purchaseFailed)
                phase = hasFull ? .ready : .failed(L.t("The purchase could not be confirmed. Try Restore purchase.",
                                                       "No se pudo confirmar la compra. Prueba Restaurar compra."))
            case .pending:
                // Ask to Buy: no outcome yet, so nothing is counted until the request is approved.
                UserDefaults.standard.set(true, forKey: Store.askedKey)
                phase = hasFull ? .ready : .pending
            case .userCancelled:
                Telemetry.record(.purchaseCancelled)
                phase = .ready
            @unknown default:
                phase = .ready
            }
        } catch StoreKitError.userCancelled {
            Telemetry.record(.purchaseCancelled)
            phase = .ready
        } catch {
            Telemetry.record(.purchaseFailed)
            // The system's own text for this is "Unable to Complete Request", which says nothing to do next.
            phase = .failed(L.t("The payment did not go through. You can try again. If you were charged, tap Restore purchase.",
                                "El pago no se completó. Puedes intentarlo de nuevo. Si se hizo el cargo, toca Restaurar compra."))
        }
    }

    func restore() async {
        guard !restoring, phase != .purchasing else { return }
        restoring = true
        defer { restoring = false }
        Telemetry.record(.restoreTapped)
        let ownedBefore = hasFull
        var message: String?
        do {
            try await AppStore.sync()
        } catch StoreKitError.userCancelled {
            return
        } catch {
            message = error.localizedDescription
        }
        await refresh(asked: true)
        if hasFull && !ownedBefore { Telemetry.record(.restoreSuccess) }
        guard !hasFull, phase != .pending, phase != .loading else { return }
        phase = .failed(message ?? L.t("No earlier purchase was found.", "No se encontró ninguna compra anterior."))
    }
}
