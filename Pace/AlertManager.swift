import Foundation
import CoreLocation
import AudioToolbox
import UIKit
import Combine

enum DrivingAlertState: Equatable {
    case inactive
    case active(corridorID: Int)
}

final class AlertManager: ObservableObject {
    @Published private(set) var state: DrivingAlertState = .inactive

    private let alertDistance: CLLocationDistance
    private let clearDistance: CLLocationDistance
    private let soundID: SystemSoundID
    private let hapticEnabled: Bool
    @Published var soundEnabled: Bool
    var didActivateAlert: ((CameraCorridor, CLLocationDistance) -> Void)?

    private let directionGateEnabled: Bool = true
    private let maxHeadingDelta: CLLocationDirection = 100 // degrees
    private let insideDetectionEnabled: Bool = true

    init(alertDistance: CLLocationDistance, clearDistance: CLLocationDistance, soundID: SystemSoundID = 1022, hapticEnabled: Bool = true, soundEnabled: Bool = true) {
        self.alertDistance = alertDistance
        self.clearDistance = clearDistance
        self.soundID = soundID
        self.hapticEnabled = hapticEnabled
        self.soundEnabled = soundEnabled
    }

    func process(nearest: (corridor: CameraCorridor, distance: CLLocationDistance)?,
                 userCoordinate: CLLocationCoordinate2D?,
                 userCourse: CLLocationDirection?) {
        let newState: DrivingAlertState

        var approachingAllowed = true
        if directionGateEnabled,
           let userCoordinate,
           let course = userCourse,
           let nearest {
            if let result = nearestPointOnPolyline(from: userCoordinate, polyline: nearest.corridor.coordinates) {
                let bearing = initialBearingDegrees(from: userCoordinate, to: result.coordinate)
                let delta = headingDeltaDegrees(course, bearing)
                approachingAllowed = delta <= maxHeadingDelta
            }
        }

        var isInside = false
        if insideDetectionEnabled, let userCoordinate, let nearest {
            isInside = isCoordinate(userCoordinate, inside: nearest.corridor.coordinates)
        }

        if let nearest, (nearest.distance <= alertDistance && (approachingAllowed || isInside)) {
            newState = .active(corridorID: nearest.corridor.id)
        } else if case .active = state, let nearest, nearest.distance <= clearDistance {
            newState = state // keep active to prevent flicker near boundary
        } else {
            newState = .inactive
        }

        if newState != state {
            if case .active = newState {
                if hapticEnabled {
                    UINotificationFeedbackGenerator().notificationOccurred(.warning)
                }
                if soundEnabled {
                    AlertSoundPlayer.shared.playAlert(fallbackSystemSoundID: soundID)
                }
                if let nearest {
                    didActivateAlert?(nearest.corridor, nearest.distance)
                }
            }
            state = newState
        }
    }
}
