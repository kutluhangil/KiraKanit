import CoreLocation
import Foundation

@MainActor
@Observable
public final class LocationDistrictProvider: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    public var cityDistrictSummary: String?

    public override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    public func requestDistrictIfPermitted() {
        let status = manager.authorizationStatus
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.requestLocation()
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            self.cityDistrictSummary = String(format: "Yaklaşık konum (%.2f, %.2f)", loc.coordinate.latitude, loc.coordinate.longitude)
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Optional location: silently ignore per A5.4 ("yalnız izin verilirse")
    }
}
