//
//  OrderRowViewData.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

/// UI-facing model for list rows so screen rendering is decoupled from raw domain entities.
nonisolated struct OrderRowViewData: Identifiable, Equatable, Sendable {
    let id: String
    let customerName: String
    let status: OrderStatus
    let createdAt: Date
    let expectedDeliveryAt: Date?

    init(order: Order) {
        self.id = order.id
        self.customerName = order.customerName
        self.status = order.status
        self.createdAt = order.createdAt
        self.expectedDeliveryAt = order.expectedDeliveryAt
    }

    var statusTitle: String {
        status.displayTitle
    }
}
