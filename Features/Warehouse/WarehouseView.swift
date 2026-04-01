//
//  WarehouseView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import SwiftUI

struct WarehouseView: View {
    @State private var transactions: [WarehouseTransaction] = []
    @State private var selectedType: WarehouseTransactionFilter = .all
    @State private var isLoading = false
    @State private var errorMessage = ""

    private let apiService = APIService()

    private var filteredTransactions: [WarehouseTransaction] {
        transactions.filter { selectedType.matches($0.type) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            headerCard
            filterCard
            contentCard
        }
        .task {
            guard transactions.isEmpty else { return }
            await loadTransactions()
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Kho vận")
                .font(.title3.bold())
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Text("Xem nhanh phiếu nhập, xuất và chuyển kho để vận hành kho trên mobile thuận tiện hơn.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(4)

            HStack(spacing: 10) {
                WarehouseBadge(title: "\(transactions.count) chứng từ", color: Color(red: 0.05, green: 0.41, blue: 0.61))
                WarehouseBadge(title: "\(transactions.filter { $0.type == .receipt }.count) nhập", color: Color(red: 0.17, green: 0.61, blue: 0.39))
                WarehouseBadge(title: "\(transactions.filter { $0.type == .issue }.count) xuất", color: Color(red: 0.82, green: 0.24, blue: 0.18))
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var filterCard: some View {
        Picker("Loại phiếu", selection: $selectedType) {
            ForEach(WarehouseTransactionFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private var contentCard: some View {
        if isLoading && transactions.isEmpty {
            loadingCard
        } else if !errorMessage.isEmpty && transactions.isEmpty {
            errorCard
        } else {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(filteredTransactions) { transaction in
                    WarehouseTransactionRow(transaction: transaction)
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
            Text("Đang tải phiếu kho...")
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
            Text("Không tải được phiếu kho")
                .font(.headline)
                .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))
            Text(errorMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @MainActor
    private func loadTransactions() async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            transactions = try await apiService.fetchWarehouseTransactions()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct WarehouseTransactionRow: View {
    let transaction: WarehouseTransaction

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(transaction.documentNumber)
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                    Text(transaction.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(transaction.type.title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(transaction.type.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(transaction.type.color.opacity(0.12))
                    .clipShape(Capsule())
            }

            HStack {
                WarehouseMiniMetric(title: "Kho nguồn", value: transaction.fromWarehouse)
                WarehouseMiniMetric(title: "Kho đích", value: transaction.toWarehouse)
            }

            HStack {
                WarehouseMiniMetric(title: "Số dòng", value: "\(transaction.lineCount)")
                WarehouseMiniMetric(title: "Người xử lý", value: transaction.operatorName)
                WarehouseMiniMetric(title: "Thời gian", value: transaction.timeLabel)
            }
        }
        .padding(16)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct WarehouseMiniMetric: View {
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

private struct WarehouseBadge: View {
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

private enum WarehouseTransactionFilter: String, CaseIterable, Identifiable {
    case all
    case receipt
    case issue
    case transfer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Tất cả"
        case .receipt: return "Nhập"
        case .issue: return "Xuất"
        case .transfer: return "Chuyển"
        }
    }

    func matches(_ type: WarehouseTransactionType) -> Bool {
        switch self {
        case .all: return true
        case .receipt: return type == .receipt
        case .issue: return type == .issue
        case .transfer: return type == .transfer
        }
    }
}

#Preview {
    WarehouseView()
}
