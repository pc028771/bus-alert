import SwiftUI
import BusAlertKit

/// Route search view for finding bus routes.
struct RouteSearchView: View {
    @ObservedObject var viewModel: RouteSearchViewModel
    var onRouteSelected: (Route) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // City picker
            Picker("城市", selection: $viewModel.selectedCity) {
                ForEach(City.allCases, id: \.self) { city in
                    Text(city.displayName).tag(city)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            // Route list
            List {
                if viewModel.isSearching {
                    HStack {
                        ProgressView()
                        Text("搜尋中...")
                            .foregroundStyle(.secondary)
                    }
                } else if viewModel.routes.isEmpty && !viewModel.searchText.isEmpty {
                    ContentUnavailableView(
                        "找不到路線",
                        systemImage: "bus",
                        description: Text("請嘗試其他關鍵字或城市")
                    )
                } else {
                    ForEach(viewModel.routes) { route in
                        RouteRow(route: route)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                onRouteSelected(route)
                            }
                    }
                }
            }
            .listStyle(.plain)
        }
        .searchable(text: $viewModel.searchText, prompt: "搜尋路線編號或名稱")
        .navigationTitle("搜尋路線")
        .alert("錯誤", isPresented: .constant(viewModel.error != nil)) {
            Button("確定") { }
        } message: {
            if let error = viewModel.error {
                Text(error)
            }
        }
    }
}

// MARK: - Route Row

private struct RouteRow: View {
    let route: Route

    var body: some View {
        HStack {
            Text(route.routeNumber)
                .font(.headline)
                .foregroundStyle(.primary)
                .frame(minWidth: 60, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text(route.routeName)
                    .font(.subheadline)
                Text("\(route.departureStop) → \(route.destinationStop)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(route.routeNumber) 路線，\(route.departureStop) 到 \(route.destinationStop)")
    }
}
