import SwiftUI
import Combine

enum UserSex: String, CaseIterable, Codable {
    case female = "Female"
    case male = "Male"
    case nonBinary = "Non-Binary"
}

enum HairType: String, CaseIterable, Codable {
    case straight = "Straight"
    case wavy = "Wavy"
    case curly = "Curly"
    case coily = "Coily"
}

enum TemperatureUnit: String, CaseIterable, Codable {
    case fahrenheit = "Fahrenheit (°F)"
    case celsius = "Celsius (°C)"
    
    var apiValue: String {
        switch self {
        case .fahrenheit: return "imperial"
        case .celsius: return "metric"
        }
    }
    
    var symbol: String {
        switch self {
        case .fahrenheit: return "°F"
        case .celsius: return "°C"
        }
    }
}

enum NotificationFrequency: String, CaseIterable, Codable {
    case oneMinute = "1 Minute (Dev)"
    case oneHour = "Every Hour"
    case threeHours = "Every 3 Hours"
    case sixHours = "Every 6 Hours"
    case daily = "Once a Day"
    
    var timeInterval: TimeInterval {
        switch self {
        case .oneMinute: return 60
        case .oneHour: return 3600
        case .threeHours: return 10800
        case .sixHours: return 21600
        case .daily: return 86400
        }
    }
}

class HemlineUser: ObservableObject {
    @AppStorage("userSex") var sex: UserSex = .female
    @AppStorage("hairType") var hairType: HairType = .wavy
    @AppStorage("tempUnit") var unit: TemperatureUnit = .fahrenheit
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("userName") var name: String = ""
    
    // Notification Settings
    @AppStorage("notifFrequency") var notificationFrequency: NotificationFrequency = .threeHours
    @AppStorage("notifStartTime") var notificationStartTime: Double = 28800 // Default 8:00 AM (seconds from midnight)
    
    // Singleton instance for easy access
    static let shared = HemlineUser()
    
    private init() {}
}

