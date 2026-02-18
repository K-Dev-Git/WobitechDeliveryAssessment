//
//  AppFactory.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

@MainActor
enum AppFactory {
    static func makeOrderListViewModel() -> OrderListViewModel {
        switch AppLaunchScenario.fromProcessInfo() {
        case .standard:
            return makeOrderListViewModel(listDelay: .milliseconds(700))
        case .listErrorThenRetrySuccess:
            return makeUITestErrorThenRetryListViewModel()
        }
    }

    static func makePreviewOrderListViewModel() -> OrderListViewModel {
        makeOrderListViewModel(listDelay: .zero)
    }

    static func makeOrderDetailsViewModel(orderID: String) -> OrderDetailsViewModel {
        makeOrderDetailsViewModel(orderID: orderID, listDelay: .milliseconds(700))
    }

    static func makePreviewOrderDetailsViewModel(orderID: String) -> OrderDetailsViewModel {
        makeOrderDetailsViewModel(orderID: orderID, listDelay: .zero)
    }

    private static func makeOrderListViewModel(listDelay: Duration) -> OrderListViewModel {
        let repository = makeRepository(listDelay: listDelay)
        return OrderListViewModel(repository: repository)
    }

    private static func makeOrderDetailsViewModel(
        orderID: String,
        listDelay: Duration
    ) -> OrderDetailsViewModel {
        let repository = makeRepository(listDelay: listDelay)
        return OrderDetailsViewModel(orderID: orderID, repository: repository)
    }

    private static func makeUITestErrorThenRetryListViewModel() -> OrderListViewModel {
        let now = Date(timeIntervalSince1970: 1_735_689_600)
        let scriptedRepository = UITestOrdersRepository(
            fetchResults: [
                .failure(.dataSourceFailure(message: "Scripted list failure")),
                .success(makeSeedOrders(referenceDate: now))
            ]
        )

        return OrderListViewModel(repository: scriptedRepository)
    }

    private static func makeRepository(listDelay: Duration) -> DefaultOrdersRepository {
        let now = Date()
        let seedOrders = makeSeedOrderDTOs(referenceDate: now)

        let scenario = MockOrdersScenario.success(
            orders: seedOrders,
            updatesByOrderID: [
                "DT-1001": .sequence([
                    MockStatusUpdateStep(status: .inTransit, delay: .seconds(4)),
                    MockStatusUpdateStep(status: .delivered, delay: .seconds(5))
                ])
            ],
            delay: listDelay
        )

        // One repository factory keeps list/details screens on the same mock scenario contract.
        let dataSource = MockOrdersDataSource(
            scenario: scenario,
            delayProvider: ClockDelayProvider()
        )
        return DefaultOrdersRepository(dataSource: dataSource)
    }

    private static func makeSeedOrderDTOs(referenceDate: Date) -> [MockOrderDTO] {
        [
            MockOrderDTO(
                id: "DT-1001",
                customerName: "Alex Johnson",
                createdAt: referenceDate.addingTimeInterval(-7_200),
                expectedDeliveryAt: referenceDate.addingTimeInterval(5_400),
                statusRawValue: OrderStatus.pending.rawValue
            ),
            MockOrderDTO(
                id: "DT-1002",
                customerName: "Nora Smith",
                createdAt: referenceDate.addingTimeInterval(-12_600),
                expectedDeliveryAt: referenceDate.addingTimeInterval(1_200),
                statusRawValue: OrderStatus.inTransit.rawValue
            ),
            MockOrderDTO(
                id: "DT-1003",
                customerName: "Liam Walker",
                createdAt: referenceDate.addingTimeInterval(-86_400),
                expectedDeliveryAt: referenceDate.addingTimeInterval(-21_600),
                statusRawValue: OrderStatus.delivered.rawValue
            )
        ]
    }

    private static func makeSeedOrders(referenceDate: Date) -> [Order] {
        makeSeedOrderDTOs(referenceDate: referenceDate).compactMap { dto in
            try? OrderMapper.map(dto)
        }
    }
}
