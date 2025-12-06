import Foundation

struct IPLocation: Codable {
    let latitude: Double
    let longitude: Double
    let city: String
    let country_name: String
}

import CoreLocation

class LocationService: NSObject, CLLocationManagerDelegate {
    static let shared = LocationService()
    
    private let locationManager = CLLocationManager()
    private var continuation: CheckedContinuation<IPLocation?, Never>?
    
    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func fetchLocation() async -> IPLocation? {
        // Request permission if needed
        if locationManager.authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        }
        
        // Check if we can use location
        guard locationManager.authorizationStatus == .authorizedWhenInUse || 
              locationManager.authorizationStatus == .authorizedAlways else {
            // print("Location permission not granted")
            return nil
        }
        
        // Wrap the delegate callback in an async function
        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            locationManager.requestLocation()
        }
    }
    
    // MARK: - CLLocationManagerDelegate
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.first else {
            continuation?.resume(returning: nil)
            continuation = nil
            return
        }
        
        // Return coordinates immediately, let Brain fetch city name via API
        let ipLocation = IPLocation(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            city: "Locating...", // Placeholder, will be updated by Weather API
            country_name: ""
        )
        
        self.continuation?.resume(returning: ipLocation)
        self.continuation = nil
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // print("Location Manager Error: \(error)")
        continuation?.resume(returning: nil)
        continuation = nil
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // If permission just changed to authorized, we could trigger a refresh, 
        // but for now we rely on the next fetch call.
    }
}
