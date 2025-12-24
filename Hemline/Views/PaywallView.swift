import SwiftUI
import StoreKit

struct PaywallView: View {
    @StateObject var storeKit = StoreKitManager.shared
    @Environment(\.dismiss) var dismiss
    @State private var selectedProduct: Product?
    @State private var animateContent = false
    
    var body: some View {
        ZStack {
            backgroundView
            
            VStack(spacing: 0) {
                // Removed headerView (Cancel button)
                
                VStack(spacing: 0) {
                    Spacer()
                    
                    logoView
                        .scaleEffect(animateContent ? 1 : 0.8)
                        .opacity(animateContent ? 1 : 0)
                    
                    Spacer()
                    
                    VStack(spacing: 4) {
                        Text("Unlock Full Access")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .textCase(.uppercase)
                            .tracking(2)
                            .foregroundColor(.white.opacity(0.8))
                        
                        Text("Try Premium Free")
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundColor(.white)
                    }
                    .opacity(animateContent ? 1 : 0)
                    .offset(y: animateContent ? 0 : 20)
                    
                    Spacer()
                    
                    benefitsView
                        .opacity(animateContent ? 1 : 0)
                        .offset(y: animateContent ? 0 : 30)
                    
                    Spacer()
                    
                    subscriptionOptionsView
                        .opacity(animateContent ? 1 : 0)
                        .offset(y: animateContent ? 0 : 40)
                    
                    Spacer()
                    
                    ctaButtonView
                        .opacity(animateContent ? 1 : 0)
                        .offset(y: animateContent ? 0 : 50)
                    
                    footerLinksView
                        .opacity(animateContent ? 1 : 0)
                        .padding(.bottom, 10)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
            }
        }
        .task {
            await storeKit.fetchProducts()
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                animateContent = true
            }
        }
        .onChange(of: storeKit.products) { _, products in
            if let yearly = products.first(where: { $0.subscription?.subscriptionPeriod.unit == .year }) {
                selectedProduct = yearly
            } else {
                selectedProduct = products.first
            }
        }
        .onChange(of: storeKit.isSubscribed) { _, isSubscribed in
            if isSubscribed {
                dismiss()
            }
        }
    }
    
    // MARK: - Subviews
    
    private var backgroundView: some View {
        ZStack {
            LinearGradient(
                colors: [Color.orange.opacity(0.8), Color.blue.opacity(0.6)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Abstract shapes for depth
            GeometryReader { proxy in
                Circle()
                    .fill(Color.white.opacity(0.1))
                    .blur(radius: 50)
                    .frame(width: 300, height: 300)
                    .position(x: proxy.size.width * 0.8, y: proxy.size.height * 0.2)
                
                Circle()
                    .fill(Color.orange.opacity(0.3))
                    .blur(radius: 60)
                    .frame(width: 250, height: 250)
                    .position(x: proxy.size.width * 0.2, y: proxy.size.height * 0.8)
            }
        }
        .ignoresSafeArea()
    }
    
    private var logoView: some View {
        PaywallLogoView()
            .shadow(color: .black.opacity(0.2), radius: 20, x: 0, y: 10)
            .scaleEffect(0.8) // Slightly smaller to save space
    }
    
    private var benefitsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            BenefitRow(icon: "tshirt", text: "Weather-Perfect Outfit Formulas")
            BenefitRow(icon: "sparkles", text: "Custom Hair & Frizz Forecasts")
            BenefitRow(icon: "clock", text: "Hourly Pro Tips & Insights")
            BenefitRow(icon: "cloud.sun", text: "Live Weather & Forecasts")
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(.white.opacity(0.2), lineWidth: 1)
        )
    }
    
    private var subscriptionOptionsView: some View {
        Group {
            if storeKit.isLoading {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.5)
                    .padding()
            } else {
                VStack(spacing: 10) {
                    let monthlyProduct = storeKit.products.first { $0.subscription?.subscriptionPeriod.unit == .month }
                    
                    ForEach(storeKit.products) { product in
                        PlanCard(
                            product: product,
                            monthlyProduct: monthlyProduct,
                            isSelected: selectedProduct == product,
                            action: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    selectedProduct = product
                                }
                            }
                        )
                    }
                }
            }
        }
    }
    
    private var ctaButtonView: some View {
        VStack(spacing: 10) {
            Button(action: {
                if let product = selectedProduct {
                    Task { await storeKit.purchase(product) }
                }
            }) {
                Text("Start 7-Day Free Trial")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        LinearGradient(
                            colors: [Color.orange, Color.orange.opacity(0.8)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .cornerRadius(25)
                    .shadow(color: .orange.opacity(0.4), radius: 10, x: 0, y: 5)
                    .overlay(
                        RoundedRectangle(cornerRadius: 25)
                            .stroke(.white.opacity(0.3), lineWidth: 1)
                    )
            }
            
            // Explicitly state what happens after the trial
            if let product = selectedProduct {
                Text(trialTermsString(for: product))
                    .font(.caption2)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white.opacity(0.9)) // INCREASED OPACITY
                    .padding(.horizontal)
            } else {
                Text("Recurring billing. Cancel anytime.")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.9)) 
            }
        }
    }
    
    private var footerLinksView: some View {
        VStack(spacing: 8) {
            Button("Restore Purchases") {
                Task { await storeKit.restorePurchases() }
            }
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundColor(.white.opacity(1.0)) // INCREASED OPACITY
            
            HStack(spacing: 15) {
                Link("Terms of Use", destination: URL(string: "https://komorebiessentials.github.io/Hemline_Terms/terms.html")!)
                Link("Privacy Policy", destination: URL(string: "https://komorebiessentials.github.io/Hemline_Terms/privacy.html")!)
            }
            .font(.caption2)
            .foregroundColor(.white.opacity(0.9)) // INCREASED OPACITY & BOLDER TEXT
            .fontWeight(.medium)
        }
    }

    // Helper to generate the compliant string
    private func trialTermsString(for product: Product) -> String {
        let price = product.displayPrice
        let period = product.subscriptionDurationString // e.g., "/ year"
        return "7-day free trial, then \(price)\(period). Recurring billing. Cancel anytime."
    }

}

