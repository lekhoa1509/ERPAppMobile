//
//  LoginView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import SwiftUI

struct LoginView: View {
    let onLoginSuccess: () -> Void

    @State private var viewModel = AuthViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.13, blue: 0.24),
                        Color(red: 0.08, green: 0.22, blue: 0.40),
                        Color(red: 0.92, green: 0.95, blue: 0.98)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                Circle()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 220, height: 220)
                    .offset(x: 120, y: -280)

                Circle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 260, height: 260)
                    .offset(x: -150, y: -180)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        headerSection
                        loginCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 28)
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.16))
                        .frame(width: 64, height: 64)

                    Image(systemName: "building.2.crop.circle")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("ERP 1C Mobile")
                        .font(.title.bold())
                        .foregroundStyle(.white)

                    Text("Cổng truy cập doanh nghiệp")
                        .font(.subheadline)
                        .foregroundStyle(Color.white.opacity(0.78))
                }
            }

            Text("Quản lý vận hành, dữ liệu và quy trình nội bộ trên một giao diện đăng nhập bảo mật, rõ ràng và phù hợp môi trường doanh nghiệp.")
                .font(.subheadline)
                .foregroundStyle(Color.white.opacity(0.86))
                .lineSpacing(4)

            HStack(spacing: 10) {
                EnterpriseBadge(title: "Bảo mật JWT", systemImage: "checkmark.shield")
                EnterpriseBadge(title: "Kết nối 1C", systemImage: "arrow.trianglehead.2.clockwise")
            }
        }
        .padding(.top, 8)
    }

    private var loginCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Đăng nhập hệ thống")
                    .font(.title2.bold())
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Text("Sử dụng tài khoản ERP được cấp để truy cập dữ liệu doanh nghiệp.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 14) {
                InputField(
                    title: "Tài khoản",
                    placeholder: "Nhập mã nhân viên hoặc email",
                    systemImage: "person.crop.circle",
                    text: $viewModel.username
                )

                SecureInputField(
                    title: "Mật khẩu",
                    placeholder: "Nhập mật khẩu đăng nhập",
                    systemImage: "lock.circle",
                    text: $viewModel.password
                )
            }

            Button {
                viewModel.rememberMe.toggle()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: viewModel.rememberMe ? "checkmark.square.fill" : "square")
                        .foregroundStyle(Color(red: 0.06, green: 0.35, blue: 0.60))

                    Text("Ghi nhớ đăng nhập")
                        .font(.subheadline)
                        .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.34))

                    Spacer()
                }
            }
            .buttonStyle(.plain)

            if !viewModel.errorMessage.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color(red: 0.74, green: 0.18, blue: 0.16))

                    Text(viewModel.errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
                .background(Color(red: 0.99, green: 0.94, blue: 0.93))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            Button {
                Task {
                    let didLogin = await viewModel.login()
                    if didLogin {
                        onLoginSuccess()
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    if viewModel.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.headline)
                    }

                    Text(viewModel.isLoading ? "Đang xác thực..." : "Đăng nhập vào ERP")
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(
                        colors: [
                            Color(red: 0.06, green: 0.29, blue: 0.58),
                            Color(red: 0.04, green: 0.41, blue: 0.70)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .disabled(viewModel.isLoginDisabled)
            .opacity(viewModel.isLoginDisabled ? 0.65 : 1)

            Divider()

            HStack(spacing: 12) {
                Image(systemName: "lock.badge.clock")
                    .foregroundStyle(Color(red: 0.06, green: 0.35, blue: 0.60))

                Text("Phiên đăng nhập sẽ được lưu trên thiết bị để tự động vào màn hình Home ở lần mở tiếp theo.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(22)
        .background(Color.white.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Color.black.opacity(0.12), radius: 22, x: 0, y: 12)
    }
}

private struct EnterpriseBadge: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.14))
        .clipShape(Capsule())
    }
}

private struct InputField: View {
    let title: String
    let placeholder: String
    let systemImage: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.34))

            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .foregroundStyle(Color(red: 0.06, green: 0.35, blue: 0.60))

                TextField(placeholder, text: $text)
                    .autocorrectionDisabled()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 15)
            .background(Color(red: 0.96, green: 0.97, blue: 0.99))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color(red: 0.85, green: 0.89, blue: 0.94), lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

private struct SecureInputField: View {
    let title: String
    let placeholder: String
    let systemImage: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.34))

            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .foregroundStyle(Color(red: 0.06, green: 0.35, blue: 0.60))

                SecureField(placeholder, text: $text)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 15)
            .background(Color(red: 0.96, green: 0.97, blue: 0.99))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color(red: 0.85, green: 0.89, blue: 0.94), lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

#Preview {
    LoginView { }
}
