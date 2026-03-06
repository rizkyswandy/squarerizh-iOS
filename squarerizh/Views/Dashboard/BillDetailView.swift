//
//  BillDetailView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI

struct BillDetailView: View {
    @EnvironmentObject var apiService: APIService
    @State private var bill: Bill
    @State private var isLoading = false
    @State private var isEditing = false
    @State private var errorMessage = ""
    @State private var showError = false

    // Edit state
    @State private var editMerchant: String
    @State private var editNotes: String
    @State private var editCategory: BillCategory
    @State private var editIsTreat: Bool

    init(bill: Bill) {
        self._bill = State(initialValue: bill)
        self._editMerchant = State(initialValue: bill.merchant ?? "")
        self._editNotes = State(initialValue: bill.notes ?? "")
        self._editCategory = State(initialValue: bill.category)
        self._editIsTreat = State(initialValue: bill.isTreat)
    }

    private var paidByName: String {
        if bill.paidBy == apiService.currentUser?.id {
            return apiService.currentUser?.name ?? "Me"
        }
        if let partner = apiService.partnerConnection?.partner, bill.paidBy == partner.id {
            return partner.name
        }
        return bill.paidBy
    }

    private var currencyFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = bill.currency
        formatter.locale = Locale(identifier: "id_ID")
        return formatter
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: bill.category.iconName)
                            .font(.title)
                            .foregroundStyle(.blue)

                        VStack(alignment: .leading) {
                            if isEditing {
                                TextField("Merchant", text: $editMerchant)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                            } else {
                                Text(bill.merchant ?? "Unknown Merchant")
                                    .font(.title2)
                                    .fontWeight(.bold)
                            }

                            Text(bill.billDate ?? "No date")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        VStack(alignment: .trailing) {
                            Text(verbatim: currencyFormatter.string(from: NSNumber(value: bill.totalAmount)) ?? String(format: "Rp %.0f", bill.totalAmount))
                                .font(.title2)
                                .fontWeight(.bold)

                            if bill.isTreat {
                                HStack {
                                    Image(systemName: "gift")
                                    Text("Treat")
                                }
                                .font(.caption)
                                .foregroundStyle(.orange)
                            }
                        }
                    }

                    Divider()

                    HStack {
                        Text("Paid by: \(paidByName)")
                            .font(.subheadline)

                        Spacer()

                        if isEditing {
                            Picker("Category", selection: $editCategory) {
                                ForEach(BillCategory.allCases, id: \.self) { category in
                                    HStack {
                                        Image(systemName: category.iconName)
                                        Text(category.displayName)
                                    }
                                    .tag(category)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                        } else {
                            Text(bill.category.displayName)
                                .font(.subheadline)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.1))
                                .foregroundStyle(.blue)
                                .cornerRadius(6)
                        }
                    }

                    if isEditing {
                        Toggle("This is a treat", isOn: $editIsTreat)
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)

                // Items Section
                if let items = bill.items, !items.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Items")
                            .font(.headline)

                        ForEach(items) { item in
                            BillItemRow(item: item, billId: bill.id)
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                }

                // Notes Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Notes")
                        .font(.headline)

                    if isEditing {
                        TextField("Add notes...", text: $editNotes, axis: .vertical)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .lineLimit(3...6)
                    } else if let notes = bill.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.body)
                    } else {
                        Text("No notes")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)

                // Raw OCR Data (for debugging)
                if let ocrRaw = bill.ocrRaw, !ocrRaw.isEmpty {
                    DisclosureGroup("Raw OCR Data") {
                        ScrollView {
                            Text(ocrRaw)
                                .font(.caption)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: 200)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                }
            }
            .padding()
        }
        .navigationTitle("Bill Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if isEditing {
                    HStack {
                        Button("Cancel") {
                            cancelEditing()
                        }

                        Button("Save") {
                            saveChanges()
                        }
                        .disabled(isLoading)
                    }
                } else {
                    Button("Edit") {
                        isEditing = true
                    }
                }
            }
        }
        .task {
            await refreshBill()
        }
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }

    private func refreshBill() async {
        do {
            let updatedBill = try await apiService.getBill(id: bill.id)
            await MainActor.run {
                bill = updatedBill
            }
        } catch {
            await MainActor.run {
                errorMessage = "Failed to refresh bill: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    private func cancelEditing() {
        editMerchant = bill.merchant ?? ""
        editNotes = bill.notes ?? ""
        editCategory = bill.category
        editIsTreat = bill.isTreat
        isEditing = false
    }

    private func saveChanges() {
        let updateRequest = UpdateBillRequest(
            merchant: editMerchant.isEmpty ? nil : editMerchant,
            billDate: nil,
            totalAmount: nil,
            category: editCategory,
            isTreat: editIsTreat,
            notes: editNotes.isEmpty ? nil : editNotes,
            items: nil
        )

        Task {
            await MainActor.run {
                isLoading = true
            }

            do {
                let updatedBill = try await apiService.updateBill(id: bill.id, update: updateRequest)
                await MainActor.run {
                    bill = updatedBill
                    isEditing = false
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to save changes: \(error.localizedDescription)"
                    showError = true
                    isLoading = false
                }
            }
        }
    }
}

struct BillItemRow: View {
    let item: BillItem
    let billId: String
    @EnvironmentObject var apiService: APIService
    @State private var isAssigning = false
    @State private var assignments: [ItemAssignment]

    init(item: BillItem, billId: String) {
        self.item = item
        self.billId = billId
        self._assignments = State(initialValue: item.assignments ?? [])
    }

    private var currentUserName: String {
        apiService.currentUser?.name ?? "Me"
    }

    private var currentUserId: String {
        apiService.currentUser?.id ?? ""
    }

    private var partnerName: String? {
        guard apiService.partnerConnection?.status == .connected,
              let partner = apiService.partnerConnection?.partner else {
            return nil
        }
        return partner.name
    }

    private var partnerId: String? {
        apiService.partnerConnection?.partner?.id
    }

    private var currencyFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "IDR"
        formatter.locale = Locale(identifier: "id_ID")
        return formatter
    }

    private var isAssignedToMe: Bool {
        assignments.contains { $0.userId == currentUserId }
    }

    private var isAssignedToPartner: Bool {
        guard let partnerId = partnerId else { return false }
        return assignments.contains { $0.userId == partnerId }
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name)
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Text(verbatim: String(format: "%.1f", item.quantity) + " × " + (currencyFormatter.string(from: NSNumber(value: item.unitPrice)) ?? String(format: "Rp %.0f", item.unitPrice)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(verbatim: currencyFormatter.string(from: NSNumber(value: item.totalPrice)) ?? String(format: "Rp %.0f", item.totalPrice))
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }

            // Inline assignment buttons
            HStack(spacing: 8) {
                Button(action: {
                    assignToUser(userId: currentUserId)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: isAssignedToMe ? "checkmark.circle.fill" : "circle")
                            .font(.caption)
                        Text(currentUserName)
                            .font(.caption)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(isAssignedToMe ? Color.blue.opacity(0.15) : Color(.systemGray5))
                    .foregroundStyle(isAssignedToMe ? .blue : .primary)
                    .cornerRadius(6)
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(isAssigning || isAssignedToMe)

                if let partnerName = partnerName, let partnerId = partnerId {
                    Button(action: {
                        assignToUser(userId: partnerId)
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: isAssignedToPartner ? "checkmark.circle.fill" : "circle")
                                .font(.caption)
                            Text(partnerName)
                                .font(.caption)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(isAssignedToPartner ? Color.pink.opacity(0.15) : Color(.systemGray5))
                        .foregroundStyle(isAssignedToPartner ? .pink : .primary)
                        .cornerRadius(6)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(isAssigning || isAssignedToPartner)
                }

                Spacer()

                if isAssigning {
                    ProgressView()
                        .scaleEffect(0.7)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }

    private func assignToUser(userId: String) {
        Task {
            await MainActor.run { isAssigning = true }
            do {
                let assignment = try await apiService.assignItem(
                    billId: billId,
                    itemId: item.id,
                    userId: userId,
                    share: 1.0
                )
                await MainActor.run {
                    assignments.removeAll { $0.userId == userId }
                    assignments.append(assignment)
                }
            } catch {
                print("Failed to assign item: \(error.localizedDescription)")
            }
            await MainActor.run { isAssigning = false }
        }
    }
}

#Preview {
    NavigationView {
        BillDetailView(bill: Bill(
            id: "1",
            userId: "user1",
            paidBy: "John",
            merchant: "Supermarket ABC",
            billDate: "2026-03-05",
            totalAmount: 150000,
            currency: "IDR",
            category: .groceries,
            isTreat: false,
            imagePath: nil,
            ocrRaw: nil,
            notes: "Weekly groceries",
            items: [],
            createdAt: "2026-03-05 06:00:00",
            updatedAt: "2026-03-05 06:00:00"
        ))
    }
    .environmentObject(APIService.shared)
}
