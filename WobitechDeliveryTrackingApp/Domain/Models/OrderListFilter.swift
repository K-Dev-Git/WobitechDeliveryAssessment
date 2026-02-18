//
//  OrderListFilter.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

/// Order list filter options used by presentation state.
nonisolated enum OrderListFilter: String, CaseIterable, Equatable, Sendable {
    case all
    case pending
    case inTransit
    case delivered

    /// Centralizes filter-to-domain mapping so views remain declarative.
    var matchingStatuses: Set<OrderStatus>? {
        switch self {
        case .all:
            return nil
        case .pending:
            return [.pending]
        case .inTransit:
            return [.inTransit]
        case .delivered:
            return [.delivered]
        }
    }

    var displayTitle: String {
        switch self {
        case .all:
            return "All"
        case .pending:
            return "Pending"
        case .inTransit:
            return "In Transit"
        case .delivered:
            return "Delivered"
        }
    }
}
