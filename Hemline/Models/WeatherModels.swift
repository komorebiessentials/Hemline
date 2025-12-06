import Foundation

// MARK: - Weather Response
struct WeatherResponse: Codable {
    let lat: Double
    let lon: Double
    let timezone: String
    var current: CurrentWeather
    var hourly: [HourlyWeather]
    var daily: [DailyWeather]
}

// MARK: - Current Weather
struct CurrentWeather: Codable {
    let dt: TimeInterval
    var temp: Double
    var feels_like: Double
    let humidity: Int
    let uvi: Double
    let wind_speed: Double
    let sunrise: TimeInterval?
    let sunset: TimeInterval?
    let weather: [WeatherCondition]
}

// MARK: - Hourly Weather
struct HourlyWeather: Codable, Identifiable {
    var id: TimeInterval { dt }
    let dt: TimeInterval
    var temp: Double
    var feels_like: Double
    let humidity: Int
    let wind_speed: Double
    let pop: Double // Probability of precipitation
    let weather: [WeatherCondition]
}

// MARK: - Daily Weather
struct DailyWeather: Codable, Identifiable {
    var id: TimeInterval { dt }
    let dt: TimeInterval
    var temp: DailyTemp
    let humidity: Int
    let wind_speed: Double
    let weather: [WeatherCondition]
    let summary: String?
}

struct DailyTemp: Codable {
    var day: Double
    var min: Double
    var max: Double
    var night: Double
    var eve: Double
    var morn: Double
}

// MARK: - Weather Condition
struct WeatherCondition: Codable {
    let id: Int
    let main: String
    let description: String
    let icon: String
}
