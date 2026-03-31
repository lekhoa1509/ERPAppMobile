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

    @State private var selectedSection: HomeSection = .overview
    @State private var isSidebarVisible = false
    @State private var dashboardData: DashboardData?
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var lastUpdatedAt: Date?
    @State private var reportRefreshTrigger = 0

    private let apiService = APIService()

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

                        Text("Manufacturing Control")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.72))
                    }
                }

                Text("Dashboard demo cho điều hành sản xuất, báo cáo và tạo đơn hàng nội bộ.")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.74))
                    .lineSpacing(3)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    ForEach(HomeSection.allCases) { section in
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

                Label("Demo token đang lưu trong Keychain", systemImage: "lock.shield.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)

                Button {
                    UserDefaults.standard.set(false, forKey: "remember_me")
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
                case .customers:
                    CustomersView()
                case .inventory, .warehouse, .approvals, .purchasing, .finance:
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
            case .orders, .inventory, .warehouse, .approvals, .customers, .purchasing, .finance:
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
                        case .orders, .inventory, .warehouse, .approvals, .customers, .purchasing, .finance:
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
            return "Theo dõi danh sách đơn và mở form tạo đơn mới"
        case .inventory:
            return "Theo dõi tồn kho và hàng sắp thiếu"
        case .warehouse:
            return "Nhập xuất chuyển kho ngay trên mobile"
        case .approvals:
            return "Phê duyệt chứng từ và đề nghị chờ xử lý"
        case .customers:
            return "Quản lý khách hàng, liên hệ và công nợ"
        case .purchasing:
            return "Đề nghị mua, đơn mua và tiến độ giao hàng"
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

private enum HomeSection: String, CaseIterable, Identifiable {
    case overview
    case reports
    case orders
    case inventory
    case warehouse
    case approvals
    case customers
    case purchasing
    case finance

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
            return "Phê duyệt"
        case .customers:
            return "Khách hàng"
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
            return "Chờ duyệt mobile"
        case .customers:
            return "CRM cơ bản"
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
        case .inventory, .warehouse, .approvals, .customers, .purchasing, .finance:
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
