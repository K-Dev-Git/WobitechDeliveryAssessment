//
//  MockOrdersDataSourceTests.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import XCTest
@testable import WobitechDeliveryTrackingApp

final class MockOrdersDataSourceTests: XCTestCase {
    private let fixedNow = Date(timeIntervalSince1970: 1_735_689_600) // Jan 1, 2025 UTC

    func test_fetchOrderDTOs_returnsSuccessOrders() async throws {
        let orders = [
            MockOrderDTO(
                id: "order-1",
                customerName: "Alex",
                createdAt: fixedNow,
                expectedDeliveryAt: fixedNow.addingTimeInterval(3_600),
                statusRawValue: OrderStatus.pending.rawValue
            )
        ]
        let source = MockOrdersDataSource(
            scenario: .success(orders: orders),
            delayProvider: ImmediateDelayProvider()
        )

        let result = try await source.fetchOrderDTOs()

        XCTAssertEqual(result, orders)
    }

    func test_fetchOrderDTOs_returnsEmptyForEmptyScenario() async throws {
        let source = MockOrdersDataSource(
            scenario: .empty(),
            delayProvider: ImmediateDelayProvider()
        )

        let result = try await source.fetchOrderDTOs()

        XCTAssertTrue(result.isEmpty)
    }

    func test_fetchOrderDTOs_throwsFailure() async {
        let expectedError = AppError.dataSourceFailure(message: "List request failed")
        let source = MockOrdersDataSource(
            scenario: .failure(expectedError),
            delayProvider: ImmediateDelayProvider()
        )

        do {
            _ = try await source.fetchOrderDTOs()
            XCTFail("Expected fetchOrderDTOs to throw")
        } catch {
            XCTAssertEqual(error as? AppError, expectedError)
        }
    }

    func test_observeStatusUpdates_emitsScriptedStatusesInOrder() async throws {
        let steps = [
            MockStatusUpdateStep(status: .pending, delay: .milliseconds(5)),
            MockStatusUpdateStep(status: .inTransit, delay: .milliseconds(5)),
            MockStatusUpdateStep(status: .delivered, delay: .milliseconds(5))
        ]

        let source = MockOrdersDataSource(
            scenario: .success(
                orders: [],
                updatesByOrderID: [
                    "order-42": .sequence(steps)
                ]
            ),
            delayProvider: ImmediateDelayProvider()
        )

        let updates = await source.observeStatusUpdates(orderID: "order-42")
        var received: [OrderStatus] = []

        for try await status in updates {
            received.append(status)
        }

        XCTAssertEqual(received, [.pending, .inTransit, .delivered])
    }
}
