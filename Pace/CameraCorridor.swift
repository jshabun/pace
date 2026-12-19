//
//  CameraCorridor.swift
//  Pace
//
//  Created by Josh Shabun on 6/10/26.
//

import Foundation
import CoreLocation

struct CameraCorridor: Identifiable {
    let id: Int
    let streetName: String
    let fromStreet: String
    let toStreet: String
    let speedLimit: Int
    let coordinates: [CLLocationCoordinate2D]

    var displayName: String {
        "\(streetName): \(fromStreet) to \(toStreet)"
    }

    func distance(from location: CLLocation) -> CLLocationDistance? {
        guard !coordinates.isEmpty else { return nil }

        return coordinates
            .map { coordinate in
                CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
                    .distance(from: location)
            }
            .min()
    }
}
