//
//  OrderDetailsView.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import SwiftUI

@MainActor
struct OrderDetailsView: View {
    @State private var viewModel: OrderDetailsViewModel

    init(viewModel: OrderDetailsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Group {
            switch viewModel.state {
            case .idle, .loading:
                loadingView
            case let .failed(error):
                loadFailureView(error: error)
            case .empty:
                unavailableView
            case let .loaded(details):
                detailsContent(for: details)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle("Order Details")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.onAppear()
        }
        .onDisappear {
            viewModel.onDisappear()
        }
    }

    private var loadingView: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Loading order details...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityLabel("Loading Order Details")
    }

    private var unavailableView: some View {
        VStack(spacing: 12) {
            Image(systemName: "shippingbox")
                .font(.system(size: 34))
                .foregroundStyle(.secondary)
            Text("Order details are unavailable.")
                .font(.headline)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 20)
    }

    private func loadFailureView(error: AppError) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 34))
                .foregroundStyle(.red)

            Text("Could not load order")
                .font(.headline)

            Text(error.localizedDescription)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Try Again") {
                viewModel.retryTapped()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 20)
    }

    private func detailsContent(for details: OrderDetailsViewData) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                orderSummaryCard(details: details)
                progressCard(details: details)
                updatesCard
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private func orderSummaryCard(details: OrderDetailsViewData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(details.customerName)
                .font(.title3.weight(.semibold))

            Text("Order #\(details.id)")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            StatusBadgeView(status: details.status)

            Text("Created: \(details.createdAt.formatted(date: .abbreviated, time: .shortened))")
                .font(.footnote)
                .foregroundStyle(.secondary)

            if let expectedDeliveryAt = details.expectedDeliveryAt {
                Text("Expected: \(expectedDeliveryAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(cardBackground)
    }

    private func progressCard(details: OrderDetailsViewData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Progress")
                .font(.headline)

            // Centralized status history formatting keeps all future status additions consistent.
            Text(details.statusHistory.map(\.displayTitle).joined(separator: " -> "))
                .font(.body)

            if let lastStatusChangeAt = details.lastStatusChangeAt {
                Text("Last change: \(lastStatusChangeAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(cardBackground)
    }

    private var updatesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Live Updates")
                .font(.headline)

            // Update-state switch is explicit so loading/completed/failure are independently testable.
            switch viewModel.updateState {
            case .idle:
                Label("Updates are paused.", systemImage: "pause.circle")
                    .foregroundStyle(.secondary)
            case .updating:
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Listening for status updates...")
                        .foregroundStyle(.secondary)
                }
            case .completed:
                Label("All scripted updates were applied.", systemImage: "checkmark.circle")
                    .foregroundStyle(.green)
            case let .failed(error):
                VStack(alignment: .leading, spacing: 6) {
                    Label("Update stream failed", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                    Text(error.localizedDescription)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(cardBackground)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color(uiColor: .secondarySystemBackground))
    }
}

#Preview("Loaded") {
    NavigationStack {
        OrderDetailsView(viewModel: AppFactory.makePreviewOrderDetailsViewModel(orderID: "DT-1001"))
    }
}

#Preview("Load Failure") {
    NavigationStack {
        OrderDetailsView(
            viewModel: OrderDetailsViewModel(
                orderID: "missing",
                repository: PreviewOrderDetailsFailureRepository()
            )
        )
    }
}

private nonisolated struct PreviewOrderDetailsFailureRepository: OrdersRepository {
    func fetchOrders() async throws -> [Order] {
        throw AppError.dataSourceFailure(message: "Preview load failure")
    }

    func observeStatusUpdates(orderID: String) -> AsyncThrowingStream<OrderStatus, Error> {
        AsyncThrowingStream { continuation in
            continuation.finish()
        }
    }
}
