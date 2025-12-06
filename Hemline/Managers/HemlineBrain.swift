import WidgetKit
import Combine
import CoreLocation
import Foundation

class HemlineBrain: ObservableObject {
    @Published var currentWeather: WeatherResponse?
    @Published var currentAdvice: HemlineAdvice?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Track the unit of the currently loaded data
    private var dataUnit: TemperatureUnit?
    
    // Track current request to handle race conditions
    private var currentRequestID: UUID?
    
    private let weatherService = WeatherService.shared
    private let openAIService = OpenAIService.shared
    private let locationService = LocationService.shared
    private let notificationManager = NotificationManager.shared
    private let user = HemlineUser.shared
    
    static let shared = HemlineBrain()
    
    private init() {
        loadCachedForecast()
        loadCachedAdvice()
    }
    
    // MARK: - Data Fetching
    
    func refreshData(forceRefresh: Bool = false, forceAdvice: Bool = false) async {
        // Generate a unique ID for this request
        let requestID = UUID()
        self.currentRequestID = requestID
        
        var shouldRefreshWeather = forceRefresh
        var shouldRefreshAdvice = forceRefresh || forceAdvice
        
        // 1. Check Location Change (Always check IP location first)
        if let location = await locationService.fetchLocation() {
            // Guard: If request ID changed during await, abort
            if self.currentRequestID != requestID { return }
            
            let distance = calculateDistance(lat1: user.lastLatitude, lon1: user.lastLongitude, lat2: location.latitude, lon2: location.longitude)
            
            // Check if location changed significantly (> 1000m)
            if distance > 1000 {
                // print("📍 Location Changed: \(user.lastCity) -> \(location.city) (Distance: \(Int(distance))m)")
                shouldRefreshWeather = true // Force refresh if location changed
                shouldRefreshAdvice = true
                
                // Update User Location
                DispatchQueue.main.async {
                    if self.currentRequestID == requestID {
                        self.user.lastLatitude = location.latitude
                        self.user.lastLongitude = location.longitude
                        self.user.lastCity = location.city
                    }
                }
            } else {
                 // print("📍 Location Unchanged: \(location.city) (Distance: \(Int(distance))m)")
            }
        }
        
        // Check ID again
        if self.currentRequestID != requestID { return }
        
        // 2. Weather Cache Check
        // If we don't strictly need to refresh weather, check if cache is valid
        if !shouldRefreshWeather, let lastUpdate = currentWeather?.current.dt {
            let timeSinceUpdate = Date().timeIntervalSince1970 - lastUpdate
            if timeSinceUpdate < 3600 {
                // Weather is fresh
                print("Using cached weather (age: \(Int(timeSinceUpdate))s)")
            } else {
                // Weather is stale
                shouldRefreshWeather = true
                shouldRefreshAdvice = true // New weather means new advice needed
            }
        } else if currentWeather == nil {
            shouldRefreshWeather = true
            shouldRefreshAdvice = true
        }
        
        // 3. Advice Cache Check
        // If we aren't forced to refresh advice, check if we have it
        if !shouldRefreshAdvice && currentAdvice == nil {
            shouldRefreshAdvice = true
        }
        
        if !shouldRefreshWeather && !shouldRefreshAdvice {
            print("All data fresh. Skipping update.")
            return
        }

        DispatchQueue.main.async {
            if self.currentRequestID == requestID {
                self.isLoading = true
                self.currentAdvice = nil
            }
        }
        
        // 4. Use Stored Location (Updated above if changed)
        let lat = user.lastLatitude
        let lon = user.lastLongitude
        
        do {
            var weather = currentWeather
            
            // Fetch Weather if needed
            if shouldRefreshWeather {
                weather = try await weatherService.fetchWeather(lat: lat, lon: lon, unit: user.unit.apiValue)
                
                // Check ID
                if self.currentRequestID != requestID { return }
                
                if let w = weather {
                    saveForecast(w)
                    
                    // Fetch City Name (Reverse Geo) from Weather API
                    if let locationData = await weatherService.fetchCityName(lat: lat, lon: lon) {
                        DispatchQueue.main.async {
                            if self.currentRequestID == requestID {
                                self.user.lastCity = locationData.city
                                self.user.lastCountry = locationData.country
                            }
                        }
                    }
                }
            }
            
            guard let validWeather = weather else {
                // Should not happen if logic is correct or cache exists
                throw URLError(.badServerResponse)
            }
            
            // Check ID
            if self.currentRequestID != requestID { return }
            
            // Fetch Advice if needed (or if we just got new weather)
            var advice = currentAdvice
            if shouldRefreshAdvice {
                advice = await openAIService.getWittyAdvice(
                    weatherDescription: validWeather.current.weather.first?.description ?? "unknown",
                    temp: validWeather.current.temp,
                    feelsLike: validWeather.current.feels_like,
                    city: user.lastCity,
                    country: user.lastCountry,
                    humidity: validWeather.current.humidity,
                    windSpeed: validWeather.current.wind_speed,
                    userSex: user.sex,
                    hairType: user.hairType,
                    unit: user.unit.symbol,
                    age: user.age
                )
                
                // Check ID
                if self.currentRequestID != requestID { return }
                
                if let a = advice {
                    saveAdvice(a)
                }
            }
            
            DispatchQueue.main.async {
                if self.currentRequestID == requestID {
                    self.currentWeather = validWeather
                    self.currentAdvice = advice
                    self.dataUnit = self.user.unit // Track the unit of the fetched data
                    self.isLoading = false
                    self.errorMessage = nil
                }
            }
            
            if shouldRefreshWeather {
                await analyzeAndSchedule(weather: validWeather)
                updateWidgetData(weather: validWeather)
            }
            
        } catch {
            DispatchQueue.main.async {
                if self.currentRequestID == requestID {
                    // Ignore cancellation errors
                    if (error as? URLError)?.code == .cancelled || error is CancellationError {
                        print("task cancelled")
                        return
                    }
                    
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }
    
    func fetchHourlyAdvice(for hourlyWeather: HourlyWeather) async -> HemlineAdvice? {
        return await openAIService.getWittyAdvice(
            weatherDescription: hourlyWeather.weather.first?.description ?? "unknown",
            temp: hourlyWeather.temp,
            feelsLike: hourlyWeather.feels_like,
            city: user.lastCity,
            country: user.lastCountry,
            humidity: hourlyWeather.humidity,
            windSpeed: hourlyWeather.wind_speed,
            userSex: user.sex,
            hairType: user.hairType,
            unit: user.unit.symbol,
            age: user.age
        )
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
            self.dataUnit = self.user.unit // Assume cached data matches current preference or will be converted if not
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
                    feelsLike: hourlyData.feels_like,
                    city: user.lastCity,
                    country: user.lastCountry,
                    humidity: hourlyData.humidity,
                    windSpeed: hourlyData.wind_speed,
                    userSex: user.sex,
                    hairType: user.hairType,
                    unit: user.unit.symbol,
                    age: user.age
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
    
    // MARK: - Unit Conversion
    
    func convertUnits(to newUnit: TemperatureUnit) {
        guard var weather = currentWeather, let currentUnit = dataUnit, currentUnit != newUnit else {
            dataUnit = newUnit // Just update the tracker if no data or same unit
            return
        }
        
        // print("🔄 Converting Weather from \(currentUnit.rawValue) to \(newUnit.rawValue)")
        
        let isToCelsius = newUnit == .celsius
        
        func convert(_ temp: Double) -> Double {
            if isToCelsius {
                return (temp - 32) * 5/9
            } else {
                return (temp * 9/5) + 32
            }
        }
        
        // Convert Current
        weather.current.temp = convert(weather.current.temp)
        weather.current.feels_like = convert(weather.current.feels_like)
        
        // Convert Hourly
        for i in 0..<weather.hourly.count {
            weather.hourly[i].temp = convert(weather.hourly[i].temp)
            weather.hourly[i].feels_like = convert(weather.hourly[i].feels_like)
        }
        
        // Convert Daily
        for i in 0..<weather.daily.count {
            weather.daily[i].temp.day = convert(weather.daily[i].temp.day)
            weather.daily[i].temp.min = convert(weather.daily[i].temp.min)
            weather.daily[i].temp.max = convert(weather.daily[i].temp.max)
            weather.daily[i].temp.night = convert(weather.daily[i].temp.night)
            weather.daily[i].temp.eve = convert(weather.daily[i].temp.eve)
            weather.daily[i].temp.morn = convert(weather.daily[i].temp.morn)
        }
        
        self.currentWeather = weather
        self.dataUnit = newUnit
        
        // Also save the converted data so cache is correct
        saveForecast(weather)
    }
    
    // MARK: - Helper
    
    private func calculateDistance(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let loc1 = CLLocation(latitude: lat1, longitude: lon1)
        let loc2 = CLLocation(latitude: lat2, longitude: lon2)
        return loc1.distance(from: loc2)
    }
}
