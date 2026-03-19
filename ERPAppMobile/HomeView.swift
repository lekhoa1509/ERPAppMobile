//
//  HomeView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import Charts
import SwiftUI
import WebKit

struct HomeView: View {
    let onLogout: () -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var isSidebarVisible = false
    @State private var selectedSection: DashboardSection = .overview
    @State private var dashboardData: DashboardData?
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var shouldBlinkCriticalAlerts = false
    @State private var reportRefreshTrigger = 0
    @State private var lastDashboardRefreshAt: Date?
    @State private var selectedReport: ReportOption = .sales
    @State private var reportFromDate = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    @State private var reportToDate = Date()
    @State private var reportHTML = ""
    @State private var isReportLoading = false
    @State private var reportErrorMessage = ""

    private let apiService = APIService()

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let isCompact = proxy.size.width < 900 || horizontalSizeClass == .compact

                ZStack(alignment: .leading) {
                    dashboardBackground

                    if isCompact {
                        dashboardContent(isCompact: true)

                        if isSidebarVisible {
                            Color.black.opacity(0.24)
                                .ignoresSafeArea()
                                .onTapGesture {
                                    isSidebarVisible = false
                                }

                            sidebar(isCompact: true)
                                .frame(width: min(280, proxy.size.width * 0.78))
                                .transition(.move(edge: .leading).combined(with: .opacity))
                                .zIndex(1)
                        }
                    } else {
                        HStack(spacing: 0) {
                            sidebar(isCompact: false)
                                .frame(width: 280)

                            dashboardContent(isCompact: false)
                        }
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .animation(.easeInOut(duration: 0.22), value: isSidebarVisible)
            .toolbar(.hidden, for: .navigationBar)
            .task {
                await loadDashboard()
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                    shouldBlinkCriticalAlerts = true
                }
            }
        }
    }

    private var dashboardBackground: some View {
        LinearGradient(
            colors: [
                Color(red: 0.95, green: 0.97, blue: 0.99),
                Color(red: 0.90, green: 0.94, blue: 0.98)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }

    private func sidebar(isCompact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white.opacity(0.16))
                        .frame(width: 48, height: 48)
                        .overlay {
                            Image(systemName: "shippingbox.fill")
                                .foregroundStyle(.white)
                        }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("TQG Manufacturing")
                            .font(.headline)
                            .foregroundStyle(.white)

                        Text("ERP 1C Control")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.72))
                    }
                }

                Text("Theo dõi sản xuất, chất lượng và điều phối xưởng theo thời gian thực.")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.74))
                    .lineSpacing(3)
            }

            VStack(spacing: 10) {
                ForEach(DashboardSection.allCases) { section in
                    Button {
                        selectedSection = section
                        if isCompact {
                            isSidebarVisible = false
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: section.systemImage)
                                .frame(width: 20)

                            Text(section.title)
                                .fontWeight(.semibold)

                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(section == selectedSection ? Color.white.opacity(0.18) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                }
            }

            Spacer()

            VStack(alignment: .leading, spacing: 14) {
                Text("Phiên bảo mật")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.7))

                Label("JWT lưu trong Keychain", systemImage: "lock.shield.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)

                Button {
                    UserDefaults.standard.set(false, forKey: "remember_me")
                    KeychainService.shared.deleteToken()
                    onLogout()
                } label: {
                    HStack {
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
                    Color(red: 0.07, green: 0.28, blue: 0.49)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private func dashboardContent(isCompact: Bool) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                topBar(isCompact: isCompact)

                if selectedSection == .reports {
                    ReportView(refreshTrigger: reportRefreshTrigger)
                } else {
                    heroPanel(isCompact: isCompact)

                    if isLoading && dashboardData == nil {
                        loadingPanel
                    } else if let data = dashboardData {
                        metricGrid(isCompact: isCompact, metrics: dashboardMetrics(from: data))
                        productsPanel(products: topProductCards(from: data), isCompact: isCompact)
                        salesTargetPanel(isCompact: isCompact, data: data)
                        bottomPanels(isCompact: isCompact, data: data)
                    } else {
                        errorPanel
                    }
                }
            }
            .padding(20)
        }
        .refreshable {
            if selectedSection == .reports {
                reportRefreshTrigger += 1
            } else {
                await loadDashboard()
            }
        }
    }

    private func topBar(isCompact: Bool) -> some View {
        HStack(spacing: 16) {
            Button {
                isSidebarVisible.toggle()
            } label: {
                Image(systemName: isCompact ? "line.3.horizontal" : "sidebar.left")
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

                Text(selectedSection == .reports ? "Xem và tải báo cáo HTML trực tiếp từ 1C" : dashboardSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if selectedSection != .reports {
                Button {
                    Task {
                        await loadDashboard()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                        .frame(width: 44, height: 44)
                        .background(Color.white.opacity(0.92))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .rotationEffect(.degrees(isLoading ? 360 : 0))
                        .animation(isLoading ? .linear(duration: 0.9).repeatForever(autoreverses: false) : .default, value: isLoading)
                }
                .buttonStyle(.plain)
                .disabled(isLoading)
            }

            if !isCompact && selectedSection != .reports {
                HStack(spacing: 10) {
                    StatusPill(title: "Ca 2", color: Color(red: 0.03, green: 0.49, blue: 0.74))
                    StatusPill(title: "Nhà máy online", color: Color(red: 0.13, green: 0.58, blue: 0.38))
                }
            }
        }
    }

    private func heroPanel(isCompact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(selectedSection == .reports ? "Trung tâm báo cáo 1C" : "Tổng quan vận hành hôm nay")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text(selectedSection == .reports ? "Truy cập nhanh các báo cáo 1C theo từng nhóm nghiệp vụ, lọc theo thời gian và xem trực tiếp trong ứng dụng." : heroDescription)
                        .font(.subheadline)
                        .foregroundStyle(Color.white.opacity(0.82))
                        .lineSpacing(4)
                }

                Spacer()
            }

            if selectedSection == .reports {
                reportSummaryStack(isCompact: isCompact)
            } else {
                insightStack(isCompact: isCompact)
            }
        }
        .padding(isCompact ? 18 : 22)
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

    @ViewBuilder
    private func insightStack(isCompact: Bool) -> some View {
        let ordersValue = dashboardData.map { "\($0.overview.orders)" } ?? "--"
        let customersValue = dashboardData.map { "\($0.overview.newCustomers)" } ?? "--"
        let syncValue = dashboardData?.lastSync ?? "--"

        if isCompact {
            VStack(spacing: 12) {
                HeroInsight(title: "Đơn hàng", value: ordersValue, detail: "Số đơn đang ghi nhận")
                HeroInsight(title: "Khách hàng mới", value: customersValue, detail: "Phát sinh trong kỳ")
                HeroInsight(title: "Lần đồng bộ cuối", value: syncValue, detail: "Dữ liệu từ ERP 1C")
            }
        } else {
            HStack(spacing: 16) {
                HeroInsight(title: "Đơn hàng", value: ordersValue, detail: "Số đơn đang ghi nhận")
                HeroInsight(title: "Khách hàng mới", value: customersValue, detail: "Phát sinh trong kỳ")
                HeroInsight(title: "Lần đồng bộ cuối", value: syncValue, detail: "Dữ liệu từ ERP 1C")
            }
        }
    }

    @ViewBuilder
    private func reportSummaryStack(isCompact: Bool) -> some View {
        if isCompact {
            VStack(spacing: 12) {
                HeroInsight(title: "SalesRP", value: "Bán hàng", detail: "Xuất kho và bán hàng")
                HeroInsight(title: "DichVuRP", value: "Dịch vụ", detail: "Đơn hàng dịch vụ")
                HeroInsight(title: "SanXuatRP", value: "Sản xuất", detail: "Đơn hàng sản xuất")
            }
        } else {
            HStack(spacing: 16) {
                HeroInsight(title: "SalesRP", value: "Bán hàng", detail: "Xuất kho và bán hàng")
                HeroInsight(title: "DichVuRP", value: "Dịch vụ", detail: "Đơn hàng dịch vụ")
                HeroInsight(title: "SanXuatRP", value: "Sản xuất", detail: "Đơn hàng sản xuất")
            }
        }
    }

    private func reportsPanel(isCompact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionHeader(title: "Bộ lọc báo cáo", actionTitle: "HTML từ 1C")

            reportFilterStack(isCompact: isCompact)

            if isReportLoading {
                loadingPanel
            } else if !reportErrorMessage.isEmpty {
                reportErrorPanel
            } else if !reportHTML.isEmpty {
                ReportWebView(html: reportHTML)
                    .frame(minHeight: 720)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                EmptyReportState()
            }
        }
        .padding(22)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    @ViewBuilder
    private func reportFilterStack(isCompact: Bool) -> some View {
        if isCompact {
            VStack(spacing: 14) {
                reportPicker
                reportDateFields
                reportLoadButton
            }
        } else {
            HStack(alignment: .bottom, spacing: 14) {
                reportPicker
                reportDateFields
                reportLoadButton
            }
        }
    }

    private var reportPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Loại báo cáo")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.34))

            Picker("Loại báo cáo", selection: $selectedReport) {
                ForEach(ReportOption.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.menu)
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(Color(red: 0.96, green: 0.97, blue: 0.99))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var reportDateFields: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Từ ngày")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.34))

                DatePicker("", selection: $reportFromDate, displayedComponents: .date)
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .background(Color(red: 0.96, green: 0.97, blue: 0.99))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Đến ngày")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.34))

                DatePicker("", selection: $reportToDate, displayedComponents: .date)
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .background(Color(red: 0.96, green: 0.97, blue: 0.99))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var reportLoadButton: some View {
        Button {
            Task {
                await loadReport()
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "doc.text.magnifyingglass")
                Text(isReportLoading ? "Đang tải..." : "Tải báo cáo")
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
        .buttonStyle(.plain)
        .disabled(isReportLoading)
        .frame(width: 180)
    }

    private func metricGrid(isCompact: Bool, metrics: [DashboardMetric]) -> some View {
        LazyVGrid(columns: metricColumns(isCompact: isCompact), spacing: 16) {
            ForEach(metrics) { metric in
                MetricCard(metric: metric)
            }
        }
    }

    private func productsPanel(products: [ProductCardData], isCompact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionHeader(title: "Top performers", actionTitle: "Bar Chart")

            Chart(products) { product in
                BarMark(
                    x: .value("Doanh thu", product.revenueValue),
                    y: .value("Sản phẩm", product.name)
                )
                .cornerRadius(8)
                .foregroundStyle(product.accent)
            }
            .frame(height: CGFloat(max(products.count, 1)) * 56)
            .chartXAxis {
                AxisMarks(position: .bottom)
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .chartPlotStyle { content in
                content
                    .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            LazyVGrid(columns: metricColumns(isCompact: isCompact), spacing: 12) {
                ForEach(products) { product in
                    ProductCard(product: product)
                }
            }
        }
        .padding(22)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    @ViewBuilder
    private func salesTargetPanel(isCompact: Bool, data: DashboardData) -> some View {
        let monthTarget = 1_500_000_000.0
        let yearTarget = 18_000_000_000.0
        let monthlyProgress = min(max(data.overview.revenueRaw / monthTarget, 0), 1)
        let yearlyProgress = min(max(data.overview.revenueRaw / yearTarget, 0), 1)

        if isCompact {
            VStack(spacing: 16) {
                TargetChartCard(title: "Sales.Month", progress: monthlyProgress, actualValue: data.overview.revenuePretty, targetLabel: formatCurrency(monthTarget))
                TargetChartCard(title: "Sales.Year", progress: yearlyProgress, actualValue: data.overview.revenuePretty, targetLabel: formatCurrency(yearTarget))
            }
        } else {
            HStack(spacing: 16) {
                TargetChartCard(title: "Sales.Month", progress: monthlyProgress, actualValue: data.overview.revenuePretty, targetLabel: formatCurrency(monthTarget))
                TargetChartCard(title: "Sales.Year", progress: yearlyProgress, actualValue: data.overview.revenuePretty, targetLabel: formatCurrency(yearTarget))
            }
        }
    }

    @ViewBuilder
    private func bottomPanels(isCompact: Bool, data: DashboardData) -> some View {
        if isCompact {
            VStack(alignment: .leading, spacing: 16) {
                alertsPanel(items: inventoryAlerts(from: data))
                debtPanel(data: data.debts)
            }
        } else {
            HStack(alignment: .top, spacing: 16) {
                alertsPanel(items: inventoryAlerts(from: data))
                debtPanel(data: data.debts)
            }
        }
    }

    private func sectionHeader(title: String, actionTitle: String) -> some View {
        HStack {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Spacer()

            Text(actionTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
        }
    }

    private func alertsPanel(items: [FactoryAlert]) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionHeader(title: "Cảnh báo tồn kho", actionTitle: "Theo ERP")

            ForEach(items) { alert in
                AlertRow(alert: alert, shouldBlink: shouldBlinkCriticalAlerts)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func debtPanel(data: DashboardDebts) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionHeader(title: "Công nợ tổng hợp", actionTitle: "Tự động tính")

            ShiftTaskRow(title: "Công nợ khách hàng", owner: "Phải thu", due: data.customerDebt)
            ShiftTaskRow(title: "Công nợ nhà cung cấp", owner: "Phải trả", due: data.supplierDebt)
            ShiftTaskRow(title: "Cân đối ròng", owner: "Tổng hợp", due: data.netBalance)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func metricColumns(isCompact: Bool) -> [GridItem] {
        if isCompact {
            return [GridItem(.flexible())]
        }

        return [GridItem(.flexible()), GridItem(.flexible())]
    }

    private var loadingPanel: some View {
        VStack(spacing: 14) {
            ProgressView()
            Text("Đang tải dữ liệu dashboard...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var errorPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Không tải được dashboard")
                .font(.headline)
                .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))

            Text(errorMessage.isEmpty ? "Vui lòng thử lại sau." : errorMessage)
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
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var reportErrorPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Không tải được báo cáo")
                .font(.headline)
                .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))

            Text(reportErrorMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button("Tải lại báo cáo") {
                Task {
                    await loadReport()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var heroDescription: String {
        guard let data = dashboardData else {
            return "Đang đồng bộ dữ liệu doanh thu, tồn kho, công nợ và sản phẩm nổi bật từ ERP 1C."
        }

        return "Doanh thu hiện tại đạt \(data.overview.revenuePretty), với \(data.overview.orders) đơn hàng và \(data.overview.newCustomers) khách hàng mới."
    }

    private var reportHeroDescription: String {
        "Truy xuất trực tiếp các báo cáo HTML từ 1C theo `methodName`, ngày bắt đầu và ngày kết thúc ngay bên trong ứng dụng di động."
    }

    private var subtitleText: String {
        if selectedSection == .reports {
            return "Gọi `/api/reports/\(selectedReport.methodName)` với khoảng thời gian đã chọn"
        }

        return dashboardData.map { "Đồng bộ lúc \($0.lastSync)" } ?? "Dashboard điều hành ERP dành cho doanh nghiệp"
    }

    private var reportDateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter
    }

    private func dashboardMetrics(from data: DashboardData) -> [DashboardMetric] {
        [
            DashboardMetric(
                title: "Doanh thu",
                value: data.overview.revenuePretty,
                subtitle: revenueSubtitle(from: data.overview),
                delta: "\(data.overview.orders) đơn hàng",
                accent: revenueAccent(from: data.overview)
            ),
            DashboardMetric(
                title: "Khách hàng mới",
                value: "\(data.overview.newCustomers)",
                subtitle: "Khách hàng phát sinh",
                delta: "ERP đồng bộ",
                accent: Color(red: 0.13, green: 0.58, blue: 0.38)
            ),
            DashboardMetric(
                title: "Phải thu",
                value: data.debts.customerDebt,
                subtitle: "Công nợ khách hàng",
                delta: "Theo báo cáo nợ",
                accent: customerDebtAccent(from: data.debts)
            ),
            DashboardMetric(
                title: "Cân đối ròng",
                value: data.debts.netBalance,
                subtitle: "Phải thu trừ phải trả",
                delta: "Cập nhật realtime",
                accent: Color(red: 0.75, green: 0.21, blue: 0.18)
            )
        ]
    }

    private func topProductCards(from data: DashboardData) -> [ProductCardData] {
        if data.topProducts.isEmpty {
            return [
                ProductCardData(name: "Chưa có dữ liệu", detail: "Top sản phẩm sẽ hiển thị tại đây", revenueValue: 0, accent: Color(red: 0.03, green: 0.49, blue: 0.74))
            ]
        }

        return data.topProducts.enumerated().map { index, product in
            let revenueText = product.revenuePretty ?? product.revenue.map { formatCompactNumber($0) } ?? "Chưa có doanh thu"
            let quantityText = product.quantity.map { "SL: \(formatCompactNumber($0))" } ?? "SL chưa cập nhật"
            return ProductCardData(
                name: "\(index + 1). \(product.name)",
                detail: "\(revenueText) • \(quantityText)",
                revenueValue: product.revenue ?? 0,
                accent: productAccent(for: index)
            )
        }
    }

    private func inventoryAlerts(from data: DashboardData) -> [FactoryAlert] {
        if data.inventory.isEmpty {
            return [
                FactoryAlert(title: "Không có cảnh báo tồn kho", detail: "ERP chưa ghi nhận vật tư nào dưới ngưỡng.", level: "Ổn định", isCritical: false)
            ]
        }

        return data.inventory.map { item in
            FactoryAlert(
                title: item.label,
                detail: "Tồn hiện tại: \(item.value)",
                level: item.status,
                isCritical: item.value < 5
            )
        }
    }

    private func productAccent(for index: Int) -> Color {
        let palette: [Color] = [
            Color(red: 0.03, green: 0.49, blue: 0.74),
            Color(red: 0.13, green: 0.58, blue: 0.38),
            Color(red: 0.91, green: 0.56, blue: 0.16),
            Color(red: 0.75, green: 0.21, blue: 0.18)
        ]

        return palette[index % palette.count]
    }

    private func formatCompactNumber(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = value < 100 ? 2 : 0
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.numberStyle = .currency
        formatter.currencyCode = "VND"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private func revenueAccent(from overview: DashboardOverview) -> Color {
        guard let sevenDayAverageRaw = overview.sevenDayAverageRaw else {
            return Color(red: 0.03, green: 0.49, blue: 0.74)
        }

        return overview.revenueRaw > sevenDayAverageRaw ? Color(red: 0.13, green: 0.58, blue: 0.38) : Color(red: 0.03, green: 0.49, blue: 0.74)
    }

    private func revenueSubtitle(from overview: DashboardOverview) -> String {
        guard let average = overview.sevenDayAveragePretty else {
            return "Tổng doanh thu hiện tại"
        }

        return "TB 7 ngày: \(average)"
    }

    private func customerDebtAccent(from debts: DashboardDebts) -> Color {
        let customerDebt = currencyValue(from: debts.customerDebt)
        if customerDebt > 500_000_000 {
            return Color.orange
        }

        return Color(red: 0.91, green: 0.56, blue: 0.16)
    }

    private func currencyValue(from text: String) -> Double {
        let digits = text.filter { $0.isNumber }
        return Double(digits) ?? 0
    }

    @MainActor
    private func loadDashboard() async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            dashboardData = try await apiService.fetchDashboard()
            lastDashboardRefreshAt = Date()
        } catch is CancellationError {
            return
        } catch let error as APIServiceError {
            if dashboardData == nil {
                dashboardData = nil
            }
            errorMessage = error.localizedDescription
        } catch {
            if dashboardData == nil {
                dashboardData = nil
            }
            errorMessage = error.localizedDescription
        }
    }

    private var dashboardSubtitle: String {
        if let lastDashboardRefreshAt {
            return "Cập nhật lúc \(refreshTimeString(from: lastDashboardRefreshAt))"
        }

        return dashboardData.map { "Đồng bộ lúc \($0.lastSync)" } ?? "Dashboard điều hành ERP dành cho doanh nghiệp"
    }

    private func refreshTimeString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }

    @MainActor
    private func loadReport() async {
        isReportLoading = true
        reportErrorMessage = ""
        defer { isReportLoading = false }

        do {
            reportHTML = try await apiService.fetchReportHTML(
                methodName: selectedReport.methodName,
                from: reportFromDate,
                to: reportToDate
            )
        } catch is CancellationError {
            return
        } catch let error as APIServiceError {
            if reportHTML.isEmpty {
                reportHTML = ""
            }
            reportErrorMessage = error.localizedDescription
        } catch {
            if reportHTML.isEmpty {
                reportHTML = ""
            }
            reportErrorMessage = error.localizedDescription
        }
    }
}

private enum DashboardSection: String, CaseIterable, Identifiable {
    case overview
    case production
    case quality
    case maintenance
    case inventory
    case reports

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview:
            return "Tổng quan"
        case .production:
            return "Sản xuất"
        case .quality:
            return "Chất lượng"
        case .maintenance:
            return "Bảo trì"
        case .inventory:
            return "Kho vận"
        case .reports:
            return "Báo cáo"
        }
    }

    var systemImage: String {
        switch self {
        case .overview:
            return "square.grid.2x2.fill"
        case .production:
            return "gearshape.2.fill"
        case .quality:
            return "checkmark.seal.fill"
        case .maintenance:
            return "wrench.and.screwdriver.fill"
        case .inventory:
            return "shippingbox.fill"
        case .reports:
            return "chart.bar.fill"
        }
    }
}

private enum ReportOption: String, CaseIterable, Identifiable {
    case sales = "SalesRP"
    case purchases = "report"
    case services = "DichVuRP"
    case production = "SanXuatRP"
    case invoiceCount = "InMonth"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sales:
            return "Xuất kho bán hàng"
        case .purchases:
            return "Xuất kho mua hàng"
        case .services:
            return "Đơn hàng dịch vụ"
        case .production:
            return "Đơn hàng sản xuất"
        case .invoiceCount:
            return "Số hóa đơn trong tháng"
        }
    }

    var methodName: String {
        rawValue
    }
}

private struct DashboardMetric: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let subtitle: String
    let delta: String
    let accent: Color
}

