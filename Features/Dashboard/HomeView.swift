//
//  HomeView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import Charts
import SwiftUI

struct HomeView: View {
    let onLogout: () -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @AppStorage("current_role") private var currentRoleRaw = AppRole.warehouseStaff.rawValue

    @State private var selectedSection: HomeSection = .overview
    @State private var isSidebarVisible = false
    @State private var dashboardData: DashboardData?
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var lastUpdatedAt: Date?
    @State private var reportRefreshTrigger = 0

    private let apiService = APIService()

    private var currentRole: AppRole {
        AppRole(rawValue: currentRoleRaw) ?? .warehouseStaff
    }

    private var visibleSections: [HomeSection] {
        HomeSection.available(for: currentRole)
    }

    private var isCompactLayout: Bool {
        horizontalSizeClass == .compact
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let useOverlaySidebar = proxy.size.width < 960 || isCompactLayout

                ZStack(alignment: .leading) {
                    backgroundGradient

                    if useOverlaySidebar {
                        mainContent(compact: true)

                        if isSidebarVisible {
                            Color.black.opacity(0.24)
                                .ignoresSafeArea()
                                .onTapGesture {
                                    isSidebarVisible = false
                                }

                            sidebar
                                .frame(width: min(290, proxy.size.width * 0.8))
                                .transition(.move(edge: .leading).combined(with: .opacity))
                                .zIndex(2)
                        }
                    } else {
                        HStack(spacing: 0) {
                            sidebar
                                .frame(width: 280)

                            mainContent(compact: false)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .toolbar(.hidden, for: .navigationBar)
            .task {
                await loadDashboard()
                if !visibleSections.contains(selectedSection) {
                    selectedSection = .overview
                }
            }
            .onChange(of: currentRoleRaw) { _, _ in
                if !visibleSections.contains(selectedSection) {
                    selectedSection = .overview
                }
            }
        }
    }

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [
                Color(red: 0.95, green: 0.97, blue: 0.99),
                Color(red: 0.91, green: 0.95, blue: 0.99)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.16))
                        .frame(width: 54, height: 54)
                        .overlay {
                            Image(systemName: "shippingbox.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                        }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("ERP Mobile")
                            .font(.headline)
                            .foregroundStyle(.white)

                        Text(currentRole.title)
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.72))
                    }
                }

                Text("Dashboard demo cho điều hành sản xuất, kho vận, mua hàng và workflow nội bộ theo từng vai trò.")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.74))
                    .lineSpacing(3)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(visibleSections) { section in
                        Button {
                            selectedSection = section
                            if isCompactLayout {
                                isSidebarVisible = false
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: section.systemImage)
                                    .frame(width: 20)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(section.title)
                                        .fontWeight(.semibold)
                                    Text(section.subtitle)
                                        .font(.caption2)
                                        .foregroundStyle(Color.white.opacity(0.72))
                                }

                                Spacer()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(section == selectedSection ? Color.white.opacity(0.16) : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.white)
                    }
                }
            }

            Spacer()

            VStack(alignment: .leading, spacing: 12) {
                Text("Phiên làm việc")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.7))

                Label(currentRole.subtitle, systemImage: currentRole == .manager ? "person.badge.key.fill" : "shippingbox.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)

                Label("Demo token đang lưu trong Keychain", systemImage: "lock.shield.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)

                Button {
                    UserDefaults.standard.set(false, forKey: "remember_me")
                    UserDefaults.standard.set(AppRole.warehouseStaff.rawValue, forKey: "current_role")
                    KeychainService.shared.deleteToken()
                    onLogout()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text("Đăng xuất")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .foregroundStyle(Color(red: 0.12, green: 0.20, blue: 0.32))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .frame(maxHeight: .infinity)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.16, blue: 0.31),
                    Color(red: 0.06, green: 0.29, blue: 0.52)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private func mainContent(compact: Bool) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                topBar(compact: compact)

                switch selectedSection {
                case .overview:
                    overviewSection(compact: compact)
                case .reports:
                    ReportView(refreshTrigger: reportRefreshTrigger)
                case .orders:
                    OrdersView()
                case .inventory:
                    InventoryView()
                case .warehouse:
                    WarehouseView()
                case .approvals:
                    ApprovalsView()
                case .customers:
                    CustomersView()
                case .systemAlerts:
                    SystemAlertsView()
                case .purchasing:
                    PurchasingView(role: currentRole)
                case .finance:
                    modulePreviewSection(for: selectedSection)
                }
            }
            .padding(20)
        }
        .refreshable {
            switch selectedSection {
            case .overview:
                await loadDashboard()
            case .reports:
                reportRefreshTrigger += 1
            case .orders, .inventory, .warehouse, .approvals, .customers, .systemAlerts, .purchasing, .finance:
                return
            }
        }
    }

    private func topBar(compact: Bool) -> some View {
        HStack(spacing: 16) {
            Button {
                isSidebarVisible.toggle()
            } label: {
                Image(systemName: compact ? "line.3.horizontal" : "sidebar.left")
                    .font(.headline)
                    .foregroundStyle(Color(red: 0.12, green: 0.20, blue: 0.32))
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.92))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(selectedSection.title)
                    .font(.title.bold())
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Text(topBarSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if selectedSection == .overview || selectedSection == .reports {
                Button {
                    Task {
                        switch selectedSection {
                        case .overview:
                            await loadDashboard()
                        case .reports:
                            reportRefreshTrigger += 1
                        case .orders, .inventory, .warehouse, .approvals, .customers, .systemAlerts, .purchasing, .finance:
                            break
                        }
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                        .frame(width: 44, height: 44)
                        .background(Color.white.opacity(0.92))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .rotationEffect(.degrees(isLoading && selectedSection == .overview ? 360 : 0))
                        .animation(
                            isLoading && selectedSection == .overview
                                ? .linear(duration: 0.9).repeatForever(autoreverses: false)
                                : .default,
                            value: isLoading
                        )
                }
                .buttonStyle(.plain)
                .disabled(isLoading && selectedSection == .overview)
            }
        }
    }

    private func modulePreviewSection(for section: HomeSection) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 12) {
                Text(section.previewTitle)
                    .font(.title2.bold())
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Text(section.previewDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 14) {
                sectionHeader(title: "Nên có trên mobile", caption: "Preview")

                ForEach(section.previewItems, id: \.self) { item in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: section.systemImage)
                            .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                            .frame(width: 18)

                        Text(item)
                            .font(.subheadline)
                            .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(14)
                    .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    @ViewBuilder
    private func overviewSection(compact: Bool) -> some View {
        if isLoading && dashboardData == nil {
            loadingCard
        } else if let dashboardData {
            overviewHero(data: dashboardData)
            metricGrid(data: dashboardData, compact: compact)
            productionChart(data: dashboardData)
            inventoryCard(data: dashboardData)
        } else {
            errorCard
        }
    }

    private func overviewHero(data: DashboardData) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Điều hành sản xuất")
                .font(.title2.bold())
                .foregroundStyle(.white)

            Text("Bản demo đang mô phỏng số liệu sản xuất, đơn hàng và tiến độ để bạn thay bằng dữ liệu thật sau này.")
                .font(.subheadline)
                .foregroundStyle(Color.white.opacity(0.82))
                .lineSpacing(4)

            HStack(spacing: 12) {
                HeroPill(title: data.summary.plantStatus)
                HeroPill(title: "Ca \(data.summary.activeShift)")
                HeroPill(title: data.summary.lastSyncLabel)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.21, blue: 0.38),
                    Color(red: 0.05, green: 0.41, blue: 0.61)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func metricGrid(data: DashboardData, compact: Bool) -> some View {
        let columns = compact ? [GridItem(.flexible())] : [GridItem(.flexible()), GridItem(.flexible())]

        return LazyVGrid(columns: columns, spacing: 14) {
            ForEach(data.metrics) { metric in
                MetricCard(metric: metric)
            }
        }
    }

    private func productionChart(data: DashboardData) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(title: "Hiệu suất tổ sản xuất", caption: "Dữ liệu demo")

            Chart(data.topProducts) { product in
                BarMark(
                    x: .value("Sản lượng", product.quantity),
                    y: .value("Tổ", product.name)
                )
                .foregroundStyle(product.accentColor.gradient)
                .cornerRadius(8)
            }
            .frame(height: CGFloat(max(data.topProducts.count, 1)) * 52)

            ForEach(data.topProducts) { product in
                HStack {
                    Circle()
                        .fill(product.accentColor)
                        .frame(width: 10, height: 10)

                    Text(product.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    Spacer()

                    Text("\(product.quantity) bộ")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func inventoryCard(data: DashboardData) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(title: "Cảnh báo tồn kho", caption: "Kho nguyên vật liệu")

            ForEach(data.inventoryAlerts) { alert in
                HStack(alignment: .center, spacing: 12) {
                    Circle()
                        .fill(alert.severity.color)
                        .frame(width: 12, height: 12)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(alert.itemName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                        Text(alert.message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text("\(alert.remainingQuantity) \(alert.unit)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(alert.severity.color)
                }
                .padding(14)
                .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var loadingCard: some View {
        VStack(spacing: 14) {
            ProgressView()
            Text("Đang tải dashboard demo...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var errorCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Không tải được dashboard")
                .font(.headline)
                .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))

            Text(errorMessage.isEmpty ? "Không có dữ liệu demo." : errorMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button("Tải lại") {
                Task {
                    await loadDashboard()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func sectionHeader(title: String, caption: String) -> some View {
        HStack {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Spacer()

            Text(caption)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
        }
    }

    private var topBarSubtitle: String {
        switch selectedSection {
        case .overview:
            if let lastUpdatedAt {
                return "Cập nhật lúc \(lastUpdatedAt.shortTimeString)"
            }
            return "Theo dõi vận hành, đơn hàng và tồn kho"
        case .reports:
            return "Báo cáo demo, lọc nhanh và đọc tối ưu trên mobile"
        case .orders:
            return "Theo dõi danh sách đơn, offline queue và đồng bộ lại khi có mạng"
        case .inventory:
            return "Theo dõi tồn kho và hàng sắp thiếu"
        case .warehouse:
            return "Nhập xuất chuyển kho ngay trên mobile"
        case .approvals:
            return "Thông báo realtime và workflow chờ duyệt"
        case .customers:
            return "Quản lý khách hàng, liên hệ và công nợ"
        case .systemAlerts:
            return "Cảnh báo ERP gateway, PLC và kết nối realtime"
        case .purchasing:
            return currentRole == .manager ? "Tạo và duyệt Purchase Order theo workflow" : "Theo dõi PO và gửi đề nghị chờ manager duyệt"
        case .finance:
            return "Thu chi, công nợ và báo cáo tài chính nhanh"
        }
    }

    @MainActor
    private func loadDashboard() async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            dashboardData = try await apiService.fetchDashboard()
            lastUpdatedAt = Date()
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct MetricCard: View {
    let metric: DashboardMetric

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(metric.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Image(systemName: metric.iconName)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(metric.tone.color)
                    .frame(width: 34, height: 34)
                    .background(metric.tone.color.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            Text(metric.value)
                .font(.title2.bold())
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Text(metric.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct HeroPill: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.16))
            .clipShape(Capsule())
    }
}

private struct ModuleBadge: View {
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

private struct ModuleMiniField: View {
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

private func moduleSectionHeader(title: String, caption: String) -> some View {
    HStack {
        Text(title)
            .font(.title3.bold())
            .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
        Spacer()
        Text(caption)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
    }
}

private struct PurchasingView: View {
    let role: AppRole

    @State private var purchaseOrders = PurchaseOrder.samples
    @State private var isShowingCreateSheet = false

    private var pendingOrders: [PurchaseOrder] {
        purchaseOrders.filter { $0.status != .approved }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Purchase Order")
                            .font(.title3.bold())
                            .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                        Text("Workflow demo: Draft -> Pending -> Approved, có khác biệt UI theo vai trò.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if role == .manager {
                        Button {
                            isShowingCreateSheet = true
                        } label: {
                            Label("Tạo PO", systemImage: "plus")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Color(red: 0.05, green: 0.41, blue: 0.61))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 10) {
                    ModuleBadge(title: "\(purchaseOrders.count) PO", color: Color(red: 0.05, green: 0.41, blue: 0.61))
                    ModuleBadge(title: "\(purchaseOrders.filter { $0.status == .pending }.count) pending", color: Color(red: 0.92, green: 0.54, blue: 0.15))
                    ModuleBadge(title: role.title, color: role == .manager ? Color(red: 0.17, green: 0.61, blue: 0.39) : Color(red: 0.82, green: 0.24, blue: 0.18))
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 14) {
                moduleSectionHeader(title: "Danh sách PO", caption: "Workflow")

                ForEach(purchaseOrders) { order in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(order.code)
                                    .font(.headline)
                                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                                Text(order.vendorName)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(order.status.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(order.status.color)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(order.status.color.opacity(0.12))
                                .clipShape(Capsule())
                        }

                        HStack {
                            ModuleMiniField(title: "Vật tư", value: order.materialName)
                            ModuleMiniField(title: "SL", value: "\(order.quantity) \(order.unit)")
                            ModuleMiniField(title: "Giá trị", value: order.amountLabel)
                        }

                        Text(order.note)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if role == .manager {
                            HStack(spacing: 10) {
                                if order.status == .draft {
                                    Button("Gửi duyệt") {
                                        updatePurchaseOrder(order.id, status: .pending)
                                    }
                                    .buttonStyle(.bordered)
                                }

                                if order.status == .pending {
                                    Button("Duyệt") {
                                        updatePurchaseOrder(order.id, status: .approved)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(Color(red: 0.17, green: 0.61, blue: 0.39))
                                }
                            }
                        } else {
                            Text(order.status == .approved ? "PO đã được manager duyệt." : "Bạn chỉ xem trạng thái, gửi duyệt sẽ do manager xử lý.")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color(red: 0.92, green: 0.54, blue: 0.15))
                        }
                    }
                    .padding(16)
                    .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .sheet(isPresented: $isShowingCreateSheet) {
            PurchaseOrderForm { order in
                purchaseOrders.insert(order, at: 0)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    private func updatePurchaseOrder(_ id: UUID, status: PurchaseOrderStatus) {
        guard let index = purchaseOrders.firstIndex(where: { $0.id == id }) else { return }
        purchaseOrders[index].status = status
    }
}

private struct PurchaseOrderForm: View {
    @Environment(\.dismiss) private var dismiss

    let onCreate: (PurchaseOrder) -> Void

    @State private var vendorName = "TBS Materials"
    @State private var materialName = "Nhựa ABS hạt"
    @State private var quantity = 12
    @State private var unit = "bao"
    @State private var amount = 245_000_000.0
    @State private var note = "Bổ sung để tránh thiếu ca tối."

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nhà cung cấp", text: $vendorName)
                TextField("Vật tư", text: $materialName)
                Stepper("Số lượng: \(quantity) \(unit)", value: $quantity, in: 1 ... 500)
                TextField("Đơn vị", text: $unit)
                TextField("Ghi chú", text: $note, axis: .vertical)
            }
            .navigationTitle("Tạo Purchase Order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu draft") {
                        onCreate(
                            PurchaseOrder(
                                id: UUID(),
                                code: "PO-\(Int.random(in: 3001 ... 3999))",
                                vendorName: vendorName,
                                materialName: materialName,
                                quantity: quantity,
                                unit: unit,
                                amount: amount,
                                status: .draft,
                                note: note
                            )
                        )
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct PurchaseOrder: Identifiable {
    let id: UUID
    let code: String
    let vendorName: String
    let materialName: String
    let quantity: Int
    let unit: String
    let amount: Double
    var status: PurchaseOrderStatus
    let note: String

    var amountLabel: String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.numberStyle = .currency
        formatter.currencyCode = "VND"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "\(Int(amount)) đ"
    }

    static let samples: [PurchaseOrder] = [
        PurchaseOrder(id: UUID(), code: "PO-240318-01", vendorName: "TBS Materials", materialName: "Nhựa ABS hạt", quantity: 12, unit: "bao", amount: 245_000_000, status: .draft, note: "Chuẩn bị gửi duyệt cho đợt nhập chiều."),
        PurchaseOrder(id: UUID(), code: "PO-240318-02", vendorName: "Fastener VN", materialName: "Bộ vít M4", quantity: 28, unit: "hộp", amount: 38_500_000, status: .pending, note: "Cần manager duyệt trước 16:00 để kịp giao."),
        PurchaseOrder(id: UUID(), code: "PO-240317-09", vendorName: "Bao bì An Phát", materialName: "Thùng carton", quantity: 16, unit: "lot", amount: 52_300_000, status: .approved, note: "Đã duyệt và chuyển cho kho nhận hàng.")
    ]
}

private enum PurchaseOrderStatus {
    case draft
    case pending
    case approved

    var title: String {
        switch self {
        case .draft:
            return "Draft"
        case .pending:
            return "Pending"
        case .approved:
            return "Approved"
        }
    }

    var color: Color {
        switch self {
        case .draft:
            return Color(red: 0.05, green: 0.41, blue: 0.61)
        case .pending:
            return Color(red: 0.92, green: 0.54, blue: 0.15)
        case .approved:
            return Color(red: 0.17, green: 0.61, blue: 0.39)
        }
    }
}

private struct ApprovalsView: View {
    @State private var approvals = ApprovalRequest.samples
    @State private var notifications = ApprovalNotification.samples
    @State private var selectedFilter: ApprovalFilter = .all

    private var filteredApprovals: [ApprovalRequest] {
        approvals.filter { selectedFilter.matches($0.type) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Thông báo & phê duyệt")
                    .font(.title3.bold())
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Text("Nhận thông báo realtime, duyệt phiếu xuất kho, đề nghị mua và các workflow cần xử lý ngay trên mobile.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)

                HStack(spacing: 10) {
                    ModuleBadge(title: "\(approvals.count) chờ duyệt", color: Color(red: 0.92, green: 0.54, blue: 0.15))
                    ModuleBadge(title: "\(notifications.filter { !$0.isRead }.count) chưa đọc", color: Color(red: 0.82, green: 0.24, blue: 0.18))
                    ModuleBadge(title: "Redis pub/sub demo", color: Color(red: 0.17, green: 0.61, blue: 0.39))
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            Picker("Loại duyệt", selection: $selectedFilter) {
                ForEach(ApprovalFilter.allCases) { filter in
                    Text(filter.title).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 14) {
                moduleSectionHeader(title: "Thông báo realtime", caption: "Pub/Sub")

                ForEach(notifications) { notification in
                    HStack(alignment: .top, spacing: 12) {
                        Circle()
                            .fill(notification.isRead ? Color.secondary.opacity(0.25) : notification.tone.color)
                            .frame(width: 10, height: 10)
                            .padding(.top, 6)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(notification.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                            Text(notification.message)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(notification.timeLabel)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()
                    }
                    .padding(14)
                    .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 14) {
                moduleSectionHeader(title: "Danh sách chờ duyệt", caption: "Workflow")

                ForEach(filteredApprovals) { approval in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(approval.title)
                                    .font(.headline)
                                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                                Text("\(approval.code) • \(approval.owner)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(approval.type.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(approval.type.color)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(approval.type.color.opacity(0.12))
                                .clipShape(Capsule())
                        }

                        Text(approval.summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        HStack {
                            ModuleMiniField(title: "Giá trị", value: approval.valueLabel)
                            ModuleMiniField(title: "Ưu tiên", value: approval.priority)
                            ModuleMiniField(title: "Hạn xử lý", value: approval.deadline)
                        }

                        HStack(spacing: 10) {
                            Button {
                                updateApproval(approval.id, status: "Đã duyệt")
                            } label: {
                                Label("Duyệt", systemImage: "checkmark")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Color(red: 0.17, green: 0.61, blue: 0.39))

                            Button {
                                updateApproval(approval.id, status: "Từ chối")
                            } label: {
                                Label("Từ chối", systemImage: "xmark")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .tint(Color(red: 0.82, green: 0.24, blue: 0.18))
                        }
                    }
                    .padding(16)
                    .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    private func updateApproval(_ id: UUID, status: String) {
        approvals.removeAll { $0.id == id }
        notifications.insert(
            ApprovalNotification(
                title: status,
                message: "Workflow đã được cập nhật trên mobile demo.",
                timeLabel: "Vừa xong",
                tone: status == "Đã duyệt" ? .positive : .critical,
                isRead: false
            ),
            at: 0
        )
    }
}

private struct SystemAlertsView: View {
    @State private var alerts = SystemAlert.samples

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Cảnh báo hệ thống / PLC")
                    .font(.title3.bold())
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Text("Theo dõi cảnh báo máy, queue ERP, gateway realtime và tín hiệu từ PLC qua backend trung gian.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)

                HStack(spacing: 10) {
                    ModuleBadge(title: "\(alerts.filter { !$0.isAcknowledged }.count) chưa xác nhận", color: Color(red: 0.82, green: 0.24, blue: 0.18))
                    ModuleBadge(title: "\(alerts.filter { $0.source == .plc }.count) từ PLC", color: Color(red: 0.92, green: 0.54, blue: 0.15))
                    ModuleBadge(title: "Gateway backend", color: Color(red: 0.05, green: 0.41, blue: 0.61))
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 12) {
                moduleSectionHeader(title: "Kiến trúc kết nối đề xuất", caption: "PLC / .NET")

                Text("iOS không gọi trực tiếp DLL .NET để lấy tín hiệu PLC. Cách đúng là để service Windows hoặc gateway backend đọc PLC qua DLL, rồi đẩy sang mobile bằng REST, WebSocket hoặc Redis pub/sub.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)

                HStack {
                    HeroPill(title: "PLC / DLL .NET")
                    Image(systemName: "arrow.right")
                        .foregroundStyle(.secondary)
                    HeroPill(title: "Gateway backend")
                    Image(systemName: "arrow.right")
                        .foregroundStyle(.secondary)
                    HeroPill(title: "iOS mobile")
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 14) {
                moduleSectionHeader(title: "Luồng cảnh báo", caption: "Realtime demo")

                ForEach(alerts) { alert in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(alert.title)
                                    .font(.headline)
                                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                                Text("\(alert.source.title) • \(alert.timeLabel)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(alert.severity.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(alert.severity.color)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(alert.severity.color.opacity(0.12))
                                .clipShape(Capsule())
                        }

                        Text(alert.message)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        HStack {
                            Text(alert.route)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                            Spacer()
                            Button(alert.isAcknowledged ? "Đã xác nhận" : "Xác nhận") {
                                acknowledge(alert.id)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(alert.isAcknowledged ? .gray : alert.severity.color)
                            .disabled(alert.isAcknowledged)
                        }
                    }
                    .padding(16)
                    .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding(20)
            .background(Color.white.opacity(0.94))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    private func acknowledge(_ id: UUID) {
        guard let index = alerts.firstIndex(where: { $0.id == id }) else { return }
        alerts[index].isAcknowledged = true
    }
}

private struct ApprovalRequest: Identifiable {
    let id = UUID()
    let code: String
    let title: String
    let owner: String
    let summary: String
    let valueLabel: String
    let priority: String
    let deadline: String
    let type: ApprovalType

    static let samples: [ApprovalRequest] = [
        ApprovalRequest(code: "WH-APR-102", title: "Phiếu xuất kho line A", owner: "Nguyễn Gia Huy", summary: "Xuất gấp vật tư cho line lắp ráp trước 15:00.", valueLabel: "18 dòng", priority: "Cao", deadline: "Trong 40 phút", type: .warehouseIssue),
        ApprovalRequest(code: "PR-240318", title: "Đề nghị mua nhựa ABS", owner: "Trần Quốc Bảo", summary: "Bổ sung nguyên vật liệu để tránh thiếu ca tối.", valueLabel: "245.000.000 đ", priority: "Trung bình", deadline: "Hôm nay", type: .purchaseRequest),
        ApprovalRequest(code: "EX-9912", title: "Đề nghị chi phí bảo trì", owner: "Lê Tuấn Anh", summary: "Thay cảm biến nhiệt cho tổ ép nhựa.", valueLabel: "32.500.000 đ", priority: "Cao", deadline: "Ngày mai", type: .expense)
    ]
}

private enum ApprovalType {
    case warehouseIssue
    case purchaseRequest
    case expense

    var title: String {
        switch self {
        case .warehouseIssue:
            return "Xuất kho"
        case .purchaseRequest:
            return "Mua hàng"
        case .expense:
            return "Chi phí"
        }
    }

    var color: Color {
        switch self {
        case .warehouseIssue:
            return Color(red: 0.05, green: 0.41, blue: 0.61)
        case .purchaseRequest:
            return Color(red: 0.92, green: 0.54, blue: 0.15)
        case .expense:
            return Color(red: 0.82, green: 0.24, blue: 0.18)
        }
    }
}

private enum ApprovalFilter: String, CaseIterable, Identifiable {
    case all
    case warehouse
    case purchasing
    case finance

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return "Tất cả"
        case .warehouse:
            return "Xuất kho"
        case .purchasing:
            return "Mua hàng"
        case .finance:
            return "Chi phí"
        }
    }

    func matches(_ type: ApprovalType) -> Bool {
        switch self {
        case .all:
            return true
        case .warehouse:
            return type == .warehouseIssue
        case .purchasing:
            return type == .purchaseRequest
        case .finance:
            return type == .expense
        }
    }
}

private struct ApprovalNotification: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let timeLabel: String
    let tone: NotificationTone
    let isRead: Bool

    static let samples: [ApprovalNotification] = [
        ApprovalNotification(title: "Xuất kho mới", message: "Có 1 phiếu xuất kho line A đang chờ duyệt.", timeLabel: "1 phút trước", tone: .warning, isRead: false),
        ApprovalNotification(title: "Mua hàng cập nhật", message: "Đề nghị mua nhựa ABS đã được kế toán xác nhận.", timeLabel: "8 phút trước", tone: .positive, isRead: false),
        ApprovalNotification(title: "Redis pub/sub", message: "Kênh realtime demo đang hoạt động ổn định.", timeLabel: "12 phút trước", tone: .accent, isRead: true)
    ]
}

private enum NotificationTone {
    case positive
    case warning
    case critical
    case accent

    var color: Color {
        switch self {
        case .positive:
            return Color(red: 0.17, green: 0.61, blue: 0.39)
        case .warning:
            return Color(red: 0.92, green: 0.54, blue: 0.15)
        case .critical:
            return Color(red: 0.82, green: 0.24, blue: 0.18)
        case .accent:
            return Color(red: 0.05, green: 0.41, blue: 0.61)
        }
    }
}

private struct SystemAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let timeLabel: String
    let source: AlertSource
    let severity: AlertSeverityLevel
    let route: String
    var isAcknowledged: Bool

    static let samples: [SystemAlert] = [
        SystemAlert(title: "PLC line A mất tín hiệu", message: "Gateway không nhận heartbeat từ PLC khu ép nhựa trong 45 giây.", timeLabel: "Vừa xong", source: .plc, severity: .critical, route: "PLC -> DLL .NET -> Gateway -> Redis", isAcknowledged: false),
        SystemAlert(title: "Queue đồng bộ ERP chậm", message: "Job đồng bộ tồn kho đang backlog 128 bản ghi.", timeLabel: "3 phút trước", source: .erp, severity: .warning, route: "ERP -> Worker -> Redis", isAcknowledged: false),
        SystemAlert(title: "WebSocket reconnect thành công", message: "Kênh cảnh báo realtime đã kết nối lại sau 2 lần retry.", timeLabel: "11 phút trước", source: .gateway, severity: .info, route: "Gateway -> WebSocket -> iOS", isAcknowledged: true)
    ]
}

private enum AlertSource {
    case plc
    case erp
    case gateway

    var title: String {
        switch self {
        case .plc:
            return "PLC"
        case .erp:
            return "ERP"
        case .gateway:
            return "Gateway"
        }
    }
}

private enum AlertSeverityLevel {
    case info
    case warning
    case critical

    var title: String {
        switch self {
        case .info:
            return "Info"
        case .warning:
            return "Warning"
        case .critical:
            return "Critical"
        }
    }

    var color: Color {
        switch self {
        case .info:
            return Color(red: 0.05, green: 0.41, blue: 0.61)
        case .warning:
            return Color(red: 0.92, green: 0.54, blue: 0.15)
        case .critical:
            return Color(red: 0.82, green: 0.24, blue: 0.18)
        }
    }
}

private enum HomeSection: String, CaseIterable, Identifiable {
    case overview
    case reports
    case orders
    case inventory
    case warehouse
    case approvals
    case customers
    case systemAlerts
    case purchasing
    case finance

    static func available(for role: AppRole) -> [HomeSection] {
        switch role {
        case .warehouseStaff:
            return [.overview, .orders, .inventory, .warehouse, .customers, .reports]
        case .manager:
            return HomeSection.allCases
        }
    }

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview:
            return "Tổng quan"
        case .reports:
            return "Báo cáo"
        case .orders:
            return "Đơn hàng"
        case .inventory:
            return "Tồn kho"
        case .warehouse:
            return "Kho vận"
        case .approvals:
            return "Thông báo / duyệt"
        case .customers:
            return "Khách hàng"
        case .systemAlerts:
            return "Cảnh báo hệ thống"
        case .purchasing:
            return "Mua hàng"
        case .finance:
            return "Tài chính"
        }
    }

    var subtitle: String {
        switch self {
        case .overview:
            return "Dashboard demo"
        case .reports:
            return "Báo cáo mô phỏng"
        case .orders:
            return "Danh sách & tạo mới"
        case .inventory:
            return "Kiểm tra tồn và cảnh báo"
        case .warehouse:
            return "Nhập xuất chuyển kho"
        case .approvals:
            return "Workflow realtime"
        case .customers:
            return "CRM cơ bản"
        case .systemAlerts:
            return "ERP / PLC / gateway"
        case .purchasing:
            return "Theo dõi mua hàng"
        case .finance:
            return "Thu chi & công nợ"
        }
    }

    var systemImage: String {
        switch self {
        case .overview:
            return "rectangle.grid.2x2"
        case .reports:
            return "doc.text"
        case .orders:
            return "cart.badge.plus"
        case .inventory:
            return "shippingbox"
        case .warehouse:
            return "arrow.left.arrow.right.square"
        case .approvals:
            return "checkmark.seal"
        case .customers:
            return "person.2"
        case .systemAlerts:
            return "bolt.horizontal.circle"
        case .purchasing:
            return "cart"
        case .finance:
            return "banknote"
        }
    }

    var previewTitle: String {
        switch self {
        case .inventory:
            return "Module tồn kho"
        case .warehouse:
            return "Module kho vận"
        case .approvals:
            return "Module phê duyệt"
        case .customers:
            return "Module khách hàng"
        case .systemAlerts:
            return "Module cảnh báo hệ thống"
        case .purchasing:
            return "Module mua hàng"
        case .finance:
            return "Module tài chính"
        case .overview, .reports, .orders:
            return title
        }
    }

    var previewDescription: String {
        switch self {
        case .inventory:
            return "ERP mobile thường cần xem tồn khả dụng, hàng sắp thiếu, tồn theo kho và truy xuất nhanh mã vật tư."
        case .warehouse:
            return "Nhân sự kho cần scan mã, xác nhận nhập xuất, chuyển kho và kiểm kê nhanh ngay trên điện thoại."
        case .approvals:
            return "Lãnh đạo hoặc quản lý thường duyệt đề nghị mua, phiếu chi, đơn hàng, nghỉ phép và các workflow chờ xử lý."
        case .customers:
            return "Đội sales cần tra cứu khách hàng, lịch sử mua hàng, công nợ, người liên hệ và vị trí giao hàng."
        case .systemAlerts:
            return "App mobile nên nhận cảnh báo ERP gateway, lỗi tích hợp, trạng thái queue và tín hiệu PLC qua backend trung gian."
        case .purchasing:
            return "Bộ phận mua hàng cần xem đề nghị mua, PO, tiến độ giao từ nhà cung cấp và cảnh báo vật tư trễ."
        case .finance:
            return "Kế toán và quản lý cần dashboard thu chi, công nợ phải thu/phải trả, duyệt chi phí và báo cáo nhanh."
        case .overview, .reports, .orders:
            return topLevelDescription
        }
    }

    var previewItems: [String] {
        switch self {
        case .inventory:
            return [
                "Tồn kho theo kho, theo mã hàng, theo lô/serial",
                "Cảnh báo dưới định mức và hàng chậm luân chuyển",
                "Kiểm tra khả dụng để chốt bán hoặc cấp sản xuất"
            ]
        case .warehouse:
            return [
                "Phiếu nhập kho, xuất kho, chuyển kho",
                "Quét barcode/QR để xác nhận thao tác",
                "Kiểm kê nhanh và xử lý chênh lệch"
            ]
        case .approvals:
            return [
                "Danh sách chứng từ chờ duyệt theo vai trò",
                "Duyệt/từ chối kèm ghi chú ngay trên mobile",
                "Thông báo push khi có chứng từ mới"
            ]
        case .customers:
            return [
                "Tra cứu hồ sơ khách hàng và người liên hệ",
                "Xem lịch sử đơn hàng, doanh số, công nợ",
                "Tạo hoạt động chăm sóc hoặc nhắc việc sales"
            ]
        case .systemAlerts:
            return [
                "Cảnh báo realtime từ gateway, queue và worker",
                "Tín hiệu PLC đi qua service backend / .NET bridge",
                "Xác nhận cảnh báo và lưu audit xử lý"
            ]
        case .purchasing:
            return [
                "Danh sách đề nghị mua và PO",
                "Theo dõi tiến độ giao nhà cung cấp",
                "Cảnh báo nguyên vật liệu trễ hoặc thiếu"
            ]
        case .finance:
            return [
                "Tổng hợp thu chi và hạn mức thanh toán",
                "Công nợ phải thu/phải trả theo đối tượng",
                "Phê duyệt chi phí và xem báo cáo nhanh"
            ]
        case .overview, .reports, .orders:
            return []
        }
    }

    private var topLevelDescription: String {
        switch self {
        case .overview:
            return "Tổng quan"
        case .reports:
            return "Báo cáo"
        case .orders:
            return "Đơn hàng"
        case .inventory, .warehouse, .approvals, .customers, .systemAlerts, .purchasing, .finance:
            return title
        }
    }
}

private extension Date {
    var shortTimeString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: self)
    }
}

#Preview {
    HomeView(onLogout: {})
}
