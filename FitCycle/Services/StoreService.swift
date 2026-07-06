import StoreKit
import Observation

@Observable
final class StoreService {
    var products: [Product] = []
    var isLoading = false
    var lastPurchaseSuccess = false

    private let productIDs: Set<String> = [
        "tip_small",
        "tip_medium",
        "tip_large",
        "tip_generous",
    ]

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        products = (try? await Product.products(for: productIDs))?.sorted { $0.price < $1.price } ?? []
    }

    @discardableResult
    func purchase(_ product: Product) async throws -> Bool {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            guard case .verified(let transaction) = verification else { return false }
            await transaction.finish()
            lastPurchaseSuccess = true
            return true
        case .userCancelled, .pending:
            return false
        @unknown default:
            return false
        }
    }
}
