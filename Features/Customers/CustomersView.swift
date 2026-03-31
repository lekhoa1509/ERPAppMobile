//
//  CustomersView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import SwiftUI

struct CustomersView: View {
    @State private var customers: [Customer] = []
    @State private var searchText = ""
    @State private var selectedStatus: CustomerFilterStatus = .all
    @State private var selectedGroup: CustomerFilterGroup = .all
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var selectedCustomer: Customer?

    private let apiService = APIService()

    private var filteredCustomers: [Customer] {
        customers.filter { customer in
            let matchesSearch = searchText.isEmpty || customer.name.localizedCaseInsensitiveContains(searchText) || customer.code.localizedCaseInsensitiveContains(searchText) || customer.contactName.localizedCaseInsensitiveContains(searchText)
            let matchesStatus = selectedStatus.matches(customer.status)
            let matchesGroup = selectedGroup.matches(customer.group)
            return matchesSearch && matchesStatus && matchesGroup
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            headerCard
            filterCard
            contentCard
        }
        .task {
            guard customers.isEmpty else { return }
            await loadCustomers()
        }
        .sheet(item: $selectedCustomer) { customer in
            CustomerDetailView(customer: customer)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Khách hàng")
                .font(.title3.bold())
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Text("Tra cứu hồ sơ khách hàng, công nợ, liên hệ phụ trách và lịch sử đơn hàng gần nhất.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(4)

            HStack(spacing: 10) {
                CustomerBadge(title: "\(customers.count) khách hàng", color: Color(red: 0.05, green: 0.41, blue: 0.61))
                CustomerBadge(title: "\(customers.filter { $0.status == .active }.count) hoạt động", color: Color(red: 0.17, green: 0.61, blue: 0.39))
                CustomerBadge(title: "\(customers.filter { $0.status == .watchlist }.count) theo dõi", color: Color(red: 0.92, green: 0.54, blue: 0.15))
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var filterCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("Tìm theo mã, tên khách hàng hoặc người liên hệ", text: $searchText)
                .textFieldStyle(.roundedBorder)

            Picker("Trạng thái", selection: $selectedStatus) {
                ForEach(CustomerFilterStatus.allCases) { status in
                    Text(status.title).tag(status)
                }
            }
            .pickerStyle(.segmented)

            Picker("Nhóm khách hàng", selection: $selectedGroup) {
                ForEach(CustomerFilterGroup.allCases) { group in
                    Text(group.title).tag(group)
                }
            }
            .pickerStyle(.menu)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color(red: 0.97, green: 0.98, blue: 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private var contentCard: some View {
        if isLoading && customers.isEmpty {
            loadingCard
        } else if !errorMessage.isEmpty && customers.isEmpty {
            errorCard
        } else {
            VStack(alignment: .leading, spacing: 14) {
                if filteredCustomers.isEmpty {
                    Text("Không tìm thấy khách hàng phù hợp với bộ lọc hiện tại.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 24)
                } else {
                    ForEach(filteredCustomers) { customer in
                        Button {
                            selectedCustomer = customer
                        } label: {
                            CustomerRow(customer: customer)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    private var loadingCard: some View {
        VStack(spacing: 14) {
            ProgressView()
            Text("Đang tải dữ liệu khách hàng...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var errorCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Không tải được danh sách khách hàng")
                .font(.headline)
                .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))

            Text(errorMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button("Tải lại") {
                Task {
                    await loadCustomers()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @MainActor
    private func loadCustomers() async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            customers = try await apiService.fetchCustomers()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct CustomerRow: View {
    let customer: Customer

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(customer.name)
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                    Text("\(customer.code) • \(customer.group.title)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(customer.status.title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(customer.status.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(customer.status.color.opacity(0.12))
                    .clipShape(Capsule())
            }

            HStack {
                MiniCustomerMetric(title: "Liên hệ", value: customer.contactName)
                MiniCustomerMetric(title: "Điện thoại", value: customer.phone)
            }

            HStack {
                MiniCustomerMetric(title: "Công nợ", value: currencyString(customer.debtAmount))
                MiniCustomerMetric(title: "Đơn gần nhất", value: customer.lastOrderDate.formatted(date: .numeric, time: .omitted))
            }
        }
        .padding(16)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func currencyString(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.numberStyle = .currency
        formatter.currencyCode = "VND"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "\(Int(value)) đ"
    }
}

private struct CustomerDetailView: View {
    let customer: Customer

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(customer.name)
                        .font(.title2.bold())
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                    Text("\(customer.code) • \(customer.group.title)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(customer.status.title)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(customer.status.color)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(customer.status.color.opacity(0.12))
                        .clipShape(Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                CustomerDetailCard(title: "Thông tin liên hệ", rows: [
                    ("Người liên hệ", customer.contactName),
                    ("Điện thoại", customer.phone),
                    ("Email", customer.email),
                    ("Địa chỉ", customer.address),
                    ("Mã số thuế", customer.taxCode)
                ])

                CustomerDetailCard(title: "Tài chính", rows: [
                    ("Công nợ hiện tại", currencyString(customer.debtAmount)),
                    ("Hạn mức tín dụng", currencyString(customer.creditLimit)),
                    ("Giá trị đơn gần nhất", currencyString(customer.lastOrderValue))
                ])

                VStack(alignment: .leading, spacing: 12) {
                    Text("Đơn hàng gần đây")
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    ForEach(customer.recentOrders) { order in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(order.orderNumber)
                                    .font(.subheadline.weight(.semibold))
                                Text(order.date.formatted(date: .numeric, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text(currencyString(order.totalAmount))
                                    .font(.subheadline.weight(.semibold))
                                Text(order.statusTitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(14)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .padding(20)
                .background(Color.white.opacity(0.94))
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Ghi chú")
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                    Text(customer.notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(Color.white.opacity(0.94))
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .padding(20)
        }
        .background(Color(red: 0.95, green: 0.97, blue: 0.99).ignoresSafeArea())
    }

    private func currencyString(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.numberStyle = .currency
        formatter.currencyCode = "VND"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "\(Int(value)) đ"
    }
}

private struct CustomerDetailCard: View {
    let title: String
    let rows: [(String, String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top) {
                    Text(row.0)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(width: 120, alignment: .leading)
                    Text(row.1)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

private struct MiniCustomerMetric: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CustomerBadge: View {
    let title: String
    let color: Color

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}

private enum CustomerFilterStatus: String, CaseIterable, Identifiable {
    case all
    case active
    case watchlist
    case inactive

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return "Tất cả"
        case .active:
            return "Active"
        case .watchlist:
            return "Theo dõi"
        case .inactive:
            return "Ngưng"
        }
    }

    func matches(_ status: CustomerStatus) -> Bool {
        switch self {
        case .all:
            return true
        case .active:
            return status == .active
        case .watchlist:
            return status == .watchlist
        case .inactive:
            return status == .inactive
        }
    }
}

private enum CustomerFilterGroup: String, CaseIterable, Identifiable {
    case all
    case vip
    case project
    case retail
    case internalPartner

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return "Tất cả nhóm"
        case .vip:
            return "VIP"
        case .project:
            return "Project"
        case .retail:
            return "Retail"
        case .internalPartner:
            return "Internal"
        }
    }

    func matches(_ group: CustomerGroup) -> Bool {
        switch self {
        case .all:
            return true
        case .vip:
            return group == .vip
        case .project:
            return group == .project
        case .retail:
            return group == .retail
        case .internalPartner:
            return group == .internalPartner
        }
    }
}

#Preview {
    CustomersView()
}
