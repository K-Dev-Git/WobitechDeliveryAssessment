//
//  MockOrderDTO.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

/// DTO that mimics a backend payload independently from domain models
/// 
nonisolated struct MockOrderDTO: Equatable, Sendable {
    let id: String
    let customerName: String
    let createdAt: Date
    let expectedDeliveryAt: Date?
    let statusRawValue: String
}
