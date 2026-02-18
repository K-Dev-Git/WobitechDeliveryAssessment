//
//  StatusBadgeView.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import SwiftUI

@MainActor
struct StatusBadgeView: View {
    let status: OrderStatus

    var body: some View {
        Text(status.displayTitle.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(accentColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(accentColor.opacity(0.15))
            )
            .accessibilityLabel("Status \(status.displayTitle)")
    }

    private var accentColor: Color {
        switch status {
        case .pending:
            return .orange
        case .inTransit:
            return .blue
        case .delivered:
            return .green
        }
    }
}
