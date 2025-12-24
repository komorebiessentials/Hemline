import SwiftUI

struct OnboardingView: View {
    @ObservedObject var user = HemlineUser.shared
    @State private var selectedTab = 0
    @State private var showBenefit1 = false
    @State private var showBenefit2 = false
    @State private var showBenefit3 = false
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Screen 1: Welcome
            ZStack {
                // Consistent Background (Matches ContentView)
                LinearGradient(
                    colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 30) {
                    Spacer()
                    
                    // Hero Icon/Logo
                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 180, height: 180)
                        .cornerRadius(40)
                        .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                        .padding(.bottom, 20)
                    
                    // Title
                    Text("HEMLINE")
                        .font(.system(size: 48, weight: .black, design: .serif))
                        .tracking(5)
                        .foregroundColor(.black)
                    
                    // Subtitle
                    VStack(spacing: 10) {
                        Text("AI-POWERED STYLIST")
                            .font(.caption)
                            .fontWeight(.bold)
                            .tracking(2)
                            .foregroundColor(.secondary)
                        
                        Text("Advice for your hair & outfit,\npowered by intelligence.")
                            .font(.system(size: 18, weight: .medium, design: .default))
                            .multilineTextAlignment(.center)
                            .foregroundColor(.primary.opacity(0.8))
                            .padding(.horizontal, 40)
                    }
                    
                    Spacer()
                    
                    // CTA Button
                    Button(action: {
                        withAnimation { selectedTab = 1 }
                    }) {
                        Text("Get Started")
                            .font(.headline)
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 55)
                            .background(Color.white)
                            .cornerRadius(30)
                            .shadow(color: .white.opacity(0.2), radius: 10, x: 0, y: 5)
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 50)
                }
            }
            .tag(0)
            
            // Screen 2: Value Prop (New)
            ZStack {
                // Background
                LinearGradient(
                    colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 30) {
                    Spacer()
                    
                    Text("Stop Guessing")
                        .font(.custom("PlayfairDisplay-Bold", size: 36))
                        .foregroundColor(.primary)
                        .padding(.top, 40)
                    
                    Text("Let AI handle the forecast.")
                        .font(.title3)
                        .foregroundColor(.secondary)
                    
                    VStack(alignment: .leading, spacing: 25) {
                        if showBenefit1 {
                            OnboardingBenefitRow(icon: "tshirt.fill", title: "Outfit Formulas", description: "Daily suggestions matched to the weather.")
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                        
                        if showBenefit2 {
                            OnboardingBenefitRow(icon: "scissors", title: "Hair Forecasts", description: "Know when to expect frizz or flat hair.")
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                        
                        if showBenefit3 {
                            OnboardingBenefitRow(icon: "clock.fill", title: "Hourly Insights", description: "Plan your look for the whole day.")
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .padding(30)
                    .background(.ultraThinMaterial)
                    .cornerRadius(30)
                    .padding(.horizontal)
                    .frame(minHeight: 300) // Reserve space to prevent jumpiness if needed, or let it grow
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation { selectedTab = 2 }
                    }) {
                        Text("Continue")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(width: 140, height: 50)
                            .background(Color.black)
                            .cornerRadius(25)
                            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                            .opacity(showBenefit3 ? 1 : 0) // Only show button after benefits
                            .animation(.easeIn.delay(0.5), value: showBenefit3)
                    }
                    .padding(.bottom, 50)
                }
            }
            .tag(1)
            .onAppear {
                // Reset if needed, or just animate in
                if !showBenefit1 {
                    withAnimation(.easeOut(duration: 0.6).delay(0.2)) { showBenefit1 = true }
                    withAnimation(.easeOut(duration: 0.6).delay(1.0)) { showBenefit2 = true }
                    withAnimation(.easeOut(duration: 0.6).delay(1.8)) { showBenefit3 = true }
                }
            }
            
            // Screen 3: Details
            ZStack {
                // Background (Same as others)
                LinearGradient(
                    colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 30) {
                    Spacer()
                    
                    Text("Tell us about you")
                        .font(.custom("PlayfairDisplay-Bold", size: 36))
                        .foregroundColor(.primary)
                        .padding(.top, 40)
                    
                    VStack(spacing: 25) {
                        PremiumSelector(
                            title: "I identify as...",
                            options: UserSex.allCases,
                            selection: $user.sex
                        )
                        
                        PremiumSelector(
                            title: "My main hair struggle is...",
                            options: HairType.allCases,
                            selection: $user.hairType
                        )
                        
                        PremiumSelector(
                            title: "I prefer...",
                            options: TemperatureUnit.allCases,
                            selection: $user.unit
                        )
                        
                        // Age Selector
                        VStack(alignment: .leading, spacing: 10) {
                            Text("I am...")
                                .font(.headline)
                                .foregroundColor(.primary.opacity(0.8))
                                .padding(.leading, 5)
                            
                            HStack {
                                Text("\(user.age) years old")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.primary)
                                
                                Spacer()
                                
                                Stepper("", value: $user.age, in: 13...100)
                                    .labelsHidden()
                            }
                            .padding()
                            .background(Color.white.opacity(0.4))
                            .cornerRadius(24)
                            .overlay(
                                RoundedRectangle(cornerRadius: 24)
                                    .stroke(Color.white.opacity(0.5), lineWidth: 1)
                            )
                        }
                    }
                    .padding(25)
                    .background(.ultraThinMaterial)
                    .cornerRadius(30)
                    .shadow(color: Color.black.opacity(0.05), radius: 20, x: 0, y: 10)
                    .padding(.horizontal)
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation { selectedTab = 3 }
                    }) {
                        Text("Next")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(width: 120, height: 50)
                            .background(Color.black)
                            .cornerRadius(25)
                            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                    }
                    .padding(.bottom, 50)
                }
            }
            .tag(2)
            
            // Screen 4: Location Permission
            ZStack {
                LinearGradient(
                    colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    Spacer()
                    
                    Image(systemName: "location.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.black)
                        .padding(.bottom, 10)
                    
                    Text("Your Local Forecast")
                        .font(.custom("PlayfairDisplay-Bold", size: 30))
                    
                    Text("We need your location to give you personalized weather-based outfit advice.")
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 40)
                    
                    Spacer()
                    
                    Button("Enable Location") {
                        Task {
                            // Request location permission and wait for response
                            _ = await LocationService.shared.fetchLocation()
                            // Move to next screen regardless of result
                            await MainActor.run {
                                withAnimation { selectedTab = 4 }
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.black)
                    
                    Button("Skip for Now") {
                        withAnimation { selectedTab = 4 }
                    }
                    .foregroundColor(.gray)
                    .padding(.bottom, 50)
                }
            }
            .tag(3)
            
            // Screen 5: Notifications
            VStack(spacing: 20) {
                Text("Stay Flawless")
                    .font(.custom("PlayfairDisplay-Bold", size: 30))
                Text("We only alert you when your outfit is at risk.")
                    .multilineTextAlignment(.center)
                    .padding()
                
                Button("Enable Notifications") {
                    NotificationManager.shared.requestPermission { _ in
                        // Proceed after user makes a choice (granted or denied)
                        user.hasCompletedOnboarding = true
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.black)
                
                Button("Maybe Later") {
                    user.hasCompletedOnboarding = true
                }
                .foregroundColor(.gray)
            }
            .tag(4)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        .ignoresSafeArea()
    }
}

struct OnboardingBenefitRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.black)
                .frame(width: 40, height: 40)
                .background(Color.white)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
