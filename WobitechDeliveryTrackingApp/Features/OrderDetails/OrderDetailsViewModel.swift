//
//  OrderDetailsViewModel.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation
import Observation

@MainActor
@Observable
final class OrderDetailsViewModel {
    private(set) var state: LoadState<OrderDetailsViewData> = .idle
    private(set) var updateState: OrderDetailsUpdateState = .idle

    let orderID: String

    // Repository and validator are ignored by Observation because they do not directly affect rendering.
    @ObservationIgnored private let repository: any OrdersRepository
    @ObservationIgnored private let transitionValidator: any OrderStatusTransitionValidating
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    init(
        orderID: String,
        repository: any OrdersRepository,
        transitionValidator: any OrderStatusTransitionValidating = OrderStatusTransitionValidator(),
        now: @escaping @Sendable () -> Date = Date.init
    ) {
        self.orderID = orderID
        self.repository = repository
        self.transitionValidator = transitionValidator
        self.now = now
    }

    deinit {
        updatesTask?.cancel()
    }

    func onAppear() {
        loadAndObserveOrder()
    }

    func onDisappear() {
        updatesTask?.cancel()
        updatesTask = nil

        if case .updating = updateState {
            updateState = .idle
        }
    }

    func retryTapped() {
        loadAndObserveOrder()
    }

    private func loadAndObserveOrder() {
        updatesTask?.cancel()
        state = .loading
        updateState = .idle

        updatesTask = Task { @MainActor [weak self] in
            guard let self else {
                return
            }

            do {
                let order = try await fetchSelectedOrder()
                state = .loaded(OrderDetailsViewData(order: order))
                updateState = .updating

                try await observeUpdates()

                if case .updating = updateState {
                    updateState = .completed
                }
            } catch is CancellationError {
                // Cancellation is expected when the screen disappears or the view model deinitializes.
            } catch {
                handleError(mapError(error))
            }

            updatesTask = nil
        }
    }

    private func fetchSelectedOrder() async throws -> Order {
        let orders = try await repository.fetchOrders()

        guard let selectedOrder = orders.first(where: { $0.id == orderID }) else {
            throw AppError.orderNotFound(orderID: orderID)
        }

        return selectedOrder
    }

    private func observeUpdates() async throws {
        for try await nextStatus in repository.observeStatusUpdates(orderID: orderID) {
            try Task.checkCancellation()
            try applyStatusUpdate(nextStatus)
        }
    }

    private func applyStatusUpdate(_ nextStatus: OrderStatus) throws {
        guard case let .loaded(currentDetails) = state else {
            return
        }

        // Validation prevents silently accepting backward/out-of-order status transitions.
        try transitionValidator.validateTransition(from: currentDetails.status, to: nextStatus)
        state = .loaded(currentDetails.updatingStatus(to: nextStatus, at: now()))
    }

    private func handleError(_ error: AppError) {
        switch state {
        case .idle, .loading, .empty, .failed:
            state = .failed(error)
        case .loaded:
            updateState = .failed(error)
        }
    }

    private func mapError(_ error: Error) -> AppError {
        if let appError = error as? AppError {
            return appError
        }

        return .unknown(message: error.localizedDescription)
    }
}
