//
//  OrderDetailsUpdateState.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

/// This State is separate from load state -- purpose:  to model details-screen live-update progress explicitly.
nonisolated enum OrderDetailsUpdateState: Equatable {
    case idle
    case updating
    case completed
    case failed(AppError)
}
