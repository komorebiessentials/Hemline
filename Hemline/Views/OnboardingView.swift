import SwiftUI

struct OnboardingView: View {
    @ObservedObject var user = HemlineUser.shared
    @State private var selectedTab = 0
    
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
                        
                        Text("Savage advice for your hair & outfit,\npowered by intelligence.")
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
            
            // Screen 2: Details
            VStack(spacing: 30) {
                Text("Tell us about you")
                    .font(.custom("PlayfairDisplay-Bold", size: 30))
                
                VStack(alignment: .leading) {
                    Text("I identify as...")
                        .font(.headline)
                    Picker("Sex", selection: $user.sex) {
                        ForEach(UserSex.allCases, id: \.self) { sex in
                            Text(sex.rawValue).tag(sex)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                VStack(alignment: .leading) {
                    Text("My main hair struggle is...")
                        .font(.headline)
                    Picker("Hair", selection: $user.hairType) {
                        ForEach(HairType.allCases, id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                VStack(alignment: .leading) {
                    Text("I prefer...")
                        .font(.headline)
                    Picker("Unit", selection: $user.unit) {
                        ForEach(TemperatureUnit.allCases, id: \.self) { unit in
                            Text(unit.rawValue).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Button("Next") {
                    withAnimation { selectedTab = 2 }
                }
                .buttonStyle(.borderedProminent)
                .tint(.black)
            }
            .padding()
            .tag(1)
            
            // Screen 3: Permissions
            VStack(spacing: 20) {
                Text("Stay Flawless")
                    .font(.custom("PlayfairDisplay-Bold", size: 30))
                Text("We only alert you when your outfit is at risk.")
                    .multilineTextAlignment(.center)
                    .padding()
                
                Button("Enable Notifications") {
                    NotificationManager.shared.requestPermission()
                    user.hasCompletedOnboarding = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.black)
                
                Button("Maybe Later") {
                    user.hasCompletedOnboarding = true
                }
                .foregroundColor(.gray)
            }
            .tag(2)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        .ignoresSafeArea()
    }
}
