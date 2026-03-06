//
//  Bill.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import Foundation

struct Bill: Codable, Identifiable {
    let id: String
    let userId: String
    let paidBy: String
    let merchant: String?
    let billDate: String?
    let totalAmount: Double
    let currency: String
    let category: BillCategory
    let isTreat: Bool
    let imagePath: String?
    let ocrRaw: String?
    let notes: String?
    let items: [BillItem]?
    let createdAt: String
    let updatedAt: String

    private enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case paidBy = "paid_by"
        case merchant
        case billDate = "bill_date"
        case totalAmount = "total_amount"
        case currency, category
        case isTreat = "is_treat"
        case imagePath = "image_path"
        case ocrRaw = "ocr_raw"
        case notes, items
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct BillItem: Codable, Identifiable {
    let id: String
    let billId: String?
    let name: String
    let quantity: Double
    let unitPrice: Double
    let totalPrice: Double
    let category: String?
    let sortOrder: Int
    let assignments: [ItemAssignment]?

    private enum CodingKeys: String, CodingKey {
        case id
        case billId = "bill_id"
        case name, quantity
        case unitPrice = "unit_price"
        case totalPrice = "total_price"
        case category
        case sortOrder = "sort_order"
        case assignments
    }
}

struct ItemAssignment: Codable, Identifiable {
    let id: String
    let itemId: String?
    let userId: String
    let share: Double

    private enum CodingKeys: String, CodingKey {
        case id
        case itemId = "item_id"
        case userId = "user_id"
        case share
    }
}

enum BillCategory: String, Codable, CaseIterable {
    case food = "food"
    case groceries = "groceries"
    case transport = "transport"
    case entertainment = "entertainment"
    case utilities = "utilities"
    case health = "health"
    case shopping = "shopping"
    case other = "other"

    var displayName: String {
        switch self {
        case .food: return "Food"
        case .groceries: return "Groceries"
        case .transport: return "Transport"
        case .entertainment: return "Entertainment"
        case .utilities: return "Utilities"
        case .health: return "Health"
        case .shopping: return "Shopping"
        case .other: return "Other"
        }
    }

    var iconName: String {
        switch self {
        case .food: return "fork.knife"
        case .groceries: return "cart"
        case .transport: return "car"
        case .entertainment: return "theatermasks"
        case .utilities: return "bolt"
        case .health: return "cross"
        case .shopping: return "bag"
        case .other: return "ellipsis.circle"
        }
    }
}