struct BenefitRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 20)
            
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.95))
                .fixedSize(horizontal: false, vertical: true) // Allow text to wrap if needed
            
            Spacer()
        }
    }
}

struct PlanCard: View {
    let product: Product
    let monthlyProduct: Product?
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                // Radio Button
                ZStack {
                    Circle()
                        .stroke(isSelected ? Color.white : Color.white.opacity(0.3), lineWidth: 2)
                        .frame(width: 20, height: 20)
                    
                    if isSelected {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 12, height: 12)
                    }
                }
                .padding(.trailing, 6)
                
                    VStack(alignment: .leading, spacing: 2) {
                    Text(product.subscriptionPeriodString)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                    
                    if let savings = calculateSavings() {
                        Text(savings)
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white)
                            .cornerRadius(4)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 0) {
                    Text(product.displayPrice)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                    
                    Text(product.subscriptionDurationString)
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.7))
                }
            }
            .padding(16)
            .background(
                ZStack {
                    if isSelected {
                        Color.white.opacity(0.15)
                    } else {
                        Color.black.opacity(0.1)
                    }
                }
                .background(.ultraThinMaterial)
            )
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.white : Color.white.opacity(0.1), lineWidth: isSelected ? 2 : 1)
            )
            .scaleEffect(isSelected ? 1.02 : 1.0)
            .animation(.spring(response: 0.3), value: isSelected)
        }
        .buttonStyle(.plain)
    }
    
    func calculateSavings() -> String? {
        guard let period = product.subscription?.subscriptionPeriod, period.unit == .year,
              let monthly = monthlyProduct else { return nil }
        
        let yearlyPrice = NSDecimalNumber(decimal: product.price).doubleValue
        let monthlyPrice = NSDecimalNumber(decimal: monthly.price).doubleValue
        
        // Calculate total cost if paying monthly for a year
        let totalMonthlyCost = monthlyPrice * 12
        
        guard totalMonthlyCost > 0 else { return nil }
        
        let savings = totalMonthlyCost - yearlyPrice
        let percentage = (savings / totalMonthlyCost) * 100
        
        if percentage <= 0 { return nil }
        
        return "SAVE \(Int(percentage))%"
    }
    
}

fileprivate extension Product {
    var subscriptionPeriodString: String {
        guard let period = self.subscription?.subscriptionPeriod else { return self.displayName }
        switch period.unit {
        case .month: return "Monthly"
        case .year: return "Yearly"
        default: return self.displayName
        }
    }
    
    var subscriptionDurationString: String {
        guard let period = self.subscription?.subscriptionPeriod else { return "" }
        switch period.unit {
        case .month: return "/ month"
        case .year: return "/ year"
        default: return ""
        }
    }

}

// MARK: - Animated Logo
struct PaywallLogoView: View {
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            // Outer pulsing circle
            Circle()
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                .frame(width: 80, height: 80)
                .scaleEffect(isAnimating ? 1.2 : 0.8)
                .opacity(isAnimating ? 0.0 : 0.5)
            
            // Inner glowing circle
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [.white.opacity(0.4), .clear]),
                        center: .center,
                        startRadius: 0,
                        endRadius: 40
                    )
                )
                .frame(width: 60, height: 60)
                .scaleEffect(isAnimating ? 1.1 : 0.9)
            
            // Icon
            Image(systemName: "sparkles")
                .font(.system(size: 30))
                .foregroundColor(.white)
                .shadow(color: .white.opacity(0.8), radius: 10)
                .scaleEffect(isAnimating ? 1.1 : 1.0)
        }
        .onAppear {
            withAnimation(Animation.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                isAnimating = true
            }
        }
    }
}

// Helper for Corner Radius
struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}
