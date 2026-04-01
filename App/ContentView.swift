//
//  ContentView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import SwiftUI

struct ContentView: View {
    @AppStorage("remember_me") private var rememberMe = false
    @State private var isAuthenticated = false

    var body: some View {
        Group {
            if isAuthenticated {
                HomeView {
                    isAuthenticated = false
                }
            } else {
                LoginView {
                    isAuthenticated = true
                }
            }
        }
        .task {
            syncAuthenticationState()
        }
    }

    private func syncAuthenticationState() {
        guard rememberMe else {
            KeychainService.shared.deleteToken()
            UserDefaults.standard.set(AppRole.warehouseStaff.rawValue, forKey: "current_role")
            isAuthenticated = false
            return
        }

        isAuthenticated = KeychainService.shared.readToken() != nil
    }
}

#Preview {
    ContentView()
}
