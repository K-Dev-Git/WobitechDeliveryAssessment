//
//  OrderStatus.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

/// Delivery Lifecycle.
nonisolated enum OrderStatus: String, Codable, CaseIterable, Equatable, Sendable {
    case pending
    case inTransit
    case delivered

    /// User-facing label kept in domain so UI mapping stays centralized.
    var displayTitle: String {
        switch self {
        case .pending:
            return "Pending"
        case .inTransit:
            return "In Transit"
        case .delivered:
            return "Delivered"
        }
    }
}
