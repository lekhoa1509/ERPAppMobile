//
//  OrdersView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import SwiftUI

struct OrdersView: View {
    @State private var orders: [DemoSalesOrder] = []
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var isShowingCreateSheet = false
    @State private var editingOrder: DemoSalesOrder?
    @State private var pendingDeleteOrder: DemoSalesOrder?
    @State private var selectedStatus: OrderFilterStatus = .all
    @State private var selectedDate = Date()
    @State private var isDateFilterEnabled = false

    private let apiService = APIService()

    private var filteredOrders: [DemoSalesOrder] {
        orders.filter { order in
            let matchesStatus = selectedStatus.matches(order.status)
            let matchesDate = !isDateFilterEnabled || Calendar.current.isDate(order.createdDate, inSameDayAs: selectedDate)
            return matchesStatus && matchesDate
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            headerCard
            filterCard
            contentCard
        }
        .task {
            guard orders.isEmpty else { return }
            await loadOrders()
        }
        .sheet(isPresented: $isShowingCreateSheet) {
            CreateOrderView { newOrder in
                orders.insert(newOrder, at: 0)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $editingOrder) { order in
            CreateOrderView(initialOrder: order) { updatedOrder in
                if let index = orders.firstIndex(where: { $0.orderNumber == order.orderNumber }) {
                    orders[index] = updatedOrder
                }
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .alert("Xác nhận xóa đơn", isPresented: Binding(
            get: { pendingDeleteOrder != nil },
            set: { if !$0 { pendingDeleteOrder = nil } }
        )) {
            Button("Hủy", role: .cancel) {
                pendingDeleteOrder = nil
            }
            Button("Xóa", role: .destructive) {
                guard let pendingDeleteOrder else { return }
                orders.removeAll { $0.id == pendingDeleteOrder.id }
                self.pendingDeleteOrder = nil
            }
        } message: {
            Text("Bạn có chắc muốn xóa đơn \(pendingDeleteOrder?.orderNumber ?? "") không?")
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Danh sách đơn hàng")
                        .font(.title3.bold())
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    Text("Tập trung xem nhanh tình trạng đơn và mở form tạo đơn khi cần.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    isShowingCreateSheet = true
                } label: {
                    Label("Thêm", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(red: 0.05, green: 0.41, blue: 0.61))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                OrderStatBadge(title: "\(orders.count) đơn", color: Color(red: 0.05, green: 0.41, blue: 0.61))
                OrderStatBadge(title: "\(orders.filter { $0.status == .processing }.count) đang xử lý", color: Color(red: 0.92, green: 0.54, blue: 0.15))
                OrderStatBadge(title: "\(orders.filter { $0.status == .approved }.count) đã duyệt", color: Color(red: 0.17, green: 0.61, blue: 0.39))
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var filterCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Bộ lọc đơn hàng")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Picker("Trạng thái", selection: $selectedStatus) {
                ForEach(OrderFilterStatus.allCases) { status in
                    Text(status.title).tag(status)
                }
            }
            .pickerStyle(.segmented)

            Toggle("Lọc theo ngày", isOn: $isDateFilterEnabled)
                .tint(Color(red: 0.05, green: 0.41, blue: 0.61))

            if isDateFilterEnabled {
                DatePicker("Ngày đơn", selection: $selectedDate, displayedComponents: .date)
                    .datePickerStyle(.compact)
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private var contentCard: some View {
        if isLoading && orders.isEmpty {
            loadingCard
        } else if !errorMessage.isEmpty && orders.isEmpty {
            errorCard
        } else {
            VStack(alignment: .leading, spacing: 14) {
                if filteredOrders.isEmpty {
                    Text("Không có đơn hàng phù hợp với bộ lọc hiện tại.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 24)
                } else {
                    ForEach(filteredOrders) { order in
                        DemoOrderCard(
                            order: order,
                            onEdit: {
                                editingOrder = order
                            },
                            onDelete: {
                                pendingDeleteOrder = order
                            }
                        )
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
            Text("Đang tải danh sách đơn hàng...")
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
            Text("Không tải được danh sách đơn")
                .font(.headline)
                .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))

            Text(errorMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button("Tải lại") {
                Task {
                    await loadOrders()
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
    private func loadOrders() async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            orders = try await apiService.fetchOrderList()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct DemoOrderCard: View {
    let order: DemoSalesOrder
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(order.orderNumber)
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    Text(order.customerName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                HStack(spacing: 8) {
                    Button(action: onEdit) {
                        Image(systemName: "square.and.pencil")
                            .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                    }
                    .buttonStyle(.plain)

                    Button(role: .destructive, action: onDelete) {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack {
                MiniOrderField(title: "Ref", value: order.referenceCode)
                MiniOrderField(title: "Ngày", value: order.createdDate.formatted(date: .numeric, time: .omitted))
            }

            HStack {
                MiniOrderField(title: "Trạng thái", value: order.status.title)
                MiniOrderField(title: "Ưu tiên", value: order.priority.title)
            }

            HStack {
                MiniOrderField(title: "Dòng hàng", value: "\(order.itemCount)")
                MiniOrderField(title: "Số lượng", value: "\(order.totalUnits)")
            }

            HStack {
                Text("Tổng tiền")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(currencyString(order.totalAmount))
                    .font(.headline)
                    .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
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

private struct MiniOrderField: View {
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

private struct OrderStatBadge: View {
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

private enum OrderFilterStatus: String, CaseIterable, Identifiable {
    case all
    case draft
    case processing
    case approved

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return "Tất cả"
        case .draft:
            return "Draft"
        case .processing:
            return "Processing"
        case .approved:
            return "Approved"
        }
    }

    func matches(_ status: DemoSalesOrderStatus) -> Bool {
        switch self {
        case .all:
            return true
        case .draft:
            return status == .draft
        case .processing:
            return status == .processing
        case .approved:
            return status == .approved
        }
    }
}

#Preview {
    OrdersView()
}
