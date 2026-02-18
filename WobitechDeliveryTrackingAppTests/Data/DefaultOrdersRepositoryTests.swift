//
//  DefaultOrdersRepositoryTests.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import XCTest
@testable import WobitechDeliveryTrackingApp

final class DefaultOrdersRepositoryTests: XCTestCase {
    private let fixedNow = Date(timeIntervalSince1970: 1_735_689_600) // Jan 1, 2025 UTC

    func test_fetchOrders_mapsDTOsToDomainModels() async throws {
        let source = MockOrdersDataSource(
            scenario: .success(
                orders: [
                    MockOrderDTO(
                        id: "order-1",
                        customerName: "Casey",
                        createdAt: fixedNow,
                        expectedDeliveryAt: fixedNow.addingTimeInterval(7_200),
                        statusRawValue: OrderStatus.inTransit.rawValue
                    )
                ]
            ),
            delayProvider: ImmediateDelayProvider()
        )
        let repository = DefaultOrdersRepository(dataSource: source)

        let orders = try await repository.fetchOrders()

        XCTAssertEqual(
            orders,
            [
                Order(
                    id: "order-1",
                    customerName: "Casey",
                    createdAt: fixedNow,
                    expectedDeliveryAt: fixedNow.addingTimeInterval(7_200),
                    status: .inTransit
                )
            ]
        )
    }

    func test_fetchOrders_propagatesDataSourceFailure() async {
        let expectedError = AppError.dataSourceFailure(message: "List failed")
        let source = MockOrdersDataSource(
            scenario: .failure(expectedError),
            delayProvider: ImmediateDelayProvider()
        )
        let repository = DefaultOrdersRepository(dataSource: source)

        do {
            _ = try await repository.fetchOrders()
            XCTFail("Expected fetchOrders to throw")
        } catch {
            XCTAssertEqual(error as? AppError, expectedError)
        }
    }

    func test_fetchOrders_throwsMappingErrorForUnsupportedStatus() async {
        let source = MockOrdersDataSource(
            scenario: .success(
                orders: [
                    MockOrderDTO(
                        id: "order-2",
                        customerName: "Jordan",
                        createdAt: fixedNow,
                        expectedDeliveryAt: nil,
                        statusRawValue: "invalid_status"
                    )
                ]
            ),
            delayProvider: ImmediateDelayProvider()
        )
        let repository = DefaultOrdersRepository(dataSource: source)

        do {
            _ = try await repository.fetchOrders()
            XCTFail("Expected fetchOrders to throw")
        } catch {
            XCTAssertEqual(
                error as? AppError,
                AppError.dataSourceFailure(message: "Unsupported status value: invalid_status")
            )
        }
    }

    func test_observeStatusUpdates_emitsInOrderAndCompletes() async throws {
        let source = MockOrdersDataSource(
            scenario: .success(
                orders: [],
                updatesByOrderID: [
                    "order-10": .sequence([
                        MockStatusUpdateStep(status: .pending, delay: .milliseconds(10)),
                        MockStatusUpdateStep(status: .inTransit, delay: .milliseconds(10)),
                        MockStatusUpdateStep(status: .delivered, delay: .milliseconds(10))
                    ])
                ]
            ),
            delayProvider: ImmediateDelayProvider()
        )
        let repository = DefaultOrdersRepository(dataSource: source)

        var received: [OrderStatus] = []
        for try await status in repository.observeStatusUpdates(orderID: "order-10") {
            received.append(status)
        }

        XCTAssertEqual(received, [.pending, .inTransit, .delivered])
    }

    func test_observeStatusUpdates_propagatesFailure() async {
        let expectedError = AppError.dataSourceFailure(message: "Update stream failed")
        let source = MockOrdersDataSource(
            scenario: .success(
                orders: [],
                updatesByOrderID: [
                    "order-11": .failure(error: expectedError, delay: .milliseconds(10))
                ]
            ),
            delayProvider: ImmediateDelayProvider()
        )
        let repository = DefaultOrdersRepository(dataSource: source)

        do {
            for try await _ in repository.observeStatusUpdates(orderID: "order-11") {
                XCTFail("Did not expect any status before failure")
            }
            XCTFail("Expected observeStatusUpdates to throw")
        } catch {
            XCTAssertEqual(error as? AppError, expectedError)
        }
    }
}
