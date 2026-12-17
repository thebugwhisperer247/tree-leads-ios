import Foundation
import CoreLocation

struct Lead: Identifiable, Codable, Equatable {
    var id = UUID()
    var address: String
    var street = ""
    var city = ""
    var state = ""
    var zip = ""
    var notes = ""
    var latitude: Double
    var longitude: Double
    var addedAt = Date()
    /// Eyeball estimate from the truck, if he put one in. Optional so leads
    /// saved before this field existed still decode.
    var jobPrice: Double?
    /// File name inside the Photos directory, if the user snapped one.
    /// Optional, so leads saved before photos existed still decode.
    var photoFileName: String?

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// The pieces CLGeocoder gives back, kept separately so the export can offer
/// street/city/state/ZIP columns for a mail merge even after the user hand-edits
/// the one-line address.
struct ResolvedAddress: Equatable {
    var formatted = ""
    var street = ""
    var city = ""
    var state = ""
    var zip = ""

    static let empty = ResolvedAddress()
}
