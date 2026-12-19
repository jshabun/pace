import Foundation
import CoreLocation
import MapKit

/// Computes the shortest distance in meters from a coordinate to a polyline described by an array of coordinates.
/// Uses MKMapPoint space for a good local approximation and efficiency.
func distanceToPolylineMeters(from location: CLLocationCoordinate2D,
                              polyline: [CLLocationCoordinate2D]) -> CLLocationDistance? {
    guard polyline.count >= 2 else { return nil }

    let p = MKMapPoint(location)
    var best: CLLocationDistance = .greatestFiniteMagnitude

    var prev = MKMapPoint(polyline[0])
    for i in 1..<polyline.count {
        let curr = MKMapPoint(polyline[i])

        let dx = curr.x - prev.x
        let dy = curr.y - prev.y
        let segLen2 = dx*dx + dy*dy
        let t = segLen2 > 0 ? max(0, min(1, ((p.x - prev.x)*dx + (p.y - prev.y)*dy) / segLen2)) : 0
        let proj = MKMapPoint(x: prev.x + t*dx, y: prev.y + t*dy)

        let d = p.distance(to: proj)
        if d < best { best = d }

        prev = curr
    }

    return best
}
/// Finds the nearest point on a polyline to a given coordinate and returns that point and the distance in meters.
func nearestPointOnPolyline(from location: CLLocationCoordinate2D,
                            polyline: [CLLocationCoordinate2D]) -> (coordinate: CLLocationCoordinate2D, distance: CLLocationDistance)? {
    guard polyline.count >= 2 else { return nil }

    let p = MKMapPoint(location)
    var bestDistance: CLLocationDistance = .greatestFiniteMagnitude
    var bestPoint = MKMapPoint(polyline[0])

    var prev = MKMapPoint(polyline[0])
    for i in 1..<polyline.count {
        let curr = MKMapPoint(polyline[i])

        let dx = curr.x - prev.x
        let dy = curr.y - prev.y
        let segLen2 = dx*dx + dy*dy
        let t = segLen2 > 0 ? max(0, min(1, ((p.x - prev.x)*dx + (p.y - prev.y)*dy) / segLen2)) : 0
        let proj = MKMapPoint(x: prev.x + t*dx, y: prev.y + t*dy)

        let d = p.distance(to: proj)
        if d < bestDistance {
            bestDistance = d
            bestPoint = proj
        }

        prev = curr
    }

    return (bestPoint.coordinate, bestDistance)
}

/// Computes the initial bearing in degrees from coordinate A to B (0...360).
func initialBearingDegrees(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D) -> CLLocationDirection {
    let lat1 = a.latitude * .pi / 180
    let lon1 = a.longitude * .pi / 180
    let lat2 = b.latitude * .pi / 180
    let lon2 = b.longitude * .pi / 180
    let dLon = lon2 - lon1

    let y = sin(dLon) * cos(lat2)
    let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
    let bearing = atan2(y, x) * 180 / .pi
    let normalized = bearing.truncatingRemainder(dividingBy: 360)
    return normalized < 0 ? normalized + 360 : normalized
}

/// Smallest absolute difference between two headings (0...180).
func headingDeltaDegrees(_ a: CLLocationDirection, _ b: CLLocationDirection) -> CLLocationDirection {
    let diff = abs(a - b).truncatingRemainder(dividingBy: 360)
    return diff > 180 ? 360 - diff : diff
}

/// Ray-casting point-in-polygon test. Returns true if `point` lies inside `polygon`.
/// Assumes `polygon` describes a single closed ring in latitude/longitude order.
func isCoordinate(_ point: CLLocationCoordinate2D, inside polygon: [CLLocationCoordinate2D]) -> Bool {
    guard polygon.count >= 3 else { return false }

    let x = point.longitude
    let y = point.latitude
    var inside = false

    var j = polygon.count - 1
    for i in 0..<polygon.count {
        let xi = polygon[i].longitude
        let yi = polygon[i].latitude
        let xj = polygon[j].longitude
        let yj = polygon[j].latitude

        let intersects = ((yi > y) != (yj > y)) &&
            (x < (xj - xi) * (y - yi) / (yj - yi) + xi)
        if intersects { inside.toggle() }
        j = i
    }

    return inside
}