private struct ProductCardData: Identifiable {
    let id = UUID()
    let name: String
    let detail: String
    let revenueValue: Double
    let accent: Color
}

private struct FactoryAlert: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let level: String
    let isCritical: Bool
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

                Circle()
                    .fill(metric.accent.opacity(0.16))
                    .frame(width: 38, height: 38)
                    .overlay {
                        Circle()
                            .fill(metric.accent)
                            .frame(width: 12, height: 12)
                    }
            }

            Text(metric.value)
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Text(metric.subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(metric.delta)
                .font(.footnote.weight(.bold))
                .foregroundStyle(metric.accent)
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

private struct ProductCard: View {
    let product: ProductCardData

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(product.name)
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    Text(product.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Circle()
                    .fill(product.accent.opacity(0.16))
                    .frame(width: 38, height: 38)
                    .overlay {
                        Circle()
                            .fill(product.accent)
                            .frame(width: 12, height: 12)
                    }
            }
        }
        .padding(18)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct AlertRow: View {
    let alert: FactoryAlert
    let shouldBlink: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(alert.isCritical ? Color.red.opacity(0.16) : Color(red: 0.98, green: 0.92, blue: 0.87))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: "bell.badge.fill")
                        .foregroundStyle(alert.isCritical ? .red : Color(red: 0.78, green: 0.39, blue: 0.13))
                }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(alert.title)
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    Spacer()

                    Text(alert.level)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(alert.isCritical ? .red : Color(red: 0.78, green: 0.39, blue: 0.13))
                }

                Text(alert.detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
            }
        }
        .padding(16)
        .background(alert.isCritical ? Color.red.opacity(0.07) : Color(red: 0.99, green: 0.98, blue: 0.96))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .opacity(alert.isCritical && shouldBlink ? 0.5 : 1.0)
    }
}

