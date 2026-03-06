//
//  DashboardView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var apiService: APIService
    @State private var bills: [Bill] = []
    @State private var balance: BalanceResponse?
    @State private var isLoading = true
    @State private var showAddBill = false
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var pendingUploads: [PendingUpload] = []

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Balance Card
                if let balance = balance {
                    BalanceCardView(balance: balance)
                        .padding()
                }

                // Bills List
                if isLoading {
                    Spacer()
                    ProgressView("Loading bills...")
                    Spacer()
                } else if bills.isEmpty && pendingUploads.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "receipt")
                            .font(.system(size: 50))
                            .foregroundStyle(.secondary)
                        Text("No bills yet")
                            .font(.title2)
                            .fontWeight(.medium)
                        Text("Tap the + button to add your first bill")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    Spacer()
                } else {
                    List {
                        ForEach(pendingUploads) { pending in
                            PendingBillRowView(
                                pending: pending,
                                onRetry: { retryUpload(id: pending.id) },
                                onDismiss: { dismissPendingUpload(id: pending.id) }
                            )
                        }

                        ForEach(bills) { bill in
                            NavigationLink(destination: BillDetailView(bill: bill)) {
                                BillRowView(bill: bill)
                            }
                        }
                        .onDelete(perform: deleteBills)
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Bills")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showAddBill = true }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .refreshable {
                await loadData()
            }
            .sheet(isPresented: $showAddBill) {
                AddBillView { pending in
                    pendingUploads.append(pending)
                    startUpload(for: pending.id)
                }
                .environmentObject(apiService)
            }
            .task {
                await loadData()
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func loadData() async {
        await MainActor.run { isLoading = true }

        async let billsTask: Void = loadBills()
        async let balanceTask: Void = loadBalance()

        await billsTask
        await balanceTask

        await MainActor.run { isLoading = false }
    }

    private func loadBills() async {
        do {
            let fetchedBills = try await apiService.getBills(limit: 50)
            await MainActor.run {
                bills = fetchedBills
            }
        } catch is CancellationError {
            // Task cancelled (e.g. tab switch) — ignore
        } catch let error as URLError where error.code == .cancelled {
            // URLSession request cancelled — ignore
        } catch {
            await MainActor.run {
                errorMessage = "Failed to load bills: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    private func loadBalance() async {
        do {
            let fetchedBalance = try await apiService.getBalance()
            await MainActor.run {
                balance = fetchedBalance
            }
        } catch is CancellationError {
            // ignore
        } catch let error as URLError where error.code == .cancelled {
            // ignore
        } catch {
            print("Failed to load balance: \(error.localizedDescription)")
        }
    }

    private func deleteBills(offsets: IndexSet) {
        for index in offsets {
            let bill = bills[index]
            Task {
                do {
                    try await apiService.deleteBill(id: bill.id)
                    bills.remove(at: index)
                } catch {
                    await MainActor.run {
                        errorMessage = "Failed to delete bill: \(error.localizedDescription)"
                        showError = true
                    }
                }
            }
        }
    }

    // MARK: - Background Upload

    private func startUpload(for id: UUID) {
        Task {
            guard let index = pendingUploads.firstIndex(where: { $0.id == id }) else { return }
            let pending = pendingUploads[index]

            do {
                let bill = try await apiService.createBill(
                    imageData: pending.imageData,
                    paidBy: pending.paidBy,
                    isTreat: pending.isTreat
                )
                await MainActor.run {
                    pendingUploads.removeAll { $0.id == id }
                    bills.insert(bill, at: 0)
                }
            } catch {
                await MainActor.run {
                    if let idx = pendingUploads.firstIndex(where: { $0.id == id }) {
                        pendingUploads[idx].status = .failed
                        pendingUploads[idx].errorMessage = error.localizedDescription
                    }
                }
            }
        }
    }

    private func retryUpload(id: UUID) {
        if let index = pendingUploads.firstIndex(where: { $0.id == id }) {
            pendingUploads[index].status = .uploading
            pendingUploads[index].errorMessage = nil
        }
        startUpload(for: id)
    }

    private func dismissPendingUpload(id: UUID) {
        pendingUploads.removeAll { $0.id == id }
    }
}

struct BalanceCardView: View {
    let balance: BalanceResponse

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "scale.3d")
                    .foregroundStyle(.blue)
                Text("Balance")
                    .font(.headline)
                Spacer()
            }

            if let settlement = balance.settlement {
                HStack {
                    Text(settlement.from)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("owes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(settlement.to)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Text("Rp \(settlement.amount, specifier: "%.0f")")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundStyle(settlement.amount > 0 ? .green : .red)
            } else {
                Text("You're even!")
                    .font(.title2)
                    .fontWeight(.medium)
                    .foregroundStyle(.green)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }
}

struct BillRowView: View {
    let bill: Bill
    @EnvironmentObject var apiService: APIService

    private var paidByName: String {
        if bill.paidBy == apiService.currentUser?.id {
            return apiService.currentUser?.name ?? "Me"
        }
        if let partner = apiService.partnerConnection?.partner, bill.paidBy == partner.id {
            return partner.name
        }
        return bill.paidBy
    }

    var body: some View {
        HStack(spacing: 12) {
            // Category Icon
            Image(systemName: bill.category.iconName)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(bill.merchant ?? "Unknown Merchant")
                        .font(.headline)
                    Spacer()
                    if bill.isTreat {
                        Image(systemName: "gift")
                            .foregroundStyle(.orange)
                            .font(.caption)
                    }
                }

                Text(bill.billDate ?? "No date")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(bill.category.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.1))
                    .foregroundStyle(.blue)
                    .cornerRadius(4)
            }

            Spacer()

            VStack(alignment: .trailing) {
                Text("Rp \(bill.totalAmount, specifier: "%.0f")")
                    .font(.headline)
                    .fontWeight(.semibold)

                Text("Paid by: \(paidByName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct PendingBillRowView: View {
    let pending: PendingUpload
    let onRetry: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(uiImage: pending.thumbnail)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 40, height: 40)
                .cornerRadius(6)
                .clipped()

            switch pending.status {
            case .uploading:
                VStack(alignment: .leading, spacing: 4) {
                    Text("Processing receipt...")
                        .font(.headline)
                    Text("Uploading and scanning")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                ProgressView()

            case .failed:
                VStack(alignment: .leading, spacing: 4) {
                    Text("Upload failed")
                        .font(.headline)
                        .foregroundStyle(.red)
                    Text(pending.errorMessage ?? "Unknown error")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Button(action: onRetry) {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(.blue)
                }
                .buttonStyle(BorderlessButtonStyle())

                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(BorderlessButtonStyle())
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    DashboardView()
        .environmentObject(APIService.shared)
}
