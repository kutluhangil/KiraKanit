@preconcurrency import CoreLocation
import Foundation
import MapKit

@MainActor
@Observable
public final class LocationDistrictProvider: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    public var cityDistrictSummary: String?
    public var isLocating = false
    public var statusMessage: String?

    public override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    public func requestDistrictExplicitly() {
        statusMessage = nil
        let status = manager.authorizationStatus
        switch status {
        case .notDetermined:
            isLocating = true
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            isLocating = true
            manager.requestLocation()
        case .denied, .restricted:
            isLocating = false
            statusMessage = "Konum izni kapalı; ili elle yazabilirsiniz."
        @unknown default:
            isLocating = false
        }
    }

    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                if self.isLocating {
                    self.manager.requestLocation()
                }
            } else if status == .denied || status == .restricted {
                self.isLocating = false
                self.statusMessage = "Konum izni verilmedi; ili elle girebilirsiniz."
            }
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            await self.resolveDistrict(for: loc)
            self.isLocating = false
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.isLocating = false
            self.statusMessage = "Konum şu an alınamadı; ili elle girebilirsiniz."
        }
    }

    private func resolveDistrict(for location: CLLocation) async {
        // Resolve city/district only (never street/GPS coordinates)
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
