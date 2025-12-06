import SwiftUI

struct HourlyAdviceSheet: View {
    let hour: HourlyWeather
    let advice: HemlineAdvice
    @ObservedObject var user = HemlineUser.shared
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ZStack {
                // Consistent Background
                // Solid Background for Readability
                Color(.systemBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Weather Header
                        HStack(spacing: 20) {
                            Image(systemName: iconFor(hour.weather.first?.main ?? ""))
                                .font(.system(size: 50))
                                .foregroundColor(.primary)
                            
                            VStack(alignment: .leading) {
                                Text(formatTime(hour.dt))
                                    .font(.title2)
                                    .fontWeight(.bold)
                                
                                Text("\(Int(hour.temp))\(user.unit.symbol)")
                                    .font(.title)
                                    .fontWeight(.heavy)
                                
                                Text("Feels like \(Int(hour.feels_like))\(user.unit.symbol)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.top)
                        
                        Divider()
                        
                        // Advice Section
                        VStack(alignment: .leading, spacing: 20) {
                            AdviceSection(title: "Hair", content: advice.hair_advice, reasoning: advice.hair_reasoning)
                            AdviceSection(title: "Outfit", content: advice.outfit_advice, reasoning: advice.outfit_reasoning)
                            
                            if let proTip = advice.pro_tip {
                                HStack(spacing: 12) {
                                    Image(systemName: "lightbulb.fill")
                                        .font(.title2)
                                        .foregroundColor(.yellow)
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("PRO TIP")
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundColor(.secondary)
                                        
                                        Text(proTip)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                    }
                                }
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.yellow.opacity(0.1))
                                .cornerRadius(12)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
    
    func formatTime(_ dt: TimeInterval) -> String {
        let date = Date(timeIntervalSince1970: dt)
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
    
    func iconFor(_ main: String) -> String {
        switch main.lowercased() {
        case "clear": return "sun.max.fill"
        case "clouds": return "cloud.fill"
        case "rain": return "cloud.rain.fill"
        case "snow": return "snow"
        default: return "cloud.sun.fill"
        }
    }
}

struct AdviceSection: View {
    let title: String
    let content: String
    let reasoning: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
            
            Text(content)
                .font(.body)
                .fontWeight(.medium)
            
            if let reasoning = reasoning {
                Text(reasoning)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(16)
    }
}
