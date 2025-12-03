import SwiftUI

struct ContentView: View {
    @ObservedObject var user = HemlineUser.shared
    @StateObject var brain = HemlineBrain.shared
    @State private var showSettings = false
    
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
        ZStack {
            backgroundGradient
                .ignoresSafeArea()
            
            if !user.hasCompletedOnboarding {
                OnboardingView()
            } else {
                ScrollView {
                    VStack(spacing: 20) {
                        // Header
                        // Header
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(timeBasedGreeting)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text(user.name.isEmpty ? (brain.currentAdvice?.compliment ?? "Gorgeous") : user.name)
                                    .font(.custom("PlayfairDisplay-Bold", size: 30))
                                
                                if let weather = brain.currentWeather {
                                    Text("Updated \(formattedDate(weather.current.dt))")
                                        .font(.caption2)
                                        .foregroundColor(.secondary.opacity(0.7))
                                }
                            }
                            
                            Spacer()
                            
                            HStack(spacing: 15) {
                                // Refresh Button
                                Button(action: {
                                    Task { await brain.refreshData() }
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
                        
                        if let weather = brain.currentWeather {
                            MainCardView(weather: weather, advice: brain.currentAdvice)
                            HourlyForecastView(hourly: weather.hourly)
                        } else if brain.isLoading {
                            LoadingView()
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
                }
                .refreshable {
                    await brain.refreshData()
                }
                .task {
                    // Fetch data when this view appears
                    // Brain handles cache logic (1 hour check), so we can safely call this every time
                    await brain.refreshData()
                }
            }
        }
        .onChange(of: user.hasCompletedOnboarding) { completed in
            if completed {
                Task { await brain.refreshData() }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
    
    private func formattedDate(_ timestamp: TimeInterval) -> String {
        let date = Date(timeIntervalSince1970: timestamp)
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    var timeBasedGreeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good Morning,"
        case 12..<17: return "Good Afternoon,"
        case 17..<22: return "Good Evening,"
        default: return "Good Night,"
        }
    }
}
