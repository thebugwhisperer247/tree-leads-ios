import Foundation
import CoreLocation

/// Thin wrapper so the locate button can ask for permission at the moment the
/// user actually asks to be located, rather than on launch.
struct Fix: Equatable {
    /// Increments on every reading. Without it, tapping Locate a second time
    /// after panning away publishes an identical value, `onChange` never fires,
    /// and the map appears to ignore the button.
    let id: Int
    let latitude: Double
    let longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var fix: Fix?
    @Published var message: String?

    private let manager = CLLocationManager()
    private var readings = 0

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func locate() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            message = "Location is off for Tree Leads — turn it on in Settings."
        default:
            manager.requestLocation()
        }
    }

    /// True once the user has granted access, so the UI can tint the button.
    var isAuthorized: Bool {
        manager.authorizationStatus == .authorizedWhenInUse
            || manager.authorizationStatus == .authorizedAlways
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            message = "Location is off for Tree Leads — turn it on in Settings."
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        readings += 1
        fix = Fix(id: readings,
                  latitude: last.coordinate.latitude,
                  longitude: last.coordinate.longitude)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        message = "Could not get your location."
    }
}
