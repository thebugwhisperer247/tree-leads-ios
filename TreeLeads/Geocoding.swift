import Foundation
import CoreLocation

/// Apple's geocoder — no API key, no Nominatim rate limit.
enum Geocoding {

    static func reverse(_ coordinate: CLLocationCoordinate2D) async throws -> ResolvedAddress {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let placemarks = try await CLGeocoder().reverseGeocodeLocation(location)
        guard let mark = placemarks.first else { return .empty }

        let street = [mark.subThoroughfare, mark.thoroughfare]
            .compactMap { $0 }
            .joined(separator: " ")
        let city = mark.locality ?? mark.subAdministrativeArea ?? ""
        let state = mark.administrativeArea ?? ""
        let zip = mark.postalCode ?? ""

        let stateZip = [state, zip].filter { !$0.isEmpty }.joined(separator: " ")
        let formatted = [street, city, stateZip]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")

        return ResolvedAddress(
            formatted: formatted.isEmpty ? (mark.name ?? "") : formatted,
            street: street,
            city: city,
            state: state,
            zip: zip
        )
    }
}
