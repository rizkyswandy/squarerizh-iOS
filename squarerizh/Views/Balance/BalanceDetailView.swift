//
//  BalanceDetailView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI

struct BalanceDetailView: View {
    @EnvironmentObject var apiService: APIService
    @State private var balance: BalanceResponse?
    @State private var isLoading = true
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var showAddBill = false

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if isLoading {
                    ProgressView("Loading balance...")
                } else if let balance = balance {
                    VStack(spacing: 24) {
                        // Balance Status
                        VStack(spacing: 12) {
                            Image(systemName: "scale.3d")
                                .font(.system(size: 60))
                                .foregroundStyle(.blue)

                            if let settlement = balance.settlement {
                                VStack(spacing: 8) {
                                    Text("\(settlement.from) owes \(settlement.to)")
                                        .font(.title2)
                                        .fontWeight(.medium)

                                    Text("Rp \(settlement.amount, specifier: "%.0f")")
                                        .font(.largeTitle)
                                        .fontWeight(.bold)
                                        .foregroundStyle(settlement.amount > 0 ? .red : .green)
                                }
                            } else {
                                VStack(spacing: 8) {
                                    Text("You're All Even!")
                                        .font(.title)
                                        .fontWeight(.bold)
                                        .foregroundStyle(.green)

                                    Text("No outstanding balance")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(16)
                        .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)

                        // User Balances
                        if !balance.balances.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Balances")
                                    .font(.headline)

                                ForEach(balance.balances) { userBalance in
                                    HStack {
                                        Text(userBalance.userName)
                                            .font(.subheadline)

                                        Spacer()

                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text("Paid: Rp \(userBalance.totalPaid, specifier: "%.0f")")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            Text("Net: Rp \(userBalance.net, specifier: "%.0f")")
                                                .font(.subheadline)
                                                .fontWeight(.medium)
                                                .foregroundStyle(userBalance.net >= 0 ? .green : .red)
                                        }
                                    }
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(10)
                                }
                            }
                        }

                        // Quick Actions
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Quick Actions")
                                .font(.headline)

                            VStack(spacing: 8) {
                                QuickActionButton(
                                    icon: "plus.circle.fill",
                                    title: "Add New Bill",
                                    subtitle: "Split a new expense"
                                ) {
                                    showAddBill = true
                                }

                                if balance.settlement != nil {
                                    QuickActionButton(
                                        icon: "checkmark.circle.fill",
                                        title: "Mark as Settled",
                                        subtitle: "Record payment settlement",
                                        color: .green
                                    ) {
                                        // TODO: Implement settlement marking
                                    }
                                }
                            }
                        }

                        Spacer()
                    }
                    .padding()
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "scale.3d")
                            .font(.system(size: 50))
                            .foregroundStyle(.secondary)
                        Text("No balance data")
                            .font(.title2)
                            .fontWeight(.medium)
                    }
                }
            }
            .navigationTitle("Balance")
            .refreshable {
                await loadBalance()
            }
            .task {
                await loadBalance()
            }
            .sheet(isPresented: $showAddBill) {
                AddBillView { _ in
                    Task { await loadBalance() }
                }
                .environmentObject(apiService)
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func loadBalance() async {
        await MainActor.run {
            isLoading = true
        }

        do {
            let fetchedBalance = try await apiService.getBalance()
            await MainActor.run {
                balance = fetchedBalance
                isLoading = false
            }
        } catch {
            await MainActor.run {
                errorMessage = "Failed to load balance: \(error.localizedDescription)"
                showError = true
                isLoading = false
            }
        }
    }
}

#Preview {
    BalanceDetailView()
        .environmentObject(APIService.shared)
}
