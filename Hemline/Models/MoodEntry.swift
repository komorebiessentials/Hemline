import Foundation
import Combine

/// Represents a single mood check-in entry
struct MoodEntry: Codable, Identifiable {
    let id: UUID
    let date: Date
    let mood: MoodType
    let note: String?
    
    init(id: UUID = UUID(), date: Date = Date(), mood: MoodType, note: String? = nil) {
        self.id = id
        self.date = date
        self.mood = mood
        self.note = note
    }
}

/// Available mood options for check-in
enum MoodType: String, Codable, CaseIterable {
    case amazing = "🤩"
    case happy = "😊"
    case neutral = "😐"
    case sad = "😔"
    case stressed = "😤"
    case calm = "😌"
    
    var label: String {
        switch self {
        case .amazing: return "Amazing"
        case .happy: return "Happy"
        case .neutral: return "Neutral"
        case .sad: return "Sad"
        case .stressed: return "Stressed"
        case .calm: return "Calm"
        }
    }
    
    var color: String {
        switch self {
        case .amazing: return "purple"
        case .happy: return "yellow"
        case .neutral: return "gray"
        case .sad: return "blue"
        case .stressed: return "red"
        case .calm: return "green"
        }
    }
}

/// Manager for mood entries with local persistence
class MoodManager: ObservableObject {
    static let shared = MoodManager()
    
    @Published var entries: [MoodEntry] = []
    @Published var todaysMood: MoodEntry?
    
    private let storageKey = "moodEntries"
    
    private init() {
        loadEntries()
        updateTodaysMood()
    }
    
    /// Check if user has logged mood today
    var hasLoggedToday: Bool {
        todaysMood != nil
    }
    
    /// Get the current streak of consecutive days with mood entries
    var currentStreak: Int {
        guard !entries.isEmpty else { return 0 }
        
        let calendar = Calendar.current
        let sortedEntries = entries.sorted { $0.date > $1.date }
        
        var streak = 0
        var checkDate = calendar.startOfDay(for: Date())
        
        for entry in sortedEntries {
            let entryDay = calendar.startOfDay(for: entry.date)
            
            if entryDay == checkDate {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else if entryDay < checkDate {
                break
            }
        }
        
        return streak
    }
    
    /// Log a new mood entry
    func logMood(_ mood: MoodType, note: String? = nil) {
        let entry = MoodEntry(mood: mood, note: note)
        
        // Remove any existing entry for today
        let calendar = Calendar.current
        entries.removeAll { calendar.isDateInToday($0.date) }
        
        entries.append(entry)
        todaysMood = entry
        saveEntries()
    }
    
    /// Get mood entries for the last N days
    func entriesForLastDays(_ days: Int) -> [MoodEntry] {
        let calendar = Calendar.current
        let cutoff = calendar.date(byAdding: .day, value: -days, to: Date())!
        return entries.filter { $0.date >= cutoff }.sorted { $0.date > $1.date }
    }
    
    /// Get the most common mood in the last N days
    func mostCommonMood(lastDays: Int = 7) -> MoodType? {
        let recentEntries = entriesForLastDays(lastDays)
        guard !recentEntries.isEmpty else { return nil }
        
        var moodCounts: [MoodType: Int] = [:]
        for entry in recentEntries {
            moodCounts[entry.mood, default: 0] += 1
        }
        
        return moodCounts.max(by: { $0.value < $1.value })?.key
    }
    
    // MARK: - Persistence
    
    private func saveEntries() {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
    
    private func loadEntries() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([MoodEntry].self, from: data) {
            entries = decoded
        }
    }
    
    private func updateTodaysMood() {
        let calendar = Calendar.current
        todaysMood = entries.first { calendar.isDateInToday($0.date) }
    }
}
