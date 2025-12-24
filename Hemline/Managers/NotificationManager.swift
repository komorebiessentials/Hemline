import UserNotifications
import Foundation

class NotificationManager {
    static let shared = NotificationManager()
    
    private init() {}
    
    func requestPermission(completion: @escaping (Bool) -> Void = { _ in }) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            DispatchQueue.main.async {
                completion(granted)
            }
            if let error = error {
                // Handle error silently or log to analytics
                _ = error
            }
        }
    }
    
    func clearAllPending() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
    
    func scheduleNotification(title: String, body: String, date: Date) {
        // Quiet Hours Check: 9:00 PM (21:00) to 7:00 AM (07:00)
        let calendar = Calendar.current
        // Quiet Hours removed as per user request

        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                // print("Error scheduling notification: \(error.localizedDescription)")
                _ = error
            } else {
                // print("Scheduled: \(title) at \(date)")
            }
        }
    }
}
