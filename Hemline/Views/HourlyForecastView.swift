import SwiftUI

struct HourlyForecastView: View {
    let hourly: [HourlyWeather]
    @ObservedObject var user = HemlineUser.shared
    
    var body: some View {
        VStack(alignment: .leading) {
            Text("Next 12 Hours")
                .font(.headline)
                .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 15) {
                    ForEach(hourly.prefix(12)) { hour in
                        VStack(spacing: 10) {
                            Text(formatTime(hour.dt))
                                .font(.caption)
                            
                            Image(systemName: iconFor(hour.weather.first?.main ?? ""))
                                .font(.title2)
                            
                            Text("\(Int(hour.temp))\(user.unit.symbol)")
                                .font(.headline)
                        }
                        .padding()
                        .background(.thinMaterial)
                        .cornerRadius(15)
                    }
                }
                .padding(.horizontal)
            }
        }
    }
    
    func formatTime(_ dt: TimeInterval) -> String {
        let date = Date(timeIntervalSince1970: dt)
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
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
