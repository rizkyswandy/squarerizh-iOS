//
//  APIService.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import Foundation
import UIKit
import Combine
import os

private let logger = Logger(subsystem: "com.intanrizky.squarerizh", category: "API")

@MainActor
class APIService: ObservableObject {

    static let shared = APIService()

    private let baseURL: String = Bundle.main.infoDictionary?["APIBaseURL"] as! String
    private let session = URLSession.shared
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var partnerConnection: PartnerStatusResponse?
    private var authToken: String?

    private init() {
        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        loadAuthToken()
        logger.info("🔧 APIService initialized — baseURL: \(self.baseURL)")
    }

    // MARK: - Auth Management

    private func loadAuthToken() {
        if let token = UserDefaults.standard.string(forKey: "auth_token") {
            authToken = token
            isAuthenticated = true

            if let userData = UserDefaults.standard.data(forKey: "current_user"),
               let user = try? JSONDecoder().decode(User.self, from: userData) {
                currentUser = user
            }
        }
    }

    private func saveAuthToken(_ token: String) {
        authToken = token
        UserDefaults.standard.set(token, forKey: "auth_token")
        isAuthenticated = true
    }

    private func saveCurrentUser(_ user: User) {
        currentUser = user
        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: "current_user")
        }
    }

    func logout() {
        authToken = nil
        currentUser = nil
        partnerConnection = nil
        UserDefaults.standard.removeObject(forKey: "auth_token")
        UserDefaults.standard.removeObject(forKey: "current_user")
        isAuthenticated = false
    }

    // MARK: - Network Request Helper

    private func createRequest(for endpoint: String, method: String = "GET") -> URLRequest {
        let urlString = "\(self.baseURL.trimmingCharacters(in: .whitespacesAndNewlines))\(endpoint.trimmingCharacters(in: .whitespacesAndNewlines))"
        logger.debug("Performing request to \(urlString)")
        guard let url = URL(string: urlString) else {
            fatalError("Invalid URL: '\(urlString)' — check API_BASE_URL in build settings for extra spaces or invalid characters")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let token = authToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        return request
    }

    private func performRequest<T: Codable>(_ request: URLRequest, responseType: T.Type) async throws -> T {
        let method = request.httpMethod ?? "GET"
        let url = request.url?.absoluteString ?? "unknown"
        logger.info("➡️ \(method) \(url)")

        if let body = request.httpBody, let bodyString = String(data: body, encoding: .utf8) {
            logger.debug(" Body: \(bodyString)")
        }

        let startTime = CFAbsoluteTimeGetCurrent()
        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch {
            logger.error(" \(method) \(url) — Network error: \(error.localizedDescription)")
            throw error
        }

        let elapsed = String(format: "%.0fms", (CFAbsoluteTimeGetCurrent() - startTime) * 1000)

        guard let httpResponse = response as? HTTPURLResponse else {
            logger.error(" \(method) \(url) — Invalid response (not HTTP)")
            throw APIServiceError.invalidResponse
        }

        let status = httpResponse.statusCode
        if status >= 400 {
            let responseBody = String(data: data, encoding: .utf8) ?? "<binary>"
            logger.error(" \(method) \(url) — \(status) (\(elapsed))\n\(responseBody)")
            if let apiError = try? decoder.decode(APIError.self, from: data) {
                throw APIServiceError.serverError(apiError.message)
            } else {
                throw APIServiceError.httpError(status)
            }
        }

        logger.info(" \(method) \(url) — \(status) (\(elapsed), \(data.count) bytes)")
        logger.debug(" Response: \(String(data: data, encoding: .utf8) ?? "<binary>")")

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            logger.error(" Decode \(String(describing: T.self)) failed: \(error.localizedDescription)\n\(String(data: data, encoding: .utf8) ?? "<binary>")")
            throw error
        }
    }

    // MARK: - Auth API

    func register(email: String, password: String, name: String) async throws -> AuthResponse {
        var request = createRequest(for: "/auth/register", method: "POST")
        let authRequest = AuthRequest(email: email, password: password, name: name)
        request.httpBody = try encoder.encode(authRequest)

        let response: AuthResponse = try await performRequest(request, responseType: AuthResponse.self)
        saveAuthToken(response.token)
        saveCurrentUser(response.user)
        return response
    }

    func login(email: String, password: String) async throws -> AuthResponse {
        var request = createRequest(for: "/auth/login", method: "POST")
        let loginRequest = LoginRequest(email: email, password: password)
        request.httpBody = try encoder.encode(loginRequest)

        let response: AuthResponse = try await performRequest(request, responseType: AuthResponse.self)
        saveAuthToken(response.token)
        saveCurrentUser(response.user)
        return response
    }

    // MARK: - Bills API

    func createBill(image: UIImage, paidBy: String, isTreat: Bool) async throws -> Bill {
        let resizedImage = Self.resizeImage(image, maxDimension: 1280)
        let maxBytes = 1_500_000
        var quality: CGFloat = 0.7
        var imageData = resizedImage.jpegData(compressionQuality: quality)
        while let data = imageData, data.count > maxBytes, quality > 0.1 {
            quality -= 0.1
            imageData = resizedImage.jpegData(compressionQuality: quality)
        }
        guard let finalData = imageData else {
            throw APIServiceError.serverError("Failed to convert image to JPEG")
        }
        return try await createBill(imageData: finalData, paidBy: paidBy, isTreat: isTreat)
    }

    func createBill(imageData: Data, paidBy: String, isTreat: Bool) async throws -> Bill {
        logger.info("📸 Creating bill — paidBy: \(paidBy), isTreat: \(isTreat), size: \(imageData.count / 1024)KB")
        let trimmedBase = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: "\(trimmedBase)/bills") else {
            fatalError("Invalid URL: '\(trimmedBase)/bills' — check API_BASE_URL in build settings")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 120

        if let token = authToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()

        // Add image
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"image\"; filename=\"receipt.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n".data(using: .utf8)!)

        // Add paid_by
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"paid_by\"\r\n\r\n".data(using: .utf8)!)
        body.append(paidBy.data(using: .utf8)!)
        body.append("\r\n".data(using: .utf8)!)

        // Add is_treat
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"is_treat\"\r\n\r\n".data(using: .utf8)!)
        body.append(String(isTreat).data(using: .utf8)!)
        body.append("\r\n".data(using: .utf8)!)

        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        return try await performRequest(request, responseType: Bill.self)
    }

    func getBills(dateFrom: Date? = nil, dateTo: Date? = nil, category: BillCategory? = nil, paidBy: String? = nil, isTreat: Bool? = nil, page: Int = 1, limit: Int = 20) async throws -> [Bill] {
        let trimmedBase = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        var components = URLComponents(string: "\(trimmedBase)/bills")!
        var queryItems: [URLQueryItem] = []

        if let dateFrom = dateFrom {
            queryItems.append(URLQueryItem(name: "date_from", value: ISO8601DateFormatter().string(from: dateFrom)))
        }
        if let dateTo = dateTo {
            queryItems.append(URLQueryItem(name: "date_to", value: ISO8601DateFormatter().string(from: dateTo)))
        }
        if let category = category {
            queryItems.append(URLQueryItem(name: "category", value: category.rawValue))
        }
        if let paidBy = paidBy {
            queryItems.append(URLQueryItem(name: "paid_by", value: paidBy))
        }
        if let isTreat = isTreat {
            queryItems.append(URLQueryItem(name: "is_treat", value: String(isTreat)))
        }
        queryItems.append(URLQueryItem(name: "page", value: String(page)))
        queryItems.append(URLQueryItem(name: "limit", value: String(limit)))

        components.queryItems = queryItems

        let request = URLRequest(url: components.url!)
        var requestWithAuth = request
        if let token = authToken {
            requestWithAuth.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        return try await performRequest(requestWithAuth, responseType: [Bill].self)
    }

    func getBill(id: String) async throws -> Bill {
        let request = createRequest(for: "/bills/\(id)")
        return try await performRequest(request, responseType: Bill.self)
    }

    func updateBill(id: String, update: UpdateBillRequest) async throws -> Bill {
        var request = createRequest(for: "/bills/\(id)", method: "PUT")
        request.httpBody = try encoder.encode(update)
        return try await performRequest(request, responseType: Bill.self)
    }

    func deleteBill(id: String) async throws {
        let request = createRequest(for: "/bills/\(id)", method: "DELETE")
        let _: EmptyResponse = try await performRequest(request, responseType: EmptyResponse.self)
    }

    @discardableResult
    func assignItem(billId: String, itemId: String, userId: String, share: Double = 1.0) async throws -> ItemAssignment {
        var request = createRequest(for: "/bills/\(billId)/items/\(itemId)/assign", method: "POST")
        let assignRequest = AssignItemRequest(userId: userId, share: share)
        request.httpBody = try encoder.encode(assignRequest)
        return try await performRequest(request, responseType: ItemAssignment.self)
    }

    // MARK: - Balance API

    func getBalance() async throws -> BalanceResponse {
        let request = createRequest(for: "/balance")
        return try await performRequest(request, responseType: BalanceResponse.self)
    }

    func getSummary() async throws -> SummaryResponse {
        let request = createRequest(for: "/summary")
        return try await performRequest(request, responseType: SummaryResponse.self)
    }

    // MARK: - Partner API

    func getPartnerStatus() async throws {
        let request = createRequest(for: "/partner")
        let response = try await performRequest(request, responseType: PartnerStatusResponse.self)
        self.partnerConnection = response
    }

    func sendPartnerRequest(email: String) async throws {
        var request = createRequest(for: "/partner/request", method: "POST")
        request.httpBody = try encoder.encode(SendPartnerRequestBody(email: email))
        let _: EmptyResponse = try await performRequest(request, responseType: EmptyResponse.self)
        try await getPartnerStatus()
    }

    func acceptPartnerRequest(requestId: String) async throws {
        var request = createRequest(for: "/partner/accept", method: "POST")
        request.httpBody = try encoder.encode(AcceptPartnerRequestBody(requestId: requestId))
        let _: EmptyResponse = try await performRequest(request, responseType: EmptyResponse.self)
        try await getPartnerStatus()
    }

    func declinePartnerRequest(requestId: String) async throws {
        var request = createRequest(for: "/partner/decline", method: "POST")
        request.httpBody = try encoder.encode(DeclinePartnerRequestBody(requestId: requestId))
        let _: EmptyResponse = try await performRequest(request, responseType: EmptyResponse.self)
        try await getPartnerStatus()
    }

    func cancelPartnerRequest() async throws {
        let request = createRequest(for: "/partner/request", method: "DELETE")
        let _: EmptyResponse = try await performRequest(request, responseType: EmptyResponse.self)
        try await getPartnerStatus()
    }

    func disconnectPartner() async throws {
        let request = createRequest(for: "/partner", method: "DELETE")
        let _: EmptyResponse = try await performRequest(request, responseType: EmptyResponse.self)
        try await getPartnerStatus()
    }

    // MARK: - Helpers

    private static func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        guard size.width > maxDimension || size.height > maxDimension else { return image }

        let scale: CGFloat
        if size.width > size.height {
            scale = maxDimension / size.width
        } else {
            scale = maxDimension / size.height
        }

        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

// MARK: - Supporting Types

struct EmptyResponse: Codable {}

enum APIServiceError: Error, LocalizedError {
    case invalidResponse
    case httpError(Int)
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid response from server"
        case .httpError(let code):
            return "HTTP error: \(code)"
        case .serverError(let message):
            return message
        }
    }
}
