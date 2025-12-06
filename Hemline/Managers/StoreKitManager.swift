import Foundation
import StoreKit
import Combine

@MainActor
class StoreKitManager: ObservableObject {
    static let shared = StoreKitManager()
    
    @Published var products: [Product] = []
    @Published var isSubscribed = false
    @Published var isSubscriptionLoaded = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Product IDs from App Store Connect
    private let productDict: [String: String] = [
        "com.hemline.subscription.monthly": "Monthly",
        "com.hemline.subscription.yearly": "Yearly"
    ]
    
    init() {
        // Check initial subscription status
        Task {
            await updateSubscriptionStatus()
        }
        
        // Listen for transaction updates (e.g. renewals, external purchases)
        Task {
            for await result in Transaction.updates {
                await handle(transactionVerification: result)
            }
        }
    }
    
    func fetchProducts() async {
        isLoading = true
        do {
            let products = try await Product.products(for: productDict.keys)
            self.products = products.sorted { $0.price < $1.price } // Sort by price usually puts monthly first
            isLoading = false
        } catch {
            errorMessage = "Could not load subscription options."
            isLoading = false
        }
    }
    
    func purchase(_ product: Product) async {
        isLoading = true
        do {
            let result = try await product.purchase()
            
            switch result {
            case .success(let verification):
                await handle(transactionVerification: verification)
            case .userCancelled:
                break
            case .pending:
                break
            @unknown default:
                break
            }
            isLoading = false
        } catch {
            errorMessage = "Purchase failed. Please try again."
            isLoading = false
        }
    }
    
    private func handle(transactionVerification result: VerificationResult<Transaction>) async {
        switch result {
        case .verified(let transaction):
            // Check if the transaction is valid and not revoked
            if transaction.revocationDate == nil {
                self.isSubscribed = true
            } else {
                self.isSubscribed = false
            }
            
            // Always finish the transaction
            await transaction.finish()
            
        case .unverified:
            // Transaction failed verification
            break
        }
    }
    
    func updateSubscriptionStatus() async {
        var hasActiveSubscription = false
        
        // Iterate through all current entitlements
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                // Check if it's one of our subscription products and not revoked
                if productDict.keys.contains(transaction.productID) && transaction.revocationDate == nil {
                    hasActiveSubscription = true
                }
            }
        }
        
        self.isSubscribed = hasActiveSubscription
        self.isSubscriptionLoaded = true
    }
    
    func restorePurchases() async {
        isLoading = true
        try? await AppStore.sync()
        await updateSubscriptionStatus()
        isLoading = false
    }
}