private struct ShiftTaskRow: View {
    let title: String
    let owner: String
    let due: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(red: 0.89, green: 0.94, blue: 0.99))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: "calendar.badge.clock")
                        .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                }

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Text(owner)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(due)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
        }
        .padding(.vertical, 8)
    }
}

private struct HeroInsight: View {
    let title: String
    let value: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.white.opacity(0.7))

            Text(value)
                .font(.title.bold())
                .foregroundStyle(.white)

            Text(detail)
                .font(.caption)
                .foregroundStyle(Color.white.opacity(0.82))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct StatusPill: View {
    let title: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)

            Text(title)
                .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.92))
        .foregroundStyle(Color(red: 0.12, green: 0.20, blue: 0.32))
        .clipShape(Capsule())
    }
}

private struct TargetChartCard: View {
    let title: String
    let progress: Double
    let actualValue: String
    let targetLabel: String

    private var chartData: [TargetSegment] {
        [
            TargetSegment(label: "Đạt", value: max(progress, 0.001), color: Color(red: 0.13, green: 0.58, blue: 0.38)),
            TargetSegment(label: "Còn lại", value: max(1 - progress, 0.001), color: Color(red: 0.85, green: 0.89, blue: 0.94))
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Chart(chartData) { item in
                SectorMark(
                    angle: .value("Tỷ lệ", item.value),
                    innerRadius: .ratio(0.62),
                    angularInset: 2
                )
                .foregroundStyle(item.color)
            }
            .frame(height: 180)

            Text("Đạt \(Int(progress * 100))% mục tiêu")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 0.13, green: 0.58, blue: 0.38))

            Text("Thực tế: \(actualValue)")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("Mục tiêu: \(targetLabel)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

private struct TargetSegment: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    let color: Color
}

private struct EmptyReportState: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.richtext")
                .font(.system(size: 36))
                .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))

            Text("Chưa tải báo cáo")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Text("Chọn loại báo cáo, khoảng ngày và nhấn Tải báo cáo để lấy HTML từ hệ thống 1C.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct ReportWebView: UIViewRepresentable {
    let html: String

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.scrollView.showsHorizontalScrollIndicator = true
        webView.scrollView.showsVerticalScrollIndicator = true
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.loadHTMLString(htmlDocument, baseURL: nil)
    }

    private var htmlDocument: String {
        """
        <html>
        <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
        <style>
        body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; margin: 0; padding: 12px; color: #1f2937; background: #ffffff; }
        table { width: 100%; border-collapse: collapse; font-size: 12px; }
        th { background: #e8eef7; position: sticky; top: 0; }
        th, td { border: 1px solid #d1d5db; padding: 6px; }
        h3 { margin: 0 0 12px 0; font-size: 18px; }
        </style>
        </head>
        <body>
        \(html)
        </body>
        </html>
        """
    }
}

#Preview {
    HomeView { }
}
