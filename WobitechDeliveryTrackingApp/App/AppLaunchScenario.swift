//
//  AppLaunchScenario.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import Foundation

nonisolated enum AppLaunchScenario: String {
    case standard
    case listErrorThenRetrySuccess = "list-error-then-retry-success"

    static func fromProcessInfo(processInfo: ProcessInfo = .processInfo) -> Self {
        // Launch arguments provide deterministic app scenarios for UI smoke tests.
        guard
            let index = processInfo.arguments.firstIndex(of: "--ui-test-scenario"),
            processInfo.arguments.indices.contains(index + 1)
        else {
            return .standard
        }

        return Self(rawValue: processInfo.arguments[index + 1]) ?? .standard
    }
}
