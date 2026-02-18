//
//  MockOrdersScenario.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

nonisolated struct MockStatusUpdateStep: Equatable, Sendable {
    let status: OrderStatus
    let delay: Duration
}

nonisolated enum MockOrderUpdateScenario: Equatable, Sendable {
    case sequence([MockStatusUpdateStep])
    case failure(error: AppError, delay: Duration)
    case none
}

nonisolated enum MockOrdersListScenario: Equatable, Sendable {
    case success(orders: [MockOrderDTO], delay: Duration)
    case empty(delay: Duration)
    case failure(error: AppError, delay: Duration)
}

nonisolated struct MockOrdersScenario: Equatable, Sendable {
    let listScenario: MockOrdersListScenario
    let updatesByOrderID: [String: MockOrderUpdateScenario]

    static func success(
        orders: [MockOrderDTO],
        updatesByOrderID: [String: MockOrderUpdateScenario] = [:],
        delay: Duration = .zero
    ) -> Self {
        Self(
            listScenario: .success(orders: orders, delay: delay),
            updatesByOrderID: updatesByOrderID
        )
    }

    static func empty(delay: Duration = .zero) -> Self {
        Self(
            listScenario: .empty(delay: delay),
            updatesByOrderID: [:]
        )
    }

    static func failure(_ error: AppError, delay: Duration = .zero) -> Self {
        Self(
            listScenario: .failure(error: error, delay: delay),
            updatesByOrderID: [:]
        )
    }
}
