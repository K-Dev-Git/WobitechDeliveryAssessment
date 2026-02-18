//
//  OrderMapper.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

nonisolated enum OrderMapper {
    static func map(_ dto: MockOrderDTO) throws -> Order {
        guard let status = OrderStatus(rawValue: dto.statusRawValue) else {
            throw AppError.dataSourceFailure(message: "Unsupported status value: \(dto.statusRawValue)")
        }

        return Order(
            id: dto.id,
            customerName: dto.customerName,
            createdAt: dto.createdAt,
            expectedDeliveryAt: dto.expectedDeliveryAt,
            status: status
        )
    }
}
