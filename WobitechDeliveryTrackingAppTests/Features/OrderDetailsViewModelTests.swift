//
//  OrderDetailsViewModelTests.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import XCTest
@testable import WobitechDeliveryTrackingApp

final class OrderDetailsViewModelTests: XCTestCase {
    private nonisolated struct StubRepository: OrdersRepository {
        let fetchHandler: @Sendable () async throws -> [Order]
        let updatesHandler: @Sendable (String) -> AsyncThrowingStream<OrderStatus, Error>

        init(
            fetchHandler: @escaping @Sendable () async throws -> [Order],
            updatesHandler: @escaping @Sendable (String) -> AsyncThrowingStream<OrderStatus, Error>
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

    @MainActor
    func test_onAppear_loadsOrderAndStartsUpdating() async {
        let order = makeOrder(id: "order-1", status: .pending, createdAt: Date(timeIntervalSince1970: 1_735_689_600))
        let stream = AsyncThrowingStream<OrderStatus, Error>.makeStream()
        let viewModel = OrderDetailsViewModel(
            orderID: "order-1",
            repository: StubRepository(
                fetchHandler: { [order] in [order] },
                updatesHandler: { _ in stream.stream }
            )
        )

        viewModel.onAppear()

        XCTAssertEqual(viewModel.state, .loading)

        await assertEventually(viewModel) { model in
            model.state == .loaded(OrderDetailsViewData(order: order))
                && model.updateState == .updating
        }

        stream.continuation.finish()
    }

    @MainActor
    func test_streamUpdates_applyProgressionInOrder() async {
        let order = makeOrder(id: "order-2", status: .pending, createdAt: Date(timeIntervalSince1970: 1_735_690_000))
        let stream = AsyncThrowingStream<OrderStatus, Error>.makeStream()
        let expectedFirstUpdateTimestamp = Date(timeIntervalSince1970: 1_735_690_100)
        let expectedSecondUpdateTimestamp = Date(timeIntervalSince1970: 1_735_690_200)
        let timestampProvider = TimestampProvider([expectedFirstUpdateTimestamp, expectedSecondUpdateTimestamp])

        let viewModel = OrderDetailsViewModel(
            orderID: "order-2",
            repository: StubRepository(
                fetchHandler: { [order] in [order] },
                updatesHandler: { _ in stream.stream }
            ),
            now: { timestampProvider.next() }
        )

        viewModel.onAppear()

        await assertEventually(viewModel) { model in
            model.updateState == .updating
        }

        stream.continuation.yield(.inTransit)

        await assertEventually(
            viewModel,
            message: "Expected first streamed status to update the current status"
        ) { model in
            guard case let .loaded(details) = model.state else {
                return false
            }

            return details.status == .inTransit
                && details.statusHistory == [.pending, .inTransit]
                && details.lastStatusChangeAt == expectedFirstUpdateTimestamp
        }

        stream.continuation.yield(.delivered)

        await assertEventually(
            viewModel,
            message: "Expected second streamed status to advance to delivered"
        ) { model in
            guard case let .loaded(details) = model.state else {
                return false
            }

            return details.status == .delivered
                && details.statusHistory == [.pending, .inTransit, .delivered]
                && details.lastStatusChangeAt == expectedSecondUpdateTimestamp
        }

        stream.continuation.finish()
    }

    @MainActor
    func test_streamCompletion_setsCompletedUpdateState() async {
        let order = makeOrder(id: "order-3", status: .inTransit, createdAt: Date(timeIntervalSince1970: 1_735_691_000))
        let stream = AsyncThrowingStream<OrderStatus, Error>.makeStream()
        let viewModel = OrderDetailsViewModel(
            orderID: "order-3",
            repository: StubRepository(
                fetchHandler: { [order] in [order] },
                updatesHandler: { _ in stream.stream }
            )
        )

        viewModel.onAppear()

        await assertEventually(viewModel) { model in
            model.updateState == .updating
        }

        stream.continuation.finish()

        await assertEventually(
            viewModel,
            message: "Expected completed update state when stream finishes successfully"
        ) { model in
            model.updateState == .completed
        }
    }

    @MainActor
    func test_streamFailure_setsFailedUpdateStateAndKeepsLoadedData() async {
        let order = makeOrder(id: "order-4", status: .pending, createdAt: Date(timeIntervalSince1970: 1_735_692_000))
        let expectedError = AppError.dataSourceFailure(message: "Stream failed")
        let stream = AsyncThrowingStream<OrderStatus, Error>.makeStream()
        let viewModel = OrderDetailsViewModel(
            orderID: "order-4",
            repository: StubRepository(
                fetchHandler: { [order] in [order] },
                updatesHandler: { _ in stream.stream }
            )
        )

        viewModel.onAppear()

        await assertEventually(viewModel) { model in
            model.updateState == .updating
        }

        stream.continuation.finish(throwing: expectedError)

        await assertEventually(
            viewModel,
            message: "Expected failed update state when stream throws"
        ) { model in
            model.updateState == .failed(expectedError)
        }

        XCTAssertEqual(viewModel.state, .loaded(OrderDetailsViewData(order: order)))
    }

    @MainActor
    func test_onDisappear_cancelsUpdatesAndPreventsFurtherMutations() async {
        let order = makeOrder(id: "order-5", status: .pending, createdAt: Date(timeIntervalSince1970: 1_735_693_000))
        let stream = AsyncThrowingStream<OrderStatus, Error>.makeStream()
        let viewModel = OrderDetailsViewModel(
            orderID: "order-5",
            repository: StubRepository(
                fetchHandler: { [order] in [order] },
                updatesHandler: { _ in stream.stream }
            )
        )

        viewModel.onAppear()

        await assertEventually(viewModel) { model in
            model.updateState == .updating
        }

        viewModel.onDisappear()
        XCTAssertEqual(viewModel.updateState, .idle)

        await Task.yield()
        await Task.yield()

        stream.continuation.yield(.inTransit)
        await Task.yield()

        guard case let .loaded(details) = viewModel.state else {
            XCTFail("Expected loaded state after cancellation")
            return
        }

        XCTAssertEqual(details.status, .pending)

        stream.continuation.finish()
    }

    @MainActor
    private func assertEventually(
        _ viewModel: OrderDetailsViewModel,
        timeoutNanoseconds: UInt64 = 1_000_000_000,
        message: String = "Condition not reached in time",
        condition: (OrderDetailsViewModel) -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        let deadline = DispatchTime.now().uptimeNanoseconds + timeoutNanoseconds

        while !condition(viewModel) {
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

private final class TimestampProvider: @unchecked Sendable {
    private var values: [Date]
    private let queue = DispatchQueue(label: "delivery-tracking.tests.timestamp-provider")

    init(_ values: [Date]) {
        self.values = values
    }

    func next() -> Date {
        queue.sync {
            guard !values.isEmpty else {
                return Date(timeIntervalSince1970: .zero)
            }

            return values.removeFirst()
        }
    }
}
