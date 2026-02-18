//
//  DefaultOrdersRepository.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

nonisolated struct DefaultOrdersRepository: OrdersRepository {
    private let dataSource: MockOrdersDataSource

    init(dataSource: MockOrdersDataSource) {
        self.dataSource = dataSource
    }

    func fetchOrders() async throws -> [Order] {
        do {
            let dtos = try await dataSource.fetchOrderDTOs()
            return try dtos.map(OrderMapper.map)
        } catch {
            throw mapError(error)
        }
    }

    func observeStatusUpdates(orderID: String) -> AsyncThrowingStream<OrderStatus, Error> {
        AsyncThrowingStream { continuation in
            // Bridge data-source stream so repository remains the single error-mapping boundary.
            let streamTask = Task {
                let sourceStream = await dataSource.observeStatusUpdates(orderID: orderID)

                do {
                    for try await status in sourceStream {
                        continuation.yield(status)
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: mapError(error))
                }
            }

            continuation.onTermination = { _ in
                streamTask.cancel()
            }
        }
    }

    private func mapError(_ error: Error) -> AppError {
        if let appError = error as? AppError {
            return appError
        }

        return AppError.unknown(message: error.localizedDescription)
    }
}
