//
//  Balance.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import Foundation

struct BalanceResponse: Codable {
    let balances: [UserBalance]
    let settlement: Settlement?
}

struct UserBalance: Codable, Identifiable {
    let userId: String
    let userName: String
    let totalPaid: Double
    let totalOwed: Double
    let net: Double

    var id: String { userId }

    private enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case userName = "user_name"
        case totalPaid = "total_paid"
        case totalOwed = "total_owed"
        case net
    }
}

struct Settlement: Codable {
    let from: String
    let to: String
    let amount: Double
}

struct SummaryResponse: Codable {
    let totalSpent: Double
    let byCategory: [CategorySummary]
    let byPerson: [PersonSummary]
    let byMonth: [MonthSummary]

    private enum CodingKeys: String, CodingKey {
        case totalSpent = "total_spent"
        case byCategory = "by_category"
        case byPerson = "by_person"
        case byMonth = "by_month"
    }
}

struct CategorySummary: Codable, Identifiable {
    let category: String
    let total: Double
    let count: Int

    var id: String { category }
}

struct PersonSummary: Codable, Identifiable {
    let userId: String
    let userName: String
    let totalPaid: Double
    let billCount: Int

    var id: String { userId }

    private enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case userName = "user_name"
        case totalPaid = "total_paid"
        case billCount = "bill_count"
    }
}

struct MonthSummary: Codable, Identifiable {
    let month: String
    let total: Double
    let count: Int

    var id: String { month }
}
