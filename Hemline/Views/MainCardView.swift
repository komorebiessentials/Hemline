import SwiftUI

struct MainCardView: View {
    let weather: WeatherResponse
    let advice: HemlineAdvice?
    @ObservedObject var user = HemlineUser.shared
    
    @State private var isAnimating = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading) {
                    Text("Now")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(Int(weather.current.temp))\(user.unit.symbol)")
                        .font(.system(size: 70, weight: .thin))
                }
                
                Spacer()
                
                // Premium Animated Icon
                if let mood = advice?.mood {
                    MoodIcon(mood: mood)
                        .frame(width: 80, height: 80)
                } else {
                    Image(systemName: "cloud.sun.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                }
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
                }
            } else {
                Text("Consulting the fashion gods...")
                    .font(.caption)
                    .italic()
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            }
        }
        .padding(25)
        .background(.ultraThinMaterial)
        .cornerRadius(30)
        .shadow(color: Color.black.opacity(0.1), radius: 20, x: 0, y: 10)
        .padding()
    }
}

struct AdviceRow: View {
    let icon: String
    let title: String
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.primary)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 5) {
                Text(title.uppercased())
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
                
                Text(text)
                    .font(.custom("PlayfairDisplay-Regular", size: 18))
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
        case "rain": return "cloud.rain.fill"
        case "heat": return "sun.max.fill"
        case "cold": return "thermometer.snowflake"
        case "humid": return "cloud.fog.fill"
        default: return "sparkles"
        }
    }
    
    var iconColor: Color {
        switch mood {
        case "windy": return .gray
        case "rain": return .blue
        case "heat": return .orange
        case "cold": return .cyan
        case "humid": return .purple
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
