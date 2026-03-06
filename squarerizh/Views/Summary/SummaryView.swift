//
//  SummaryView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI
import Charts

struct SummaryView: View {
    @EnvironmentObject var apiService: APIService
    @State private var summary: SummaryResponse?
    @State private var isLoading = true
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var selectedTimeframe: Timeframe = .month

    enum Timeframe: String, CaseIterable {
        case week = "week"
        case month = "month"
        case year = "year"

        var displayName: String {
            switch self {
            case .week: return "This Week"
            case .month: return "This Month"
            case .year: return "This Year"
            }
        }
    }

    private var currencyFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "IDR"
        formatter.locale = Locale(identifier: "id_ID")
        return formatter
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Picker("Timeframe", selection: $selectedTimeframe) {
                    ForEach(Timeframe.allCases, id: \.self) { timeframe in
                        Text(timeframe.displayName).tag(timeframe)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()

                if isLoading {
                    Spacer()
                    ProgressView("Loading summary...")
                    Spacer()
                } else if let summary = summary {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Total Spent Card
                            VStack(spacing: 8) {
                                Text("Total Spent")
                                    .font(.headline)
                                    .foregroundStyle(.secondary)

                                Text(verbatim: currencyFormatter.string(from: NSNumber(value: summary.totalSpent)) ?? String(format: "Rp %.0f", summary.totalSpent))
                                    .font(.largeTitle)
                                    .fontWeight(.bold)
                                    .foregroundStyle(.primary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.systemBackground))
                            .cornerRadius(12)
                            .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)

                            if !summary.byCategory.isEmpty {
                                CategoryChartView(data: summary.byCategory)
                            }

                            if !summary.byPerson.isEmpty {
                                PersonChartView(data: summary.byPerson)
                            }

                            if !summary.byMonth.isEmpty {
                                MonthlyTrendView(data: summary.byMonth)
                            }
                        }
                        .padding()
                    }
                } else {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "chart.bar")
                            .font(.system(size: 50))
                            .foregroundStyle(.secondary)
                        Text("No data available")
                            .font(.title2)
                            .fontWeight(.medium)
                    }
                    Spacer()
                }
            }
            .navigationTitle("Summary")
            .refreshable {
                await loadSummary()
            }
            .task {
                await loadSummary()
            }
            .onChange(of: selectedTimeframe) { _, _ in
                Task {
                    await loadSummary()
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func loadSummary() async {
        await MainActor.run {
            isLoading = true
        }

        do {
            let fetchedSummary = try await apiService.getSummary()
            await MainActor.run {
                summary = fetchedSummary
                isLoading = false
            }
        } catch {
            await MainActor.run {
                errorMessage = "Failed to load summary: \(error.localizedDescription)"
                showError = true
                isLoading = false
            }
        }
    }
}

struct CategoryChartView: View {
    let data: [CategorySummary]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("By Category")
                .font(.headline)

            Chart(data) { item in
                BarMark(
                    x: .value("Amount", item.total),
                    y: .value("Category", item.category)
                )
                .foregroundStyle(.blue)
            }
            .frame(height: CGFloat(max(data.count, 1)) * 40)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

struct PersonChartView: View {
    let data: [PersonSummary]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("By Person")
                .font(.headline)

            Chart(data) { item in
                SectorMark(
                    angle: .value("Amount", item.totalPaid),
                    innerRadius: .ratio(0.5),
                    angularInset: 1.5
                )
                .cornerRadius(5)
                .foregroundStyle(by: .value("Person", item.userName))
            }
            .frame(height: 200)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

struct MonthlyTrendView: View {
    let data: [MonthSummary]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Monthly Trend")
                .font(.headline)

            Chart(data) { item in
                LineMark(
                    x: .value("Month", item.month),
                    y: .value("Amount", item.total)
                )
                .foregroundStyle(.blue)
                .interpolationMethod(.catmullRom)
            }
            .frame(height: 150)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

#Preview {
    SummaryView()
        .environmentObject(APIService.shared)
}
