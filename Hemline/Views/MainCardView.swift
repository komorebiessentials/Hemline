import SwiftUI

struct MainCardView: View {
    let weather: WeatherResponse
    let advice: HemlineAdvice?
    let isLoading: Bool
    let onRetry: () -> Void
    @ObservedObject var user = HemlineUser.shared
    
    @State private var isAnimating = false
    @State private var showDetail = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading) {
                    Text("Now")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(Int(weather.current.temp))\(user.unit.symbol)")
                        .font(.system(size: 60, weight: .thin))
                    
                    HStack {
                        Image(systemName: "location.fill")
                            .font(.caption)
                        Text(user.lastCity)
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Premium Animated Icon
                // Always derive mood from actual weather data for consistency
                MoodIcon(mood: deriveMood(from: weather.current))
                    .frame(width: 60, height: 60)
            }

            
            HStack(spacing: 20) {
                Label("\(weather.current.humidity)%", systemImage: "humidity")
                Label("\(Int(weather.current.wind_speed)) mph", systemImage: "wind")
            }
            .font(.subheadline)
            .foregroundColor(.secondary)
            
            Divider()
                .background(Color.white.opacity(0.5))
            
            // Advice Section
            if let advice = advice {
                VStack(alignment: .leading, spacing: 15) {
                    AdviceRow(icon: "tshirt", title: "Outfit", text: advice.outfit_advice)
                    AdviceRow(icon: "scissors", title: "Hair", text: advice.hair_advice)
                    
                    if let proTip = advice.pro_tip {
                        HStack(spacing: 12) {
                            Image(systemName: "lightbulb.fill")
                                .font(.headline)
                                .foregroundColor(.yellow)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("PRO TIP")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.secondary)
                                
                                Text(proTip)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(.primary)
                            }
                        }
                        .padding(.vertical, 5)
                        .padding(.horizontal, 10)
                        .background(Color.yellow.opacity(0.1))
                        .cornerRadius(10)
                    }
                    
                    HStack {
                        Spacer()
                        Text("Tap for details")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 2)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    showDetail = true
                }
            } else if isLoading {
                // Loading State with Rotating Roasts
                VStack(spacing: 10) {
                    ProgressView()
                        .tint(.primary)
                    
                    Text(loadingRoasts[currentRoastIndex])
                        .font(.custom("PlayfairDisplay-Italic", size: 16))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .id("roastText") // Force redraw for animation if needed
                        .transition(.opacity)
                }
                .frame(maxWidth: .infinity, minHeight: 100)
                .padding()
                .onAppear {
                    startRoastRotation()
                }
                .onDisappear {
                    stopRoastRotation()
                }
            } else {
                // Error State
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    
                    Text("Style Breakdown Failed")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("The fashion gods are silent right now.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button(action: onRetry) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Retry Analysis")
                        }
                        .fontWeight(.medium)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.primary)
                        .foregroundColor(Color(.systemBackground))
                        .cornerRadius(20)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 100)
                .padding()
            }
            

        }
        .padding(25)
        .background(.ultraThinMaterial)
        .cornerRadius(30)
        .shadow(color: Color.black.opacity(0.1), radius: 20, x: 0, y: 10)
        .padding(.horizontal) // Added padding back for breathing room
        .sheet(isPresented: $showDetail) {
            if let advice = advice {
                DetailedAdviceView(advice: advice)
            }
        }
    }
    
    func deriveMood(from current: CurrentWeather) -> String {
        var mood = ""
        
        // 1. Check for extreme conditions first
        if current.wind_speed > 20 { mood = "windy" }
        else if current.humidity > 85 { mood = "humid" }
        else {
            // 2. Check Temperature (Handle both units)
            let tempC = user.unit == .celsius ? current.temp : (current.temp - 32) * 5/9
            
            if tempC > 30 { mood = "heat" }
            else if tempC < 5 { mood = "cold" }
            else {
                // 3. Fallback to weather condition
                mood = current.weather.first?.main.lowercased() ?? "clear"
            }
        }
        
        // 4. Check for Night Time
        if let sunrise = current.sunrise, let sunset = current.sunset {
            let now = Date().timeIntervalSince1970
            let isNight = now < sunrise || now > sunset
            
            if isNight {
                mood += "_night"
            }
        }
        
        return mood
    }
    
    // MARK: - Loading Logic
    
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

struct AdviceRow: View {
    let icon: String
    let title: String
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.primary)
                .frame(width: 25)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
                
                Text(text)
                    .font(.custom("PlayfairDisplay-Regular", size: 16))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct MoodIcon: View {
    let mood: String
    @State private var animate = false
    
    var body: some View {
        ZStack {
            // Background Glow
            Circle()
                .fill(glowColor)
                .opacity(0.3)
                .blur(radius: 20)
                .scaleEffect(animate ? 1.2 : 1.0)
            
            // Icon
            Image(systemName: iconName)
                .font(.system(size: 60))
                .symbolRenderingMode(.multicolor)
                .foregroundStyle(iconColor)
                .rotationEffect(rotationAngle)
                .offset(y: animate ? -5 : 5)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
    
    var iconName: String {
        switch mood {
        case "windy": return "wind"
        case "rain", "rain_night": return "cloud.rain.fill"
        case "heat": return "sun.max.fill"
        case "cold", "cold_night": return "thermometer.snowflake"
        case "humid", "humid_night": return "cloud.fog.fill"
        case "sunny", "clear": return "sun.max.fill"
        case "sunny_night", "clear_night": return "moon.stars.fill"
        case "clouds", "cloudy": return "cloud.fill"
        case "clouds_night", "cloudy_night": return "cloud.moon.fill"
        case "windy_night": return "wind"
        case "heat_night": return "moon.stars.fill" // Hot night
        default: return "sparkles"
        }
    }
    
    var iconColor: Color {
        if mood.contains("night") {
            return .indigo
        }
        
        switch mood {
        case "windy": return .gray
        case "rain": return .blue
        case "heat": return .orange
        case "cold": return .cyan
        case "humid": return .purple
        case "sunny", "clear": return .yellow
        case "clouds", "cloudy": return .gray
        default: return .yellow
        }
    }
    
    var glowColor: Color {
        iconColor
    }
    
    var rotationAngle: Angle {
        mood == "windy" ? .degrees(animate ? 10 : -10) : .degrees(0)
    }
}

private func formattedDate(_ timestamp: TimeInterval) -> String {
    let date = Date(timeIntervalSince1970: timestamp)
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .full
    return formatter.localizedString(for: date, relativeTo: Date())
}
