//
//  User.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import Foundation

struct User: Codable, Identifiable {
    let id: String
    let email: String
    let name: String
    let createdAt: String?
    let updatedAt: String?

    private enum CodingKeys: String, CodingKey {
        case id, email, name
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct AuthRequest: Codable {
    let email: String
    let password: String
    let name: String?
}

struct LoginRequest: Codable {
    let email: String
    let password: String
}

struct AuthResponse: Codable {
    let token: String
    let user: User
}

// MARK: - Partner Models

enum PartnerStatus: String, Codable {
    case none
    case pendingSent = "pending_sent"
    case pendingReceived = "pending_received"
    case connected
}

struct PartnerUser: Codable, Identifiable {
    let id: String
    let email: String
    let name: String
}

struct PendingRequest: Codable, Identifiable {
    let id: String
    let toEmail: String?
    let fromUser: PartnerUser?
    let createdAt: String

    private enum CodingKeys: String, CodingKey {
        case id
        case toEmail = "to_email"
        case fromUser = "from_user"
        case createdAt = "created_at"
    }
}

struct PartnerStatusResponse: Codable {
    let status: PartnerStatus
    let partner: PartnerUser?
    let request: PendingRequest?
}
