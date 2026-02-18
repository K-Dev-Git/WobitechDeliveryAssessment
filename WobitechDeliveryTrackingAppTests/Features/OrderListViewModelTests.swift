//
//  OrderListViewModelTests.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import XCTest
@testable import WobitechDeliveryTrackingApp

final class OrderListViewModelTests: XCTestCase {
    private nonisolated struct StubRepository: OrdersRepository {
        let fetchHandler: @Sendable () async throws -> [Order]
        let updatesHandler: @Sendable (String) -> AsyncThrowingStream<OrderStatus, Error>

        init(
            fetchHandler: @escaping @Sendable () async throws -> [Order],
            updatesHandler: @escaping @Sendable (String) -> AsyncThrowingStream<OrderStatus, Error> = { _ in
                AsyncThrowingStream { continuation in
                    continuation.finish()
                }
            }
        ) {
            self.fetchHandler = fetchHandler
            self.updatesHandler = updatesHandler
        }

        func fetchOrders() async throws -> [Order] {
            try await fetchHandler()
        }

        func observeStatusUpdates(orderID: String) -> AsyncThrowingStream<OrderStatus, Error> {
            updatesHandler(orderID)
        }
    }

    private actor FetchSequence {
        private var queuedResults: [Result<[Order], Error>]

        init(_ queuedResults: [Result<[Order], Error>]) {
            self.queuedResults = queuedResults
        }

        func next() throws -> [Order] {
            guard !queuedResults.isEmpty else {
                return []
            }

            return try queuedResults.removeFirst().get()
        }
    }

    @MainActor
    func test_onAppear_transitionsLoadingToLoaded() async {
        let date1 = Date(timeIntervalSince1970: 1_735_689_600)
        let date2 = Date(timeIntervalSince1970: 1_735_690_000)
        let sequence = FetchSequence([
            .success([
                makeOrder(id: "order-1", status: .pending, createdAt: date1),
                makeOrder(id: "order-2", status: .delivered, createdAt: date2)
            ])
        ])

        let viewModel = OrderListViewModel(
            repository: StubRepository(fetchHandler: { try await sequence.next() })
        )

        viewModel.onAppear()

        XCTAssertEqual(viewModel.state, .loading)

        await assertEventually(
            viewModel,
            message: "Expected loaded state after successful fetch"
        ) { state in
            if case let .loaded(rows) = state {
                return rows.map(\.id) == ["order-2", "order-1"]
            }

            return false
        }
    }

    @MainActor
    func test_onAppear_transitionsLoadingToEmpty() async {
        let sequence = FetchSequence([.success([])])
        let viewModel = OrderListViewModel(
            repository: StubRepository(fetchHandler: { try await sequence.next() })
        )

        viewModel.onAppear()

        XCTAssertEqual(viewModel.state, .loading)

        await assertEventually(
            viewModel,
            message: "Expected empty state when repository returns no orders"
        ) { state in
            state == .empty
        }
    }

    @MainActor
    func test_onAppear_transitionsLoadingToFailed() async {
        let expectedError = AppError.dataSourceFailure(message: "Fetch failed")
        let sequence = FetchSequence([.failure(expectedError)])
        let viewModel = OrderListViewModel(
            repository: StubRepository(fetchHandler: { try await sequence.next() })
        )

        viewModel.onAppear()

        XCTAssertEqual(viewModel.state, .loading)

        await assertEventually(
            viewModel,
            message: "Expected failed state when repository throws"
        ) { state in
            state == .failed(expectedError)
        }
    }

    @MainActor
    func test_retry_reloadsAfterFailureAndTransitionsToLoaded() async {
        let expectedError = AppError.dataSourceFailure(message: "Initial fetch failed")
        let successOrder = makeOrder(
            id: "order-retry",
            status: .inTransit,
            createdAt: Date(timeIntervalSince1970: 1_735_691_000)
        )

        let sequence = FetchSequence([
            .failure(expectedError),
            .success([successOrder])
        ])
        let viewModel = OrderListViewModel(
            repository: StubRepository(fetchHandler: { try await sequence.next() })
        )

        viewModel.onAppear()

        await assertEventually(viewModel) { state in
            state == .failed(expectedError)
        }

        viewModel.retryTapped()

        XCTAssertEqual(viewModel.state, .loading)

        await assertEventually(
            viewModel,
            message: "Expected loaded state after retry succeeds"
        ) { state in
            if case let .loaded(rows) = state {
                return rows.map(\.id) == ["order-retry"]
            }

            return false
        }
    }

    @MainActor
    func test_filterChange_updatesVisibleRowsDeterministically() async {
        let sequence = FetchSequence([
            .success([
                makeOrder(id: "o1", status: .pending, createdAt: Date(timeIntervalSince1970: 100)),
                makeOrder(id: "o2", status: .delivered, createdAt: Date(timeIntervalSince1970: 200))
            ])
        ])
        let viewModel = OrderListViewModel(
            repository: StubRepository(fetchHandler: { try await sequence.next() })
        )

        viewModel.onAppear()

        await assertEventually(viewModel) { state in
            if case let .loaded(rows) = state {
                return rows.map(\.id) == ["o2", "o1"]
            }

            return false
        }

        viewModel.filterChanged(.pending)
        XCTAssertEqual(viewModel.state, .loaded([OrderRowViewData(order: makeOrder(id: "o1", status: .pending, createdAt: Date(timeIntervalSince1970: 100)))]))

        viewModel.filterChanged(.inTransit)
        XCTAssertEqual(viewModel.state, .empty)

        viewModel.filterChanged(.all)
        if case let .loaded(rows) = viewModel.state {
            XCTAssertEqual(rows.map(\.id), ["o2", "o1"])
        } else {
            XCTFail("Expected loaded state after resetting filter to all")
        }
    }

    @MainActor
    private func assertEventually(
        _ viewModel: OrderListViewModel,
        timeoutNanoseconds: UInt64 = 1_000_000_000,
        message: String = "Condition not reached in time",
        condition: (LoadState<[OrderRowViewData]>) -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        let deadline = DispatchTime.now().uptimeNanoseconds + timeoutNanoseconds

        while !condition(viewModel.state) {
            if DispatchTime.now().uptimeNanoseconds > deadline {
                XCTFail(message, file: file, line: line)
                return
            }

            await Task.yield()
        }
    }

    private func makeOrder(id: String, status: OrderStatus, createdAt: Date) -> Order {
        Order(
            id: id,
            customerName: "Customer \(id)",
            createdAt: createdAt,
            expectedDeliveryAt: createdAt.addingTimeInterval(3_600),
            status: status
        )
    }
}
