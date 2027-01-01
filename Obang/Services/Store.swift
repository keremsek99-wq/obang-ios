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

    init() {
        updates = Task { [weak self] in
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

    func refresh() async {
        var owned = false
        for await entitlement in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               transaction.productID == Store.fullID, transaction.revocationDate == nil {
                owned = true
            }
        }
        hasFull = owned
        if owned && phase == .pending { phase = .ready }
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
        do {
            switch try await product.purchase() {
            case .success(let result):
                guard case .verified(let transaction) = result, transaction.productID == Store.fullID else {
                    Telemetry.record(.purchaseFailed)
                    phase = .failed(L.t("The purchase could not be verified.", "No se pudo verificar la compra."))
                    return
                }
                await transaction.finish()
                await refresh()
                Telemetry.record(hasFull ? .purchaseSuccess : .purchaseFailed)
                phase = hasFull ? .ready : .failed(L.t("The purchase could not be confirmed. Try Restore purchase.",
                                                       "No se pudo confirmar la compra. Prueba Restaurar compra."))
            case .pending:
                // Ask to Buy: no outcome yet, so nothing is counted.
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
            phase = .failed(error.localizedDescription)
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
        await refresh()
        if hasFull && !ownedBefore { Telemetry.record(.restoreSuccess) }
        guard !hasFull, phase != .pending, phase != .loading else { return }
        phase = .failed(message ?? L.t("No earlier purchase was found.", "No se encontró ninguna compra anterior."))
    }
}
