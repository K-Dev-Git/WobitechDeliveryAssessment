//
//  OrderDetailsViewData.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

/// View-facing projection of an order that can evolve independently from Raw Domain entities
/// 
nonisolated struct OrderDetailsViewData: Equatable, Sendable {
    let id: String
    let customerName: String
    let createdAt: Date
    let expectedDeliveryAt: Date?
    let status: OrderStatus
    let statusHistory: [OrderStatus]
    let lastStatusChangeAt: Date?

    init(order: Order) {
        self.id = order.id
        self.customerName = order.customerName
        self.createdAt = order.createdAt
        self.expectedDeliveryAt = order.expectedDeliveryAt
        self.status = order.status
        self.statusHistory = [order.status]
        self.lastStatusChangeAt = nil
    }

    private init(
        id: String,
        customerName: String,
        createdAt: Date,
        expectedDeliveryAt: Date?,
        status: OrderStatus,
        statusHistory: [OrderStatus],
        lastStatusChangeAt: Date?
    ) {
        self.id = id
        self.customerName = customerName
        self.createdAt = createdAt
        self.expectedDeliveryAt = expectedDeliveryAt
        self.status = status
        self.statusHistory = statusHistory
        self.lastStatusChangeAt = lastStatusChangeAt
    }

    func updatingStatus(to newStatus: OrderStatus, at changedAt: Date) -> Self {
        guard status != newStatus else {
            return self
        }

        var updatedHistory = statusHistory
        updatedHistory.append(newStatus)

        return Self(
            id: id,
            customerName: customerName,
            createdAt: createdAt,
            expectedDeliveryAt: expectedDeliveryAt,
            status: newStatus,
            statusHistory: updatedHistory,
            lastStatusChangeAt: changedAt
        )
    }
}
