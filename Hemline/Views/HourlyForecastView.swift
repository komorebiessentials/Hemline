import SwiftUI

struct HourlyForecastView: View {
    let hourly: [HourlyWeather]
    @ObservedObject var user = HemlineUser.shared
    
    @State private var selectedHour: HourlyWeather?
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("Next 12 Hours")
                .font(.headline)
                .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 15) {
                    ForEach(hourly.prefix(12)) { hour in
                        Button {
                            selectedHour = hour
                        } label: {
                            VStack(spacing: 10) {
                                Text(formatTime(hour.dt))
                                    .font(.caption)
                                    .foregroundColor(.primary)
                                
                                Image(systemName: iconFor(hour.weather.first?.icon ?? ""))
                                    .font(.title2)
                                    .foregroundColor(.primary)
                                
                                Text("\(Int(hour.temp))\(user.unit.symbol)")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                            }
                            .padding()
                            .background(.thinMaterial)
                            .cornerRadius(15)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .sheet(item: $selectedHour) { hour in
            HourlyAdviceLoader(hour: hour)
        }
    }
    
    func formatTime(_ dt: TimeInterval) -> String {
        let date = Date(timeIntervalSince1970: dt)
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        return formatter.string(from: date)
    }
    
    func iconFor(_ iconCode: String) -> String {
        // OpenWeatherMap icon codes: https://openweathermap.org/weather-conditions
        // d = day, n = night
        
        switch iconCode {
        case "01d": return "sun.max.fill"
        case "01n": return "moon.stars.fill"
        case "02d": return "cloud.sun.fill"
        case "02n": return "cloud.moon.fill"
        case "03d", "03n", "04d", "04n": return "cloud.fill"
        case "09d", "09n": return "cloud.drizzle.fill"
        case "10d": return "cloud.sun.rain.fill"
        case "10n": return "cloud.moon.rain.fill"
        case "11d", "11n": return "cloud.bolt.fill"
        case "13d", "13n": return "snow"
        case "50d", "50n": return "cloud.fog.fill"
        default: return "cloud.sun.fill" // Fallback
        }
    }
}

struct HourlyAdviceLoader: View {
    let hour: HourlyWeather
    
    @State private var advice: HemlineAdvice?
    @State private var isLoading = true
    
    // Roast State
    @State private var currentRoastIndex = 0
    @State private var roastTimer: Timer?
    
    private let loadingRoasts = [
        "Judging your outfit...",
        "Consulting the fashion gods...",
        "Calculating frizz factor...",
        "Analyzing humidity levels...",
        "Reviewing your life choices...",
        "Checking with Vogue...",
        "Summoning the glam squad..."
    ]
    
    var body: some View {
        Group {
            if isLoading {
                VStack(spacing: 20) {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.primary)
                    
                    Text(loadingRoasts[currentRoastIndex])
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .id("hourlyRoastText")
                        .transition(.opacity)
                }
                .onAppear { startRoastRotation() }
                .onDisappear { stopRoastRotation() }
            } else if let advice = advice {
                HourlyAdviceSheet(hour: hour, advice: advice)
                    .transition(.opacity.animation(.easeInOut))
            } else {
                // Error State
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    
                    Text("Hourly Breakdown Failed")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("Could not fetch advice for this hour.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button {
                        Task { await loadAdvice() }
                    } label: {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Retry")
                        }
                        .fontWeight(.medium)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.primary)
                        .foregroundColor(Color(.systemBackground))
                        .cornerRadius(20)
                    }
                }
            }
        }
        .presentationDetents([.medium])
        .task {
            // Wait a tiny bit to allow the transition to happen smoothly
            // using task so it auto-triggers on appear
            await loadAdvice()
        }
    }
    
    @MainActor
    private func loadAdvice() async {
        isLoading = true
        // Optional: Small artificial delay if API is super fast to show the "Judging" text briefly?
        // try? await Task.sleep(nanoseconds: 500_000_000)
        
        advice = await HemlineBrain.shared.fetchHourlyAdvice(for: hour)
        isLoading = false
    }
    
    private func startRoastRotation() {
        currentRoastIndex = 0
        roastTimer?.invalidate()
        roastTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            withAnimation {
                currentRoastIndex = (currentRoastIndex + 1) % loadingRoasts.count
            }
        }
    }
    
    private func stopRoastRotation() {
        roastTimer?.invalidate()
        roastTimer = nil
    }
}
