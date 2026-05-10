import Foundation

class OpenAIService {
    private let apiKey = Secrets.openAIAPIKey
    private let endpoint = "https://api.openai.com/v1/chat/completions"
    
    static let shared = OpenAIService()
    
    private var adviceTask: Task<HemlineAdvice?, Never>?
    
    private init() {}
    
    func getWittyAdvice(weatherDescription: String, temp: Double, feelsLike: Double, city: String, country: String, humidity: Int, windSpeed: Double, userSex: UserSex, hairType: HairType, unit: String, age: Int) async -> HemlineAdvice? {
        adviceTask?.cancel()
        
        let task = Task { () -> HemlineAdvice? in
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .medium
            _ = dateFormatter.string(from: Date())
            
            // Dynamic Personas to keep it fresh
            let personas = [
                "The Honest Bestie": "You are the user's blunt but loving best friend. You give it to them straight but want them to look hot.",
                "The Vogue Editor": "You are a high-fashion editor. You demand excellence and polish. You use sophisticated fashion terminology.",
                "The Hype Woman": "You are an extremely enthusiastic cheerleader. Everything is 'ICONIC' or 'MAJOR'. You focus on confidence.",
                "The Chill Local": "You are a cool, laid-back local who knows exactly what works. You value comfort and looking effortless.",
                "The Strict Stylist": "You are a no-nonsense stylist who hates frizz. You are very directive and protective of the user's look.",
                "The Romantic Poet": "You see weather as a mood. You are whimsical and poetic, using flowery language to describe style."
            ]
            
            let selectedPersona = personas.randomElement()!
            let personaName = selectedPersona.key
            let personaInstruction = selectedPersona.value
            
            // Age Context Logic
            var ageContext = ""
            if age < 25 {
                ageContext = "Use current Gen-Z slang (e.g., 'slay', 'ate', 'giving', 'era'). Be very casual and emoji-heavy."
            } else if age < 40 {
                ageContext = "Use modern, trendy language but don't overdo the teen slang. Be relatable to a millennial professionalism mixed with fun."
            } else if age < 60 {
                ageContext = "Use sophisticated, confident, and polished language. Focus on elegance and classic style."
            } else {
                ageContext = "Use warm, respectful, and encouraging language. Focus on comfort, elegance, and timeless beauty."
            }
            
            let systemPrompt = """
            ROLE: \(personaInstruction) (Persona: \(personaName))
            TARGET AUDIENCE: The user is a \(age)-year-old \(userSex.rawValue). \(ageContext)
            
            CONTEXT:
            - Location: \(city), \(country)
            - Weather: \(weatherDescription), \(Int(temp))\(unit) (Feels like \(Int(feelsLike))\(unit))
            - Humidity: \(humidity)% | Wind: \(Int(windSpeed))mph
            - Hair Struggle: \(hairType.rawValue)
            
            YOUR MISSION:
            Provide PRACTICAL, ACTIONABLE advice to help the user look their best despite the weather.
            Do not just describe the weather—SOLVE the weather problems (frizz, sweat, cold, wind) with style solutions.
            
            RETURN JSON:
            {
              "hair_advice": "Specific product (e.g., 'argan oil', 'texture spray') or style (e.g., 'sleek bun', 'messy waves') recommendation. Max 30 words.",
              "outfit_advice": "Specific fabrics, COLORS, and pieces (e.g., 'cream silk blouse + camel trench + black ankle boots'). Be color-specific. Max 130 words.",
              "hair_reasoning": "Why this works for the current humidity/wind/temp. Max 70 words.",
              "outfit_reasoning": "Why this works for the current temps/conditions. Max 40 words.",
              "pro_tip": "One short, punchy command (e.g. 'Pack a mini hairspray'). Max 15 words.",
              "mood": "One of ['windy', 'rain', 'heat', 'cold', 'perfect', 'humid'] based on the data.",
              "compliment": "A highly specific, empowering noun/title for them (e.g. 'Thunder Queen', 'Humidity Warrior', 'Chic Icon'). Max 3 words.",
              "daily_affirmation": "An inspiring, personalized affirmation for the day based on the weather mood and user profile. Make it feel magical and empowering. Max 25 words.",
              "one_thing_today": "One simple, actionable micro-task they can do today (e.g., 'Text someone you miss', 'Try a new coffee spot'). Weather-aware if relevant. Max 20 words."
            }
            
            TONE RULES:
            - Stay strictly in character as \(personaName).
            - Be witty and concise.
            - UTILITY FIRST: The advice must actually work for the physics of the weather.
            - NO GENERIC ADVICE: Do NOT say "stay hydrated", "wear layers", or "bring an umbrella" unless you specify WHICH layers or WHY.
            - BE SPECIFIC: Instead of "use hairspray", say "saturate with strong-hold spray". Instead of "wear a coat", say "opt for a trench".
            """
            
            let messages: [[String: String]] = [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": "Give me advice."]
            ]
            
            let body: [String: Any] = [
                "model": "gpt-4o-mini",
                "messages": messages,
                "max_tokens": 500,
                "temperature": 1.0,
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
                
                #if DEBUG
                if let requestString = String(data: requestData, encoding: .utf8) {
                    print("🤖 [OpenAIService] Request: \(requestString)")
                }
                #endif
                
                // Check for cancellation
                if Task.isCancelled { return nil }
                
                // 5-second timeout for JSON generation
                let configuration = URLSessionConfiguration.default
                configuration.timeoutIntervalForRequest = 5.0
                let session = URLSession(configuration: configuration)
                
                let (data, _) = try await session.data(for: request)
                
                // Check for cancellation again after network call
                if Task.isCancelled { return nil }
                
                #if DEBUG
                if let responseString = String(data: data, encoding: .utf8) {
                    print("🤖 [OpenAIService] Response: \(responseString)")
                }
                #endif
                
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
                // print("OpenAI Error: \(error)")
            }
            
            return nil
        }
        
        adviceTask = task
        return await task.value
    }
}
