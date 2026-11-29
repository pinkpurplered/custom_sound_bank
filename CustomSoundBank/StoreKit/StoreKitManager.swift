import Foundation
import StoreKit

enum StoreKitPurchaseError: LocalizedError, Equatable {
    case productUnavailable
    case purchasePending
    case userCancelled
    case failedVerification
    case unknown

    var errorDescription: String? {
        switch self {
        case .productUnavailable:
            return "The Pro expansion is not available from the App Store right now."
        case .purchasePending:
            return "Your purchase is pending approval."
        case .userCancelled:
            return "Purchase cancelled."
        case .failedVerification:
            return "Could not verify the purchase with Apple."
        case .unknown:
            return "Something went wrong. Please try again."
        }
    }
}

@MainActor
final class StoreKitManager: ObservableObject {
    @Published private(set) var proExpansionUnlocked: Bool
    @Published private(set) var proExpansionProduct: Product?
    @Published private(set) var isLoadingProducts = false
    @Published private(set) var isPurchasing = false
    @Published private(set) var isRestoring = false
    @Published var lastErrorMessage: String?

    private var transactionListener: Task<Void, Never>?

    init() {
        if ProcessInfo.processInfo.environment["UITEST_PRO_UNLOCKED"] == "1" {
            proExpansionUnlocked = true
        } else {
            proExpansionUnlocked = UserDefaults.standard.bool(forKey: Self.entitlementDefaultsKey)
        }
        transactionListener = listenForTransactions()
        Task { await refreshEntitlements() }
        Task { await loadProducts() }
    }

    deinit {
        transactionListener?.cancel()
    }

    func loadProducts() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            let products = try await Product.products(for: IAPProductIDs.all)
            proExpansionProduct = products.first { $0.id == IAPProductIDs.proExpansion }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func purchaseProExpansion() async {
        guard let product = proExpansionProduct else {
            lastErrorMessage = StoreKitPurchaseError.productUnavailable.errorDescription
            await loadProducts()
            return
        }

        isPurchasing = true
        lastErrorMessage = nil
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await applyEntitlement(from: transaction)
                await transaction.finish()
            case .userCancelled:
                break
            case .pending:
                lastErrorMessage = StoreKitPurchaseError.purchasePending.errorDescription
            @unknown default:
                lastErrorMessage = StoreKitPurchaseError.unknown.errorDescription
            }
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func restorePurchases() async {
        isRestoring = true
        lastErrorMessage = nil
        defer { isRestoring = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func refreshEntitlements() async {
        if ProcessInfo.processInfo.environment["UITEST_PRO_UNLOCKED"] == "1" {
            setProUnlocked(true)
            return
        }

        var hasPro = false
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }
            if transaction.productID == IAPProductIDs.proExpansion,
               transaction.revocationDate == nil {
                hasPro = true
            }
        }
        setProUnlocked(hasPro)
    }

    func canUse(pad: BundledPad) -> Bool {
        !pad.isProOnly || proExpansionUnlocked
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { continue }
                do {
                    let transaction = try self.checkVerified(result)
                    await self.applyEntitlement(from: transaction)
                    await transaction.finish()
                } catch {
                    await MainActor.run {
                        self.lastErrorMessage = StoreKitPurchaseError.failedVerification.errorDescription
                    }
                }
            }
        }
    }

    private func applyEntitlement(from transaction: Transaction) async {
        guard transaction.productID == IAPProductIDs.proExpansion else { return }
        if transaction.revocationDate != nil {
            setProUnlocked(false)
        } else {
            setProUnlocked(true)
        }
    }

    private func setProUnlocked(_ unlocked: Bool) {
        proExpansionUnlocked = unlocked
        UserDefaults.standard.set(unlocked, forKey: Self.entitlementDefaultsKey)
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreKitPurchaseError.failedVerification
        case .verified(let safe):
            return safe
        }
    }

    private static let entitlementDefaultsKey = "proExpansionUnlocked"
}