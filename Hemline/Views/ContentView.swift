import SwiftUI
import StoreKit
import AVFoundation

struct ContentView: View {
    @ObservedObject var user = HemlineUser.shared
    @StateObject var brain = HemlineBrain.shared
    @State private var showSettings = false
    @State private var isSplashActive = true
    
    @State private var typewrittenText = ""
    @State private var shimmerOffset: CGFloat = -200 // Start off-screen left
    @State private var audioPlayer: AVAudioPlayer?
    
    // Dynamic background based on weather
    var backgroundGradient: LinearGradient {
        // TODO: Logic to change based on weather
        return LinearGradient(
            colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    var body: some View {
        Group {
            if !storeKit.isSubscriptionLoaded || isSplashActive {
                // Splash Screen / Loading State
                ZStack {
                    backgroundGradient
                        .ignoresSafeArea()
                    
                    VStack(spacing: 20) {
                        Image("Logo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 150, height: 150)
                            .cornerRadius(35)
                            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                        
                        ZStack {
                            // Base Text
                            Text(typewrittenText)
                                .font(.custom("PlayfairDisplay-Bold", size: 32))
                                .tracking(5)
                                .foregroundColor(.primary)
                            
                            // Shimmer Overlay
                            Text(typewrittenText)
                                .font(.custom("PlayfairDisplay-Bold", size: 32))
                                .tracking(5)
                                .foregroundColor(.clear)
                                .overlay(
                                    Rectangle()
                                        .fill(
                                            LinearGradient(
                                                gradient: Gradient(colors: [.clear, .white.opacity(0.8), .clear]),
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .rotationEffect(.degrees(20))
                                        .offset(x: shimmerOffset)
                                        .mask(
                                            Text(typewrittenText)
                                                .font(.custom("PlayfairDisplay-Bold", size: 32))
                                                .tracking(5)
                                        )
                                )
                        }
                        .frame(height: 40)
                    }
                }
                .task {
                    // Typewriter effect
                    let fullText = "HEMLINE"
                    typewrittenText = ""
                    for char in fullText {
                        typewrittenText.append(char)
                        try? await Task.sleep(nanoseconds: 150_000_000) // 0.15s per char
                    }
                    
                    // Play Sound
                    playSound()
                    
                    // Shimmer effect (Flash)
                    withAnimation(.linear(duration: 0.8)) {
                        shimmerOffset = 200 // Move to off-screen right
                    }
                    
                    // Wait for shimmer to finish + small pause
                    try? await Task.sleep(nanoseconds: 1 * 1_000_000_000)
                    
                    withAnimation {
                        isSplashActive = false
                    }
                }
            } else {
                ZStack {
                    backgroundGradient
                        .ignoresSafeArea()
                    
                    if !user.hasCompletedOnboarding {
                        OnboardingView()
                    } else if brain.isLoading && (brain.currentWeather == nil || isUsingDefaultLocation) {
                        // Show loading if: loading AND (no weather OR still using NYC defaults)
                        LoadingView()
                    } else if isUsingDefaultLocation && brain.currentWeather == nil {
                        // Still waiting for location - show loading
                        LoadingView()
                    } else {
                        GeometryReader { geometry in
                            ScrollView {
                                VStack(spacing: 0) {
                                    // Header
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 5) {
                                            Text(timeBasedGreeting)
                                                .font(.subheadline)
                                                .foregroundColor(.secondary)
                                            Text(user.name.isEmpty ? (brain.currentAdvice?.compliment ?? "Gorgeous") : user.name)
                                                .font(.custom("PlayfairDisplay-Bold", size: 30))
                                            
                                            
                                        }
                                        
                                        Spacer()
                                        
                                        HStack(spacing: 15) {
                                            // Refresh Button
                                            Button(action: {
                                                Task { await brain.refreshData(forceRefresh: true) }
                                            }) {
                                                Image(systemName: "arrow.clockwise")
                                                    .font(.system(size: 20, weight: .medium))
                                                    .foregroundColor(brain.isLoading ? .gray : .primary)
                                                    .rotationEffect(.degrees(brain.isLoading ? 360 : 0))
                                                    .animation(brain.isLoading ? Animation.linear(duration: 1).repeatForever(autoreverses: false) : .default, value: brain.isLoading)
                                            }
                                            .disabled(brain.isLoading)
                                            
                                            // Settings/Profile Button
                                            Button(action: { showSettings = true }) {
                                                Image(systemName: "gearshape")
                                                    .font(.system(size: 24))
                                                    .foregroundColor(.primary)
                                            }
                                        }
                                    }
                                    .padding(.horizontal)
                                    .padding(.top)
                                    
                                    Spacer()
                                    
                                    // Location Context / Prompt
                                    if user.lastCity == "New York" && !user.hasCompletedOnboarding { // Simple check for now
                                        Text("Enable location for local weather")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                            .padding(.top, -10)
                                    }
                                    
                                    if let weather = brain.currentWeather {
                                        MainCardView(
                                            weather: weather,
                                            advice: brain.currentAdvice,
                                            isLoading: brain.isLoading,
                                            onRetry: {
                                                Task { await brain.refreshData(forceRefresh: true) }
                                            }
                                        )
                                        
                                        // Morning Ritual Card
                                        if brain.currentAdvice != nil {
                                            MorningRitualCard(advice: brain.currentAdvice)
                                                .padding(.top, 8)
                                        }
                                        
                                        Spacer()
                                        
                                        HourlyForecastView(hourly: weather.hourly)
                                    } else {
                                        VStack(spacing: 10) {
                                            if let error = brain.errorMessage {
                                                Text("Oops: \(error)")
                                                    .font(.caption)
                                                    .foregroundColor(.red)
                                                    .multilineTextAlignment(.center)
                                            }
                                            
                                            Button("Retry") {
                                                Task { await brain.refreshData() }
                                            }
                                            .buttonStyle(.bordered)
                                        }
                                        .padding()
                                    }
                                    
                                    
                                    Spacer()
                                }
                                .frame(minHeight: geometry.size.height)
                            }
                        }
                        .refreshable {
                            await brain.refreshData()
                        }
                        .task {
                            // Fetch data when this view appears, ONLY if subscribed AND we don't have data yet
                            // Guard against duplicate calls if already loading
                            if storeKit.isSubscribed && brain.currentWeather == nil && !brain.isLoading {
                                await brain.refreshData()
                            }
                            
                            // Track usage and ask for review if appropriate
                            user.updateUsageStats()
                            if user.shouldRequestReview {
                                // Delay slightly to not interrupt the user immediately
                                try? await Task.sleep(nanoseconds: 2 * 1_000_000_000)
                                requestReview()
                                user.markReviewRequested()
                            }
                        }
                    }
                }
                .onChange(of: user.hasCompletedOnboarding) { _, completed in
                    // Only trigger if not already loading
                    if completed && storeKit.isSubscribed && !brain.isLoading {
                        Task { await brain.refreshData(forceRefresh: true) }
                    }
                }
                .onChange(of: storeKit.isSubscribed) { _, isSubscribed in
                    // Only trigger if not already loading
                    if isSubscribed && user.hasCompletedOnboarding && !brain.isLoading {
                        Task { await brain.refreshData(forceRefresh: true) }
                    }
                }

                .onChange(of: user.unit) { _, newUnit in
                    brain.convertUnits(to: newUnit)
                }
                .sheet(isPresented: $showSettings) {
                    SettingsView()
                }
                .fullScreenCover(isPresented: Binding(
                    get: { !storeKit.isSubscribed && user.hasCompletedOnboarding },
                    set: { _ in }
                )) {
                    PaywallView()
                }
            }
        }
    }
    
    @StateObject var storeKit = StoreKitManager.shared
    @Environment(\.requestReview) var requestReview
    
    var timeBasedGreeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good Morning,"
        case 12..<17: return "Good Afternoon,"
        case 17..<22: return "Good Evening,"
        default: return "Good Night,"
        }
    }
    
    /// Returns true if user location is still the default NYC coordinates
    var isUsingDefaultLocation: Bool {
        abs(user.lastLatitude - 40.7128) < 0.01 && abs(user.lastLongitude - (-74.0060)) < 0.01
    }
    
    func playSound() {
        guard let url = Bundle.main.url(forResource: "splash_sound", withExtension: "mp3") else {
            #if DEBUG
            print("Sound file not found")
            #endif
            return
        }
        
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
        } catch {
            #if DEBUG
            print("Error playing sound: \(error.localizedDescription)")
            #endif
        }
    }
}
