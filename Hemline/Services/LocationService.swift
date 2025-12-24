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
    private var locationContinuation: CheckedContinuation<IPLocation?, Never>?
    private var authorizationContinuation: CheckedContinuation<CLAuthorizationStatus, Never>?
    
    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func fetchLocation() async -> IPLocation? {
        var currentStatus = locationManager.authorizationStatus
        
        // If not determined, request and WAIT for authorization response
        if currentStatus == .notDetermined {
            // Resume any existing auth continuation to prevent leak
            if let existingContinuation = authorizationContinuation {
                existingContinuation.resume(returning: currentStatus)
                authorizationContinuation = nil
            }
            
            currentStatus = await withCheckedContinuation { continuation in
                self.authorizationContinuation = continuation
                locationManager.requestWhenInUseAuthorization()
            }
        }
        
        // Check if we can use location AFTER authorization is resolved
        guard currentStatus == .authorizedWhenInUse || currentStatus == .authorizedAlways else {
            // User denied or restricted - return nil
            return nil
        }
        
        // Resume any existing location continuation to prevent leak
        if let existingContinuation = locationContinuation {
            existingContinuation.resume(returning: nil)
            locationContinuation = nil
        }
        
        // Wrap the delegate callback in an async function
        return await withCheckedContinuation { continuation in
            self.locationContinuation = continuation
            locationManager.requestLocation()
        }
    }
    
    // MARK: - CLLocationManagerDelegate
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.first else {
            locationContinuation?.resume(returning: nil)
            locationContinuation = nil
            return
        }
        
        // Return coordinates immediately, let Brain fetch city name via API
        let ipLocation = IPLocation(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            city: "Locating...", // Placeholder, will be updated by Weather API
            country_name: ""
        )
        
        self.locationContinuation?.resume(returning: ipLocation)
        self.locationContinuation = nil
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // print("Location Manager Error: \(error)")
        locationContinuation?.resume(returning: nil)
        locationContinuation = nil
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // Resume the authorization continuation if waiting
        let status = manager.authorizationStatus
        if status != .notDetermined {
            authorizationContinuation?.resume(returning: status)
            authorizationContinuation = nil
        }
    }
}
