//
//  DelayProviding.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

nonisolated protocol DelayProviding: Sendable {
    func sleep(for duration: Duration) async throws
}

nonisolated struct ClockDelayProvider: DelayProviding {
    private let clock: any Clock<Duration>

    init(clock: any Clock<Duration> = ContinuousClock()) {
        self.clock = clock
    }

    func sleep(for duration: Duration) async throws {
        try await clock.sleep(for: duration)
    }
}

nonisolated struct ImmediateDelayProvider: DelayProviding {
    func sleep(for duration: Duration) async throws {
        // Used by tests to make async update scenarios deterministic + fast.
    }
}
