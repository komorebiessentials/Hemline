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
    case celsius = "Celsius (°C)"
    case fahrenheit = "Fahrenheit (°F)"
    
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
    case oneHour = "Every 1 Hour"
    case threeHours = "Every 3 Hours"
    case sixHours = "Every 6 Hours"
    case daily = "Once a Day"
    case never = "Never"
    
    var timeInterval: TimeInterval {
        switch self {
        case .oneHour: return 3600
        case .threeHours: return 10800
        case .sixHours: return 21600
        case .daily: return 86400
        case .never: return 0
        }
    }
}

class HemlineUser: ObservableObject {
    @AppStorage("userSex") var sex: UserSex = .female
    @AppStorage("hairType") var hairType: HairType = .straight
    @AppStorage("tempUnit") var unit: TemperatureUnit = .celsius
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("userName") var name: String = ""
    @AppStorage("userAge") var age: Int = 25
    
    // Notification Settings
    @AppStorage("notifFrequency") var notificationFrequency: NotificationFrequency = .threeHours
    @AppStorage("notifStartTime") var notificationStartTime: Double = 28800 // Default 8:00 AM (seconds from midnight)
    
    // Location Settings (Last Known)
    @AppStorage("lastLatitude") var lastLatitude: Double = 40.7128 // Default NYC
    @AppStorage("lastLongitude") var lastLongitude: Double = -74.0060 // Default NYC
    @AppStorage("lastCity") var lastCity: String = "New York"
    @AppStorage("lastCountry") var lastCountry: String = "USA"
    
    // Usage Stats for Review Prompt
    @AppStorage("launchCount") var launchCount: Int = 0
    @AppStorage("firstLaunchDate") var firstLaunchDate: Double = 0.0
    @AppStorage("lastReviewRequestDate") var lastReviewRequestDate: Double = 0.0
    
    // Singleton instance for easy access
    static let shared = HemlineUser()
    
    private init() {}
    
    func updateUsageStats() {
        launchCount += 1
        if firstLaunchDate == 0.0 {
            firstLaunchDate = Date().timeIntervalSince1970
        }
    }
    
    var shouldRequestReview: Bool {
        // Criteria:
        // 1. At least 3 launches
        // 2. At least 3 days since first launch
        // 3. At least 4 months (120 days) since last request (or never requested)
        
        let daysSinceFirstLaunch = (Date().timeIntervalSince1970 - firstLaunchDate) / 86400
        let daysSinceLastRequest = (Date().timeIntervalSince1970 - lastReviewRequestDate) / 86400
        
        if launchCount >= 3 && daysSinceFirstLaunch >= 3 {
            if lastReviewRequestDate == 0.0 || daysSinceLastRequest >= 120 {
                return true
            }
        }
        
        return false
    }
    
    func markReviewRequested() {
        lastReviewRequestDate = Date().timeIntervalSince1970
    }
}

