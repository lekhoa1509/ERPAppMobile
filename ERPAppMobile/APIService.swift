//
//  APIService.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import Foundation

protocol APIServiceProtocol {
    func login(username: String, password: String) async throws -> String
    func fetchDashboard() async throws -> DashboardData
    func fetchReportHTML(methodName: String, from: Date, to: Date) async throws -> String
    func authorizedRequest(path: String, method: String, body: Data?) throws -> URLRequest
}

struct APIService: APIServiceProtocol {
    private let baseURL = "http://localhost:3000"

    func login(username: String, password: String) async throws -> String {
        guard let url = URL(string: "\(baseURL)/api/login") else {
            throw APIServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(LoginRequest(username: username, password: password))

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIServiceError.invalidResponse
        }

        guard 200 ... 299 ~= httpResponse.statusCode else {
            let apiError = try? JSONDecoder().decode(APIErrorResponse.self, from: data)
            throw APIServiceError.server(message: apiError?.message, statusCode: httpResponse.statusCode)
        }

        let loginResponse = try JSONDecoder().decode(LoginResponse.self, from: data)
        return loginResponse.token
    }

    func fetchDashboard() async throws -> DashboardData {
        let request = try authorizedRequest(path: "/api/dashboard")
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIServiceError.invalidResponse
        }

        guard 200 ... 299 ~= httpResponse.statusCode else {
            let apiError = try? JSONDecoder().decode(APIErrorResponse.self, from: data)
            throw APIServiceError.server(message: apiError?.message, statusCode: httpResponse.statusCode)
        }

        let dashboardResponse = try JSONDecoder().decode(DashboardResponse.self, from: data)
        return dashboardResponse.data
    }

    func fetchReportHTML(methodName: String, from: Date, to: Date) async throws -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        var components = URLComponents(string: "\(baseURL)/api/reports/\(methodName)")
        components?.queryItems = [
            URLQueryItem(name: "from", value: formatter.string(from: from)),
            URLQueryItem(name: "to", value: formatter.string(from: to))
        ]

        guard let url = components?.url else {
            throw APIServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        if let token = KeychainService.shared.readToken(), !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIServiceError.invalidResponse
        }

        guard 200 ... 299 ~= httpResponse.statusCode else {
            let apiError = try? JSONDecoder().decode(APIErrorResponse.self, from: data)
            throw APIServiceError.server(message: apiError?.message, statusCode: httpResponse.statusCode)
        }

        guard let html = String(data: data, encoding: .utf8) else {
            throw APIServiceError.invalidResponse
        }

        return html
    }

    func authorizedRequest(path: String, method: String = "GET", body: Data? = nil) throws -> URLRequest {
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw APIServiceError.invalidURL
        }

        guard let token = KeychainService.shared.readToken(), !token.isEmpty else {
            throw APIServiceError.missingToken
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        if method == "GET" {
            request.cachePolicy = .reloadIgnoringLocalCacheData
        }
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        if body != nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        return request
    }
}

struct LoginRequest: Encodable {
    let username: String
    let password: String
}

struct LoginResponse: Decodable {
    let token: String
}

struct APIErrorResponse: Decodable {
    let message: String
}

struct DashboardResponse: Decodable {
    let success: Bool
    let data: DashboardData
}

struct DashboardData: Decodable {
    let overview: DashboardOverview
    let debts: DashboardDebts
    let inventory: [DashboardInventoryItem]
    let topProducts: [DashboardTopProduct]
    let lastSync: String

    enum CodingKeys: String, CodingKey {
        case overview
        case debts
        case inventory
        case topProducts = "top_products"
        case lastSync = "last_sync"
    }
}

struct DashboardOverview: Decodable {
    let revenueRaw: Double
    let revenuePretty: String
    let orders: Int
    let newCustomers: Int
    let sevenDayAverageRaw: Double?
    let sevenDayAveragePretty: String?

    enum CodingKeys: String, CodingKey {
        case revenueRaw = "revenue_raw"
        case revenuePretty = "revenue_pretty"
        case orders
        case newCustomers = "new_customers"
        case sevenDayAverageRaw = "seven_day_average_raw"
        case sevenDayAveragePretty = "seven_day_average_pretty"
    }
}

struct DashboardDebts: Decodable {
    let customerDebt: String
    let supplierDebt: String
    let netBalance: String

    enum CodingKeys: String, CodingKey {
        case customerDebt = "customer_debt"
        case supplierDebt = "supplier_debt"
        case netBalance = "net_balance"
    }
}

struct DashboardInventoryItem: Decodable, Identifiable {
    let id = UUID()
    let label: String
    let value: Int
    let status: String

    enum CodingKeys: String, CodingKey {
        case label
        case value
        case status
    }
}

struct DashboardTopProduct: Decodable, Identifiable {
    let id = UUID()
    let name: String
    let revenue: Double?
    let revenuePretty: String?
    let quantity: Double?

    enum CodingKeys: String, CodingKey {
        case item
        case label
        case name
        case product
        case revenue
        case revenuePretty = "revenue_pretty"
        case quantity
        case qty
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name =
            (try? container.decode(String.self, forKey: .name)) ??
            (try? container.decode(String.self, forKey: .product)) ??
            (try? container.decode(String.self, forKey: .item)) ??
            (try? container.decode(String.self, forKey: .label)) ??
            "Sản phẩm"

        revenue = try? container.decode(Double.self, forKey: .revenue)
        revenuePretty = try? container.decode(String.self, forKey: .revenuePretty)
        quantity =
            (try? container.decode(Double.self, forKey: .quantity)) ??
            (try? container.decode(Double.self, forKey: .qty))
    }
}

enum APIServiceError: LocalizedError {
    case invalidURL
    case invalidResponse
    case missingToken
    case server(message: String?, statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "URL API không hợp lệ."
        case .invalidResponse:
            return "Không nhận được phản hồi hợp lệ từ server."
        case .missingToken:
            return "Không tìm thấy token đăng nhập."
        case .server(let message, let statusCode):
            return message ?? "Đăng nhập thất bại. Mã lỗi: \(statusCode)"
        }
    }
}
