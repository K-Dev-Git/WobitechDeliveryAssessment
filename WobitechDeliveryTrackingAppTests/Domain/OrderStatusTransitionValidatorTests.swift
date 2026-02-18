//
//  OrderStatusTransitionValidatorTests.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import XCTest
@testable import WobitechDeliveryTrackingApp

final class OrderStatusTransitionValidatorTests: XCTestCase {
    private var validator: OrderStatusTransitionValidator!

    override func setUp() {
        super.setUp()
        validator = OrderStatusTransitionValidator()
    }

    override func tearDown() {
        validator = nil
        super.tearDown()
    }

    func test_canTransition_allowsPendingToInTransit() {
        XCTAssertTrue(validator.canTransition(from: .pending, to: .inTransit))
    }

    func test_canTransition_allowsInTransitToDelivered() {
        XCTAssertTrue(validator.canTransition(from: .inTransit, to: .delivered))
    }

    func test_canTransition_allowsSameState() {
        XCTAssertTrue(validator.canTransition(from: .pending, to: .pending))
        XCTAssertTrue(validator.canTransition(from: .inTransit, to: .inTransit))
        XCTAssertTrue(validator.canTransition(from: .delivered, to: .delivered))
    }

    func test_canTransition_rejectsBackwardTransition() {
        XCTAssertFalse(validator.canTransition(from: .delivered, to: .inTransit))
    }

    func test_canTransition_rejectsSkippedTransition() {
        XCTAssertFalse(validator.canTransition(from: .pending, to: .delivered))
    }

    func test_validateTransition_throwsForIllegalTransition() {
        XCTAssertThrowsError(try validator.validateTransition(from: .delivered, to: .pending)) { error in
            XCTAssertEqual(
                error as? AppError,
                .invalidStatusTransition(from: .delivered, to: .pending)
            )
        }
    }
}
