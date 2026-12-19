//
//  PaceApp.swift
//  Pace
//
//  Created by Josh Shabun on 6/10/26.
//

import SwiftUI

@main
struct PaceApp: App {
    init() {
        DrivingAlertNotificationManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
