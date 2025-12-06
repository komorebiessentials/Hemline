import Foundation

class WeatherService {
    // Keys are now in Secrets.swift
    private let apiKey = Secrets.openWeatherAPIKey
    private let baseURL = "https://api.openweathermap.org/data/3.0/onecall"
    
    static let shared = WeatherService()
    
    private var weatherTask: Task<WeatherResponse, Error>?
    private var cityTask: Task<(city: String, country: String)?, Never>?
    
    private init() {}
    
    func fetchWeather(lat: Double, lon: Double, unit: String) async throws -> WeatherResponse {
        weatherTask?.cancel()
        
        let task = Task { () -> WeatherResponse in
            guard let url = URL(string: "\(baseURL)?lat=\(lat)&lon=\(lon)&exclude=minutely,alerts&units=\(unit)&appid=\(apiKey)") else {
                throw URLError(.badURL)
            }
            

            
            let (data, response) = try await URLSession.shared.data(from: url)
            
            // Check for cancellation before processing
            try Task.checkCancellation()
            
            if String(data: data, encoding: .utf8) != nil {
                // print("🌩️ [WeatherService] Response: \(jsonString)")
            }
            
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            
            let decoder = JSONDecoder()
            return try decoder.decode(WeatherResponse.self, from: data)
        }
        
        weatherTask = task
        return try await task.value
    }
    
    func fetchCityName(lat: Double, lon: Double) async -> (city: String, country: String)? {
        cityTask?.cancel()
        
        let task = Task { () -> (city: String, country: String)? in
            let urlString = "https://api.openweathermap.org/geo/1.0/reverse?lat=\(lat)&lon=\(lon)&limit=1&appid=\(apiKey)"
            guard let url = URL(string: urlString) else { return nil }
            
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                
                // Check for cancellation
                if Task.isCancelled { return nil }
                
                let decoder = JSONDecoder()
                let locations = try decoder.decode([GeoLocation].self, from: data)
                if let location = locations.first {
                    return (location.name, location.country)
                }
                return nil
            } catch {
                return nil
            }
        }
        
        cityTask = task
        return await task.value
    }
}

struct GeoLocation: Codable {
    let name: String
    let country: String
}
