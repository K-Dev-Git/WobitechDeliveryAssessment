//
//  OrderListViewModel.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation
import Observation

@MainActor
@Observable
final class OrderListViewModel {
    private(set) var state: LoadState<[OrderRowViewData]> = .idle
    private(set) var filter: OrderListFilter = .all

    @ObservationIgnored private let repository: any OrdersRepository
    @ObservationIgnored private var allRows: [OrderRowViewData] = []
    @ObservationIgnored private var loadTask: Task<Void, Never>?

    init(repository: any OrdersRepository) {
        self.repository = repository
    }

    deinit {
        loadTask?.cancel()
    }

    func onAppear() {
        guard case .idle = state else {
            return
        }

        loadOrders()
    }

    func retryTapped() {
        loadOrders()
    }

    func filterChanged(_ filter: OrderListFilter) {
        self.filter = filter

        guard !allRows.isEmpty else {
            return
        }

        // Filtering derives visible rows from the full loaded set without re-fetching.
        applyFilterToCurrentRows()
    }

    private func loadOrders() {
        loadTask?.cancel()
        state = .loading

        loadTask = Task { @MainActor [weak self] in
            guard let self else {
                return
            }

            do {
                let orders = try await repository.fetchOrders()
                allRows = orders
                    .map(OrderRowViewData.init)
                    .sorted(by: { $0.createdAt > $1.createdAt })

                applyFilterToCurrentRows()
            } catch is CancellationError {
                // Ignore cancellation because it indicates the load was superseded.
            } catch {
                state = .failed(mapError(error))
            }
        }
    }

    private func applyFilterToCurrentRows() {
        let filtered = filteredRows(from: allRows, using: filter)
        state = filtered.isEmpty ? .empty : .loaded(filtered)
    }

    private func filteredRows(
        from rows: [OrderRowViewData],
        using filter: OrderListFilter
    ) -> [OrderRowViewData] {
        guard let matchingStatuses = filter.matchingStatuses else {
            return rows
        }

        return rows.filter { matchingStatuses.contains($0.status) }
    }

    private func mapError(_ error: Error) -> AppError {
        if let appError = error as? AppError {
            return appError
        }

        return .unknown(message: error.localizedDescription)
    }
}
