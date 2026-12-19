//
//  GeoJSONLoader.swift
//  Pace
//
//  Created by Josh Shabun on 6/10/26.
//

import Foundation
import CoreLocation

enum GeoJSONLoader {
    static func loadCorridors() -> [CameraCorridor] {
        guard let url = Bundle.main.url(forResource: "geo", withExtension: "json") else {
            print("Could not find geo.json in app bundle.")
            return []
        }

        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode(GeoJSONFeatureCollection.self, from: data)

            return decoded.features.compactMap { feature in
                guard let firstRing = feature.geometry.coordinates.first else {
                    return nil
                }

                let coordinates = firstRing.map { pair in
                    CLLocationCoordinate2D(latitude: pair[1], longitude: pair[0])
                }

                return CameraCorridor(
                    id: feature.properties.OBJECTID,
                    streetName: feature.properties.StreetName,
                    fromStreet: feature.properties.XStreet1,
                    toStreet: feature.properties.XStreet2,
                    speedLimit: feature.properties.speed_limi,
                    coordinates: coordinates
                )
            }
        } catch {
            print("Failed to load geo.json: \(error)")
            return []
        }
    }
}

private struct GeoJSONFeatureCollection: Decodable {
    let features: [GeoJSONFeature]
}

private struct GeoJSONFeature: Decodable {
    let geometry: GeoJSONGeometry
    let properties: GeoJSONProperties
}

private struct GeoJSONGeometry: Decodable {
    let type: String
    let coordinates: [[[Double]]]
}

private struct GeoJSONProperties: Decodable {
    let OBJECTID: Int
    let StreetName: String
    let XStreet1: String
    let XStreet2: String
    let speed_limi: Int
}
