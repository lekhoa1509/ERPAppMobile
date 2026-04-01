//
//  OrdersView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import SwiftUI

struct OrdersView: View {
    @AppStorage("offline_mode_enabled") private var offlineModeEnabled = false

    @State private var connectivityMonitor = ConnectivityMonitor.shared
    @State private var orders: [DemoSalesOrder] = []
    @State private var isLoading = false
    @State private var isSyncingOffline = false
    @State private var errorMessage = ""
    @State private var isShowingCreateSheet = false
    @State private var editingOrder: DemoSalesOrder?
    @State private var pendingDeleteOrder: DemoSalesOrder?
    @State private var selectedStatus: OrderFilterStatus = .all
    @State private var selectedDate = Date()
    @State private var isDateFilterEnabled = false
    @State private var shouldPromptDraftRestore = false
    @State private var restoredDraftSnapshot: StoredSalesOrderDraft?

    private let apiService = APIService()

    private var filteredOrders: [DemoSalesOrder] {
        orders
            .filter { order in
                let matchesStatus = selectedStatus.matches(order.status)
                let matchesDate = !isDateFilterEnabled || Calendar.current.isDate(order.createdDate, inSameDayAs: selectedDate)
                return matchesStatus && matchesDate
            }
            .sorted { lhs, rhs in
                if lhs.priority.sortRank != rhs.priority.sortRank {
                    return lhs.priority.sortRank < rhs.priority.sortRank
                }

                return lhs.createdDate > rhs.createdDate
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
            if connectivityMonitor.isConnected, SalesOrderDraftStore.shared.loadDraft() != nil {
                shouldPromptDraftRestore = true
            }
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
        .sheet(item: Binding(
            get: { restoredDraftSnapshot.map(RestoredDraftWrapper.init(snapshot:)) },
            set: { restoredDraftSnapshot = $0?.snapshot }
        )) { wrapper in
            CreateOrderView(initialDraftSnapshot: wrapper.snapshot) { newOrder in
                orders.insert(newOrder, at: 0)
                SalesOrderDraftStore.shared.clearDraft()
                restoredDraftSnapshot = nil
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
        .alert("Mạng đã trở lại", isPresented: $shouldPromptDraftRestore) {
            Button("Để sau", role: .cancel) { }
            Button("Tiếp tục đơn cũ") {
                restoredDraftSnapshot = SalesOrderDraftStore.shared.loadDraft()
            }
        } message: {
            if let draft = SalesOrderDraftStore.shared.loadDraft() {
                Text("Đã tìm thấy bản nháp của \(draft.customerName.isEmpty ? "đơn chưa đặt tên" : draft.customerName). Bạn có muốn mở lại để tiếp tục lên đơn không?")
            } else {
                Text("Có bản nháp đang chờ khôi phục.")
            }
        }
        .onChange(of: connectivityMonitor.isConnected) { oldValue, newValue in
            guard oldValue != newValue else { return }
            if newValue, SalesOrderDraftStore.shared.loadDraft() != nil {
                shouldPromptDraftRestore = true
            }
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
                OrderStatBadge(title: "\(orders.filter { $0.isOfflinePending }.count) chờ sync", color: Color(red: 0.92, green: 0.54, blue: 0.15))
                OrderStatBadge(title: "\(orders.filter { $0.priority == .urgent }.count) đơn gấp", color: Color(red: 0.84, green: 0.24, blue: 0.18))
                OrderStatBadge(title: "\(orders.filter { $0.status == .processing }.count) đang xử lý", color: Color(red: 0.92, green: 0.54, blue: 0.15))
                OrderStatBadge(title: "\(orders.filter { $0.status == .approved }.count) đã duyệt", color: Color(red: 0.17, green: 0.61, blue: 0.39))
            }

            HStack(spacing: 12) {
                Toggle("Offline mode", isOn: $offlineModeEnabled)
                    .tint(Color(red: 0.92, green: 0.54, blue: 0.15))

                if orders.contains(where: \.isOfflinePending) {
                    Button {
                        Task {
                            await syncOfflineOrders()
                        }
                    } label: {
                        Label(isSyncingOffline ? "Đang sync..." : "Sync lại", systemImage: "arrow.triangle.2.circlepath")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color(red: 0.17, green: 0.61, blue: 0.39))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(isSyncingOffline)
                }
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
            let queuedOrders = OfflineOrderQueueStore.shared.loadRecords().map { $0.asDemoSalesOrder() }
            orders = mergeOrders(primary: queuedOrders, secondary: orders)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func syncOfflineOrders() async {
        guard !isSyncingOffline else { return }
        isSyncingOffline = true
        defer { isSyncingOffline = false }

        do {
            let syncedOrders = try await OfflineOrderQueueStore.shared.syncAll()
            orders.removeAll { $0.isOfflinePending }
            orders = mergeOrders(primary: syncedOrders, secondary: orders)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func mergeOrders(primary: [DemoSalesOrder], secondary: [DemoSalesOrder]) -> [DemoSalesOrder] {
        primary + secondary
    }
}

private struct RestoredDraftWrapper: Identifiable {
    let id = UUID()
    let snapshot: StoredSalesOrderDraft
}

private struct DemoOrderCard: View {
    let order: DemoSalesOrder
    let onEdit: () -> Void
    let onDelete: () -> Void

    private var isUrgent: Bool {
        order.priority == .urgent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if order.isOfflinePending {
                HStack(spacing: 8) {
                    Image(systemName: "icloud.slash")
                        .font(.caption.weight(.bold))
                    Text("Đơn offline chờ sync")
                        .font(.caption.weight(.bold))
                    Spacer()
                    Text("Draft")
                        .font(.caption2.weight(.bold))
                }
                .foregroundStyle(Color(red: 0.92, green: 0.54, blue: 0.15))
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color(red: 1.0, green: 0.97, blue: 0.91))
                .clipShape(Capsule())
            }

            if order.priority != .normal {
                HStack(spacing: 8) {
                    Image(systemName: order.priority.iconName)
                        .font(.caption.weight(.bold))
                    Text(order.priority.highlightTitle)
                        .font(.caption.weight(.bold))
                    Spacer()
                    Text(order.priority.title)
                        .font(.caption2.weight(.bold))
                }
                .foregroundStyle(order.priority.color)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(order.priority.color.opacity(isUrgent ? 0.16 : 0.12))
                .clipShape(Capsule())
            }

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

                Text(order.status.title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(order.status.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(order.status.color.opacity(0.12))
                    .clipShape(Capsule())

                HStack(spacing: 8) {
                    Button(action: onEdit) {
                        Image(systemName: "square.and.pencil")
                            .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                    }
                    .buttonStyle(.plain)
                    .disabled(order.isOfflinePending)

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
        .background(order.priority.accentBackground)
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(order.priority.color.opacity(isUrgent ? 0.55 : 0.22), lineWidth: isUrgent ? 2 : 1)
        }
        .shadow(color: isUrgent ? order.priority.color.opacity(0.16) : .clear, radius: 12, x: 0, y: 6)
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
