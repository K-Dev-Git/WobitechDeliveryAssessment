//
//  ContentView.swift
//  WobitechDeliveryTrackingApp
//
//  Created by Khurram Nisar on 18/2/2026.
//

import SwiftUI

@MainActor
struct ContentView: View {
    @State private var viewModel: OrderListViewModel

    init(viewModel: OrderListViewModel) {
        _viewModel = State(initialValue: viewModel)
    }
    
    var body: some View {
        OrderListView(viewModel: viewModel)
    }
}

#Preview {
    ContentView(viewModel: AppFactory.makePreviewOrderListViewModel())
}
