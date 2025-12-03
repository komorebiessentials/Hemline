import Foundation

class OpenAIService {
    // Keys are now in Secrets.swift
    private let apiKey = Secrets.openAIAPIKey
    private let endpoint = "https://api.openai.com/v1/chat/completions"
    
    static let shared = OpenAIService()
    
    private init() {}
    
    func getWittyAdvice(weatherDescription: String, temp: Double, humidity: Int, windSpeed: Double, userSex: UserSex, hairType: HairType, unit: String) async -> HemlineAdvice? {
        
        let systemPrompt = """
        You are a brutal but loving fashion stylist. The user is \(userSex.rawValue).
        The weather is: \(weatherDescription), \(Int(temp))\(unit), \(humidity)% humidity, \(Int(windSpeed))mph wind.
        User's hair struggle: \(hairType.rawValue).
        
        Return a JSON object with these fields:
        - "hair_advice": Savage hair advice (max 30 words).
        - "outfit_advice": Savage outfit advice (max 30 words).
        - "mood": One of ["windy", "rain", "heat", "cold", "perfect", "humid"].
        - "compliment": A 1-2 word empowering noun for the user (e.g., "Queen", "Icon", "Boss", "Handsome").
        
        Use Gen-Z slang. Be savage but empowering.
        """
        
        let messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": "Give me advice."]
        ]
        
        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": messages,
            "max_tokens": 150,
            "temperature": 0.8,
            "response_format": ["type": "json_object"]
        ]
        
        guard let url = URL(string: endpoint) else { return nil }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            let requestData = try JSONSerialization.data(withJSONObject: body)
            request.httpBody = requestData
            
            if let requestString = String(data: requestData, encoding: .utf8) {
                print("🤖 [OpenAIService] Request: \(requestString)")
            }
            
            // 5-second timeout for JSON generation
            let configuration = URLSessionConfiguration.default
            configuration.timeoutIntervalForRequest = 5.0
            let session = URLSession(configuration: configuration)
            
            let (data, _) = try await session.data(for: request)
            
            if let responseString = String(data: data, encoding: .utf8) {
                print("🤖 [OpenAIService] Response: \(responseString)")
            }
            
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let choices = json["choices"] as? [[String: Any]],
               let firstChoice = choices.first,
               let message = firstChoice["message"] as? [String: Any],
               let content = message["content"] as? String,
               let contentData = content.data(using: .utf8) {
                
                let advice = try JSONDecoder().decode(HemlineAdvice.self, from: contentData)
                return advice
            }
        } catch {
            print("OpenAI Error: \(error)")
        }
        
        return nil
    }
}
