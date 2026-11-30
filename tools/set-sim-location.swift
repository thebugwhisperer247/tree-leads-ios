#!/usr/bin/env swift
import Foundation
import CoreLocation
import MapKit

// Point the booted iOS Simulator at a real street address.
// Usage: ./set-sim-location.swift "1234 Maple Ave, Waukesha, WI"

let query = CommandLine.arguments.dropFirst().joined(separator: " ")
guard !query.isEmpty else {
    print("usage: set-sim-location.swift \"<address>\"")
    exit(2)
}

func apply(_ c: CLLocationCoordinate2D) {
    let coord = String(format: "%.6f,%.6f", c.latitude, c.longitude)

    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
    task.arguments = ["simctl", "location", "booted", "set", coord]
    try? task.run()
    task.waitUntilExit()

    if task.terminationStatus == 0 {
        print("Simulator location set to \(coord)  (\(query))")
    } else {
        print("Geocoded to \(coord) but simctl failed — is a simulator booted?")
    }
    exit(task.terminationStatus == 0 ? 0 : 1)
}

// Street addresses resolve through CLGeocoder; business and landmark names
// don't, so fall back to a map search for those.
CLGeocoder().geocodeAddressString(query) { marks, _ in
    if let c = marks?.first?.location?.coordinate { apply(c); return }

    let request = MKLocalSearch.Request()
    request.naturalLanguageQuery = query
    MKLocalSearch(request: request).start { response, error in
        guard let item = response?.mapItems.first else {
            print("Could not find \"\(query)\"" + (error.map { " — \($0.localizedDescription)" } ?? ""))
            exit(1)
        }
        apply(item.placemark.coordinate)
    }
}
dispatchMain()
