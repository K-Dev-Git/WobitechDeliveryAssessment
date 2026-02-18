//
//  OrderStatusTransitionValidator.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

nonisolated protocol OrderStatusTransitionValidating {
    func canTransition(from: OrderStatus, to: OrderStatus) -> Bool
    func validateTransition(from: OrderStatus, to: OrderStatus) throws
}

nonisolated struct OrderStatusTransitionValidator: OrderStatusTransitionValidating {
    /// Allowed forward transitions for this assignment's status lifecycle.
    private let allowedForwardTransitions: [OrderStatus: Set<OrderStatus>] = [
        .pending: [.inTransit],
        .inTransit: [.delivered],
        .delivered: []
    ]

    func canTransition(from: OrderStatus, to: OrderStatus) -> Bool {
        // Repeated emissions of the same status are considered idempotent updates.
        if from == to {
            return true
        }

        return allowedForwardTransitions[from]?.contains(to) ?? false
    }

    func validateTransition(from: OrderStatus, to: OrderStatus) throws {
        guard canTransition(from: from, to: to) else {
            throw AppError.invalidStatusTransition(from: from, to: to)
        }
    }
}
