import Foundation

struct HemlineAdvice: Codable {
    let hair_advice: String
    let outfit_advice: String
    let mood: String
    let compliment: String
    let hair_reasoning: String?
    let outfit_reasoning: String?
    let pro_tip: String?
    
    // Morning Ritual Fields
    let daily_affirmation: String?
    let one_thing_today: String?
}
