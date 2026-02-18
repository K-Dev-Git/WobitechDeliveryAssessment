//
//  WobitechDeliveryTrackingAppApp.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import SwiftUI

@main
struct WobitechDeliveryTrackingAppApp: App {
    var body: some Scene {
        WindowGroup {
            // Composition root: app-level dependency wiring starts here.
            ContentView(viewModel: AppFactory.makeOrderListViewModel())
        }
    }
}
