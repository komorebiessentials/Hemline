import WidgetKit
import Combine

class HemlineBrain: ObservableObject {
    @Published var currentWeather: WeatherResponse?
    @Published var currentAdvice: HemlineAdvice?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let weatherService = WeatherService.shared
    private let openAIService = OpenAIService.shared
    private let notificationManager = NotificationManager.shared
    private let user = HemlineUser.shared
    
    static let shared = HemlineBrain()
    
    private init() {
        loadCachedForecast()
    }
    
    // MARK: - Data Fetching
    
    func refreshData() async {
        // Cache Check: Don't fetch if data is less than 1 hour old AND we have advice
        if let lastUpdate = currentWeather?.current.dt {
            let timeSinceUpdate = Date().timeIntervalSince1970 - lastUpdate
            if timeSinceUpdate < 3600 && currentAdvice != nil {
                print("Using cached data (age: \(Int(timeSinceUpdate))s)")
                return
            }
        }

        DispatchQueue.main.async { self.isLoading = true }
        
        // TODO: Get real location. Hardcoded to NYC for MVP/Dev
        let lat = 40.7128
        let lon = -74.0060
        
        do {
            let weather = try await weatherService.fetchWeather(lat: lat, lon: lon, unit: user.unit.apiValue)
            saveForecast(weather)
            
            // Fetch advice for right now
            let advice = await openAIService.getWittyAdvice(
                weatherDescription: weather.current.weather.first?.description ?? "unknown",
                temp: weather.current.temp,
                humidity: weather.current.humidity,
                windSpeed: weather.current.wind_speed,
                userSex: user.sex,
                hairType: user.hairType,
                unit: user.unit.symbol
            )
            
            if let advice = advice {
                saveAdvice(advice)
            }
            
            DispatchQueue.main.async {
                self.currentWeather = weather
                self.currentAdvice = advice
                self.isLoading = false
            }
            
            await analyzeAndSchedule(weather: weather)
            updateWidgetData(weather: weather)
            
        } catch {
            DispatchQueue.main.async {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }
    
    // MARK: - Persistence
    
    private func saveForecast(_ weather: WeatherResponse) {
        if let data = try? JSONEncoder().encode(weather) {
            let url = getDocumentsDirectory().appendingPathComponent("weather_cache.json")
            try? data.write(to: url)
        }
    }
    
    private func saveAdvice(_ advice: HemlineAdvice) {
        if let data = try? JSONEncoder().encode(advice) {
            let url = getDocumentsDirectory().appendingPathComponent("advice_cache.json")
            try? data.write(to: url)
        }
    }
    
    private func loadCachedForecast() {
        let url = getDocumentsDirectory().appendingPathComponent("weather_cache.json")
        if let data = try? Data(contentsOf: url),
           let weather = try? JSONDecoder().decode(WeatherResponse.self, from: data) {
            self.currentWeather = weather
        }
    }
    
    private func loadCachedAdvice() {
        let url = getDocumentsDirectory().appendingPathComponent("advice_cache.json")
        if let data = try? Data(contentsOf: url),
           let advice = try? JSONDecoder().decode(HemlineAdvice.self, from: data) {
            self.currentAdvice = advice
        }
    }
    
    private func getDocumentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    // MARK: - Widget Updates
    
    private func updateWidgetData(weather: WeatherResponse) {
        let humidity = weather.current.humidity
        let wind = weather.current.wind_speed
        
        var status = "Safe"
        if humidity > 80 || wind > 20 {
            status = "Critical"
        } else if humidity > 60 || wind > 15 {
            status = "Risky"
        }
        
        let icon = weather.current.weather.first?.icon ?? "sun.max.fill"
        // Map API icon to SF Symbol if needed, or just use a generic one for now
        // Simple mapping for demo:
        let sfSymbol: String
        if icon.contains("01") { sfSymbol = "sun.max.fill" }
        else if icon.contains("02") || icon.contains("03") || icon.contains("04") { sfSymbol = "cloud.fill" }
        else if icon.contains("09") || icon.contains("10") { sfSymbol = "cloud.rain.fill" }
        else if icon.contains("11") { sfSymbol = "cloud.bolt.fill" }
        else if icon.contains("13") { sfSymbol = "snow" }
        else { sfSymbol = "cloud.fog.fill" }
        
        let userDefaults = UserDefaults(suiteName: "group.com.hemline.app")
        userDefaults?.set(status, forKey: "frizzStatus")
        userDefaults?.set(sfSymbol, forKey: "weatherIcon")
        
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    // MARK: - Analysis & Notifications
    
    private func analyzeAndSchedule(weather: WeatherResponse) async {
        notificationManager.clearAllPending()
        
        let calendar = Calendar.current
        let now = Date()
        
        // Calculate schedule based on user settings
        var scheduleDates: [Date] = []
        let startOfDay = calendar.startOfDay(for: now)
        var nextTime = startOfDay.addingTimeInterval(user.notificationStartTime)
        
        // If start time is in the past for today, start from tomorrow? 
        // Or if frequency is high (e.g. hourly), find the next slot today.
        
        // Let's generate slots for today and tomorrow to be safe
        let endOfTomorrow = calendar.date(byAdding: .day, value: 2, to: startOfDay)!
        
        while nextTime < endOfTomorrow {
            if nextTime > now {
                scheduleDates.append(nextTime)
            }
            nextTime.addTimeInterval(user.notificationFrequency.timeInterval)
            
            // Limit to 4 notifications per day to avoid spamming/limits if frequency is high (like 1 min)
            // For 1 min dev mode, we might want to allow more, but for safety let's cap the list size
            if scheduleDates.count >= 10 { break }
        }
        
        for targetDate in scheduleDates {
            // Find relevant hourly forecast for this time
            if let hourlyData = weather.hourly.first(where: { abs($0.dt - targetDate.timeIntervalSince1970) < 1800 }) {
                
                // Generate Content
                let advice = await openAIService.getWittyAdvice(
                    weatherDescription: hourlyData.weather.first?.description ?? "unknown",
                    temp: hourlyData.temp,
                    humidity: hourlyData.humidity,
                    windSpeed: hourlyData.wind_speed,
                    userSex: user.sex,
                    hairType: user.hairType,
                    unit: user.unit.symbol
                )
                
                if let advice = advice {
                    notificationManager.scheduleNotification(
                        title: "Hemline Advice",
                        body: advice.outfit_advice,
                        date: targetDate
                    )
                }
            }
        }
    }
}
