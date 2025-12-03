import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 30) {
                Spacer()
                
                Text("Unlock the\nPro Stylist")
                    .font(.custom("PlayfairDisplay-Bold", size: 40))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                VStack(spacing: 15) {
                    FeatureRow(text: "Unlimited Savage Advice")
                    FeatureRow(text: "Hyper-Local Hair Forecasts")
                    FeatureRow(text: "Outfit Danger Alerts")
                }
                .padding()
                
                Spacer()
                
                Button(action: {
                    // RevenueCat Purchase Logic
                    /*
                    Purchases.shared.getOfferings { (offerings, error) in
                        if let package = offerings?.current?.availablePackages.first {
                            Purchases.shared.purchase(package: package) { (transaction, customerInfo, error, userCancelled) in
                                if customerInfo?.entitlements["pro"]?.isActive == true {
                                    dismiss()
                                }
                            }
                        }
                    }
                    */
                    dismiss() // Remove this when implementing real purchase
                }) {
                    Text("Subscribe for $4.99/mo")
                        .font(.headline)
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(30)
                }
                .padding(.horizontal)
                
                Button("Restore Purchases") {
                    /*
                    Purchases.shared.restorePurchases { (customerInfo, error) in
                        if customerInfo?.entitlements["pro"]?.isActive == true {
                            dismiss()
                        }
                    }
                    */
                }
                .font(.caption)
                .foregroundColor(.gray)
                
                Button("Maybe Later") {
                    dismiss()
                }
                .font(.caption)
                .foregroundColor(.gray)
                .padding(.bottom)
            }
        }
    }
}

struct FeatureRow: View {
    let text: String
    
    var body: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.white)
            Text(text)
                .foregroundColor(.white)
                .font(.headline)
            Spacer()
        }
    }
}
