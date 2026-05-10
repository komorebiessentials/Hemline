import SwiftUI
import BackgroundTasks
// import RevenueCat // Uncomment when package is added

@main
struct HemlineApp: App {
    @Environment(\.scenePhase) var scenePhase
    static let backgroundTaskID = AppIdentifiers.backgroundRefreshTask
    
    init() {
        // RevenueCat Configuration
        // Purchases.configure(withAPIKey: Secrets.revenueCatAPIKey)
        
        // Register Background Task
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.backgroundTaskID, using: nil) { task in
            guard let appRefreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Self.handleAppRefresh(task: appRefreshTask)
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.light)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task {
                    await StoreKitManager.shared.updateSubscriptionStatus()
                }
            } else if newPhase == .background {
                Self.scheduleAppRefresh()
            }
        }
    }
    
    static func scheduleAppRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: backgroundTaskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60) // Fetch every hour
        
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            // print("Could not schedule app refresh: \(error)")
        }
    }
    
    static func handleAppRefresh(task: BGAppRefreshTask) {
        // Schedule the next refresh
        scheduleAppRefresh()
        
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        
        let operation = BlockOperation {
            Task {
                await HemlineBrain.shared.refreshData()
                task.setTaskCompleted(success: true)
            }
        }
        
        task.expirationHandler = {
            queue.cancelAllOperations()
        }
        
        queue.addOperation(operation)
    }
}
