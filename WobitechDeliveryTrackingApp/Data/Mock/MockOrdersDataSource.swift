//
//  MockOrdersDataSource.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

actor MockOrdersDataSource {
    private let scenario: MockOrdersScenario
    private let delayProvider: any DelayProviding

    init(
        scenario: MockOrdersScenario,
        delayProvider: any DelayProviding = ClockDelayProvider()
    ) {
        self.scenario = scenario
        self.delayProvider = delayProvider
    }

    func fetchOrderDTOs() async throws -> [MockOrderDTO] {
        switch scenario.listScenario {
        case let .success(orders, delay):
            try await delayProvider.sleep(for: delay)
            return orders
        case let .empty(delay):
            try await delayProvider.sleep(for: delay)
            return []
        case let .failure(error, delay):
            try await delayProvider.sleep(for: delay)
            throw error
        }
    }

    func observeStatusUpdates(orderID: String) -> AsyncThrowingStream<OrderStatus, Error> {
        let updateScenario = scenario.updatesByOrderID[orderID] ?? .none
        let delayProvider = self.delayProvider

        return AsyncThrowingStream { continuation in
            // Drive scripted updates in a child task and cancel it when stream terminates.
            let streamTask = Task {
                do {
                    switch updateScenario {
                    case let .sequence(steps):
                        for step in steps {
                            try Task.checkCancellation()
                            try await delayProvider.sleep(for: step.delay)
                            continuation.yield(step.status)
                        }
                        continuation.finish()
                    case let .failure(error, delay):
                        try Task.checkCancellation()
                        try await delayProvider.sleep(for: delay)
                        continuation.finish(throwing: error)
                    case .none:
                        continuation.finish()
                    }
                } catch is CancellationError {
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in
                streamTask.cancel()
            }
        }
    }
}
