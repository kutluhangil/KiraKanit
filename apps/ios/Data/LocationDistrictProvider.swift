@preconcurrency import CoreLocation
import Foundation
import MapKit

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
            await self.resolveDistrict(for: loc)
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Optional location: silently ignore per A5.4 ("yalnız izin verilirse")
    }

    private func resolveDistrict(for location: CLLocation) async {
        // Resolve city/district only (never street/GPS coordinates) per A5.4 & privacy-labels.md
        if let request = MKReverseGeocodingRequest(location: location) {
            if let items = try? await request.mapItems, let first = items.first {
                let addr = first.addressRepresentations
                if let city = addr?.cityWithContext, !city.isEmpty {
                    self.cityDistrictSummary = city
                    return
                }
                if let region = addr?.regionName, !region.isEmpty {
                    self.cityDistrictSummary = region
                    return
                }
            }
        }
    }
}
