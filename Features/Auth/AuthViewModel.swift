//
//  AuthViewModel.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import Foundation
import Observation

@MainActor
@Observable
final class AuthViewModel {
    private enum StorageKey {
        static let rememberMe = "remember_me"
    }

    var username = "demo"
    var password = "123456"
    var rememberMe = UserDefaults.standard.bool(forKey: StorageKey.rememberMe)
    var isLoading = false
    var errorMessage = ""

    private let apiService: APIServiceProtocol

    init() {
        apiService = APIService()
    }

    init(apiService: APIServiceProtocol) {
        self.apiService = apiService
    }

    var isLoginDisabled: Bool {
        isLoading || username.isEmpty || password.isEmpty
    }

    func login() async -> Bool {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            let token = try await apiService.login(
                username: username.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )
            UserDefaults.standard.set(rememberMe, forKey: StorageKey.rememberMe)
            try KeychainService.shared.saveToken(token)
            return true
        } catch let error as APIServiceError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }

        return false
    }
}
