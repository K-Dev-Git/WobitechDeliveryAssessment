//
//  OrderListView.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import SwiftUI

@MainActor
struct OrderListView: View {
    @Bindable var viewModel: OrderListViewModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Status", selection: filterBinding) {
                    ForEach(OrderListFilter.allCases, id: \.self) { filter in
                        Text(filter.displayTitle)
                            .tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("Order Status Filter")

                // A single switch keeps loading/empty/error/content states explicit and easy to audit.
                Group {
                    switch viewModel.state {
                    case .idle, .loading:
                        LoadingStateView()
                    case .empty:
                        EmptyStateView(filter: viewModel.filter)
                    case let .failed(error):
                        ErrorStateView(
                            message: error.localizedDescription,
                            retryAction: viewModel.retryTapped
                        )
                    case let .loaded(rows):
                        List(rows) { row in
                            NavigationLink(value: row.id) {
                                OrderRowCell(row: row)
                            }
                        }
                        .listStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .navigationTitle("Orders")
            .navigationDestination(for: String.self) { orderID in
                OrderDetailsView(
                    viewModel: AppFactory.makeOrderDetailsViewModel(orderID: orderID)
                )
            }
        }
        .task {
            // Load is triggered on first appearance; ViewModel guards repeat work.
            viewModel.onAppear()
        }
    }

    private var filterBinding: Binding<OrderListFilter> {
        // Two-way binding stays local so the ViewModel remains the source of truth.
        Binding(
            get: { viewModel.filter },
            set: { viewModel.filterChanged($0) }
        )
    }
}

private struct OrderRowCell: View {
    let row: OrderRowViewData

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.customerName)
                        .font(.headline)

                    Text("Order #\(row.id)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)
                StatusBadgeView(status: row.status)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Created: \(row.createdAt.formatted(date: .abbreviated, time: .shortened))")
                if let expectedDeliveryAt = row.expectedDeliveryAt {
                    Text("Expected: \(expectedDeliveryAt.formatted(date: .abbreviated, time: .shortened))")
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}

private struct LoadingStateView: View {
    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Loading orders...")
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityLabel("Loading Orders")
    }
}

private struct EmptyStateView: View {
    let filter: OrderListFilter

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "shippingbox")
                .font(.system(size: 34))
                .foregroundStyle(.secondary)

            Text("No orders found")
                .font(.headline)

            Text(description)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 340)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var description: String {
        switch filter {
        case .all:
            return "There are currently no orders to show."
        case .pending, .inTransit, .delivered:
            return "No \(filter.displayTitle.lowercased()) orders match this filter."
        }
    }
}

private struct ErrorStateView: View {
    let message: String
    let retryAction: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 34))
                .foregroundStyle(.red)

            Text("Could not load orders")
                .font(.headline)

            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 340)

            Button("Retry") {
                retryAction()
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("Retry Loading Orders")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 20)
    }
}

#Preview("X") {
    ContentView(viewModel: AppFactory.makePreviewOrderListViewModel())
}

