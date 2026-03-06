//
//  APIModels.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import Foundation

struct CreateBillRequest: Codable {
    let paidBy: String
    let isTreat: Bool

    private enum CodingKeys: String, CodingKey {
        case paidBy = "paid_by"
        case isTreat = "is_treat"
    }
}

struct UpdateBillRequest: Codable {
    let merchant: String?
    let billDate: Date?
    let totalAmount: Double?
    let category: BillCategory?
    let isTreat: Bool?
    let notes: String?
    let items: [BillItemUpdate]?

    private enum CodingKeys: String, CodingKey {
        case merchant
        case billDate = "bill_date"
        case totalAmount = "total_amount"
        case category
        case isTreat = "is_treat"
        case notes, items
    }
}

struct BillItemUpdate: Codable {
    let id: String?
    let name: String
    let quantity: Double
    let unitPrice: Double
    let category: String?

    private enum CodingKeys: String, CodingKey {
        case id, name, quantity
        case unitPrice = "unit_price"
        case category
    }
}

struct AssignItemRequest: Codable {
    let userId: String
    let share: Double

    private enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case share
    }
}

struct APIError: Codable, Error {
    let message: String
    let code: String?
}

// MARK: - Partner Request Bodies

struct SendPartnerRequestBody: Codable {
    let email: String
}

struct AcceptPartnerRequestBody: Codable {
    let requestId: String

    private enum CodingKeys: String, CodingKey {
        case requestId = "request_id"
    }
}

struct DeclinePartnerRequestBody: Codable {
    let requestId: String

    private enum CodingKeys: String, CodingKey {
        case requestId = "request_id"
    }
}
