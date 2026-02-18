//
//  UITestOrdersRepository.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

actor UITestFetchSequence {
    private var results: [Result<[Order], AppError>]

    init(results: [Result<[Order], AppError>]) {
        self.results = results
    }

    func next() throws -> [Order] {
        guard !results.isEmpty else {
            return []
        }

        return try results.removeFirst().get()
    }
}


/// Lightweight repository used only by launch arguments scenarios for UI tests
/// 
nonisolated struct UITestOrdersRepository: OrdersRepository {
    private let fetchSequence: UITestFetchSequence

    init(fetchResults: [Result<[Order], AppError>]) {
        self.fetchSequence = UITestFetchSequence(results: fetchResults)
    }

    func fetchOrders() async throws -> [Order] {
        try await fetchSequence.next()
    }

    func observeStatusUpdates(orderID: String) -> AsyncThrowingStream<OrderStatus, Error> {
        AsyncThrowingStream { continuation in
            continuation.finish()
        }
    }
}
