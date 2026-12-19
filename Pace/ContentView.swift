//
//  ContentView.swift
//  Pace
//
//  Created by Josh Shabun on 6/10/26.
//

import SwiftUI
import MapKit
import AudioToolbox
import UIKit

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var locationManager = LocationManager()
    @State private var corridors: [CameraCorridor] = GeoJSONLoader.loadCorridors()
    @StateObject private var alertManager = AlertManager(alertDistance: 250, clearDistance: 320, soundID: 1022)
    @AppStorage("soundEnabled") private var soundEnabled: Bool = true

    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: 34.0522,
                longitude: -118.2437
            ),
            span: MKCoordinateSpan(
                latitudeDelta: 0.35,
                longitudeDelta: 0.35
            )
        )
    )

    private var nearestCorridor: (
        corridor: CameraCorridor,
        distance: CLLocationDistance
    )? {
        guard let location = locationManager.currentLocation else {
            return nil
        }

        let userCoord = location.coordinate

        return corridors
            .compactMap { corridor in
                guard let distance = distanceToPolylineMeters(from: userCoord, polyline: corridor.coordinates) else {
                    return nil
                }
                return (corridor, distance)
            }
            .min { $0.1 < $1.1 }
    }

    private func updateAlertState() {
        let nearest = nearestCorridor
        let userCoordinate = locationManager.currentLocation?.coordinate
        let userCourse = locationManager.currentLocation?.course
        alertManager.process(nearest: nearest, userCoordinate: userCoordinate, userCourse: userCourse)
    }

    private func centerOnCurrentLocation() {
        guard let coordinate = locationManager.currentLocation?.coordinate else {
            return
        }

        cameraPosition = .region(
            MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(
                    latitudeDelta: 0.03,
                    longitudeDelta: 0.03
                )
            )
        )
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $cameraPosition) {
                UserAnnotation()

                ForEach(corridors) { corridor in
                    if case .active(let id) = alertManager.state, id == corridor.id {
                        MapPolygon(coordinates: corridor.coordinates)
                            .foregroundStyle(.red.opacity(0.35))
                            .stroke(.red, lineWidth: 4)
                    } else {
                        MapPolygon(coordinates: corridor.coordinates)
                            .foregroundStyle(.red.opacity(0.25))
                            .stroke(.red.opacity(0.8), lineWidth: 2)
                    }
                }
            }
            .mapControls {
                MapCompass()
                MapScaleView()
            }
            .ignoresSafeArea(edges: .bottom)

            StatusPanel(
                corridorCount: corridors.count,
                nearestCorridor: nearestCorridor,
                errorMessage: locationManager.locationErrorMessage,
                soundEnabled: $soundEnabled,
                canCenterLocation: locationManager.currentLocation != nil,
                centerLocation: centerOnCurrentLocation
            )
        }
        .safeAreaInset(edge: .top) {
            if case .active(let corridorID) = alertManager.state,
               let corridor = corridors.first(where: { $0.id == corridorID }) {
                let distanceMeters = locationManager.currentLocation.flatMap { loc in
                    distanceToPolylineMeters(from: loc.coordinate, polyline: corridor.coordinates)
                }
                let distanceFeet = distanceMeters.map { Int($0 * 3.28084) }
                DrivingAlertView(
                    title: "Speed Camera Corridor Ahead",
                    subtitle: corridor.displayName,
                    distanceText: distanceFeet.map { "\($0) ft" },
                    speedLimit: corridor.speedLimit
                )
                .padding(.top, 12)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(), value: alertManager.state)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            locationManager.startTracking()
            alertManager.soundEnabled = soundEnabled
            DrivingAlertNotificationManager.shared.requestAuthorization()
            alertManager.didActivateAlert = { corridor, distance in
                DrivingAlertNotificationManager.shared.sendSpeedCameraAlert(
                    corridor: corridor,
                    distanceFeet: Int(distance * 3.28084)
                )
            }
            updateAlertState()
        }
        .onChange(of: locationManager.currentLocation) {
            _, newLocation in

            guard newLocation != nil else {
                return
            }

            centerOnCurrentLocation()
            updateAlertState()
        }
        .onChange(of: soundEnabled) { _, newValue in
            alertManager.soundEnabled = newValue
        }
        .onChange(of: scenePhase) { _, newPhase in
            UIApplication.shared.isIdleTimerDisabled = newPhase == .active
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }
}

private struct StatusPanel: View {
    let corridorCount: Int
    let nearestCorridor: (corridor: CameraCorridor, distance: CLLocationDistance)?
    let errorMessage: String?
    @Binding var soundEnabled: Bool
    let canCenterLocation: Bool
    let centerLocation: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    title
                    details
                }
                .fixedSize(horizontal: true, vertical: false)

                Spacer(minLength: 12)
                controls
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center) {
                    title
                    Spacer(minLength: 12)
                    controls
                }

                details
            }
        }
        .padding()
        .frame(maxWidth: 640, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var title: some View {
        Text("Pace")
            .font(.title2)
            .fontWeight(.bold)
    }

    private var controls: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                Button(action: centerLocation) {
                    Image(systemName: "location.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .disabled(!canCenterLocation)
                .accessibilityLabel("Center on My Location")

                SoundToggleButton(isOn: $soundEnabled)
            }
        }
    }

    @ViewBuilder
    private var details: some View {
        Text("Loaded \(corridorCount) speed camera corridors")
            .font(.subheadline)

        if let nearestCorridor {
            let distanceFeet = Int(nearestCorridor.distance * 3.28084)
            let isApproaching = nearestCorridor.distance <= 250

            VStack(alignment: .leading, spacing: 4) {
                Text(isApproaching ? "Approaching speed camera corridor" : "Nearest corridor")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(isApproaching ? .red : .secondary)

                Text(nearestCorridor.corridor.displayName)
                    .font(.caption)

                Text("\(distanceFeet) ft away • Speed limit \(nearestCorridor.corridor.speedLimit) mph")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } else if let errorMessage {
            Text("Waiting for simulator location...")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(errorMessage)
                .font(.caption2)
                .foregroundStyle(.secondary)
        } else {
            Text("Waiting for location...")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    ContentView()
}
