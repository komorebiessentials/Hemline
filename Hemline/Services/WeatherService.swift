import Foundation

class WeatherService {
    // Keys are now in Secrets.swift
    private let apiKey = Secrets.openWeatherAPIKey
    private let baseURL = "https://api.openweathermap.org/data/3.0/onecall"
    
    static let shared = WeatherService()
    
    private init() {}
    
    func fetchWeather(lat: Double, lon: Double, unit: String) async throws -> WeatherResponse {
        guard let url = URL(string: "\(baseURL)?lat=\(lat)&lon=\(lon)&exclude=minutely,alerts&units=\(unit)&appid=\(apiKey)") else {
            throw URLError(.badURL)
        }
        
        print("🌩️ [WeatherService] Fetching: \(url.absoluteString)")
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        if let jsonString = String(data: data, encoding: .utf8) {
            print("🌩️ [WeatherService] Response: \(jsonString)")
        }
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            print("🌩️ [WeatherService] Error: Invalid Response")
            throw URLError(.badServerResponse)
        }
        
        let decoder = JSONDecoder()
        return try decoder.decode(WeatherResponse.self, from: data)
    }
}
