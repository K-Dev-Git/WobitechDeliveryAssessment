//
//  AppError.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

// App-Level errors shared across Repo + Presentation
nonisolated enum AppError: Error, Equatable, Sendable {
    case dataSourceFailure(message: String)
    case invalidStatusTransition(from: OrderStatus, to: OrderStatus)
    case orderNotFound(orderID: String)
    case unknown(message: String)
}

extension AppError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .dataSourceFailure(message: let message):
            return "Data Source Failure: \(message)"
        case .invalidStatusTransition(from: let from, to: let to):
            return "Invalid Status Transition: From '\(from)' to '\(to)'"
        case .orderNotFound(orderID: let orderID):
            return "Order with id \(orderID) was not found."
        case .unknown(message: let message):
            return message
        }
    }
}
