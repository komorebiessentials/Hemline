import Foundation

// MARK: - Weather Response
struct WeatherResponse: Codable {
    let lat: Double
    let lon: Double
    let timezone: String
    let current: CurrentWeather
    let hourly: [HourlyWeather]
    let daily: [DailyWeather]
}

// MARK: - Current Weather
struct CurrentWeather: Codable {
    let dt: TimeInterval
    let temp: Double
    let feels_like: Double
    let humidity: Int
    let uvi: Double
    let wind_speed: Double
    let weather: [WeatherCondition]
}

// MARK: - Hourly Weather
struct HourlyWeather: Codable, Identifiable {
    var id: TimeInterval { dt }
    let dt: TimeInterval
    let temp: Double
    let humidity: Int
    let wind_speed: Double
    let pop: Double // Probability of precipitation
    let weather: [WeatherCondition]
}

// MARK: - Daily Weather
struct DailyWeather: Codable, Identifiable {
    var id: TimeInterval { dt }
    let dt: TimeInterval
    let temp: DailyTemp
    let humidity: Int
    let wind_speed: Double
    let weather: [WeatherCondition]
    let summary: String?
}

struct DailyTemp: Codable {
    let day: Double
    let min: Double
    let max: Double
    let night: Double
    let eve: Double
    let morn: Double
}

// MARK: - Weather Condition
struct WeatherCondition: Codable {
    let id: Int
    let main: String
    let description: String
    let icon: String
}
