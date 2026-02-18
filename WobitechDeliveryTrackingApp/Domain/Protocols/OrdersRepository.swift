//
//  OrdersRepository.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

/// Repository abstraction used by ViewModels for list loading and per-order updates.
///
nonisolated protocol OrdersRepository {
    func fetchOrders() async throws -> [Order]
    func observeStatusUpdates(orderID: String) -> AsyncThrowingStream<OrderStatus, Error>
}
