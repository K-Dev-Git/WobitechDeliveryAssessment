//
//  Order.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

/// Core domain entity
nonisolated struct Order: Identifiable, Equatable, Sendable {
    let id: String
    let customerName: String
    let createdAt: Date
    let expectedDeliveryAt: Date?
    let status: OrderStatus
}
