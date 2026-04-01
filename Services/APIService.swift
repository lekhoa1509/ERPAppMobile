//
//  APIService.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import Foundation
import Network
import Observation
import SwiftUI

protocol APIServiceProtocol {
    func login(username: String, password: String) async throws -> String
    func fetchDashboard() async throws -> DashboardData
    func fetchReport(type: ReportType, from: Date, to: Date) async throws -> ReportDocument
    func fetchOrderList() async throws -> [DemoSalesOrder]
    func fetchCustomers() async throws -> [Customer]
    func fetchInventoryStocks() async throws -> [InventoryStockItem]
    func fetchWarehouseTransactions() async throws -> [WarehouseTransaction]
    func fetchProductCatalog() async -> [DemoProduct]
    func createOrder(_ draft: SalesOrderDraft) async throws -> CreatedOrderResult
}

struct APIService: APIServiceProtocol {
    func login(username: String, password: String) async throws -> String {
        try await Task.sleep(for: .milliseconds(450))

        let normalizedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normalizedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalizedUsername.isEmpty, !normalizedPassword.isEmpty else {
            throw APIServiceError.invalidCredentials
        }

        let validAccounts = [
            ("demo", "123456"),
            ("admin", "123456"),
            ("planner", "123456")
        ]

        guard validAccounts.contains(where: { $0.0 == normalizedUsername && $0.1 == normalizedPassword }) else {
            throw APIServiceError.invalidCredentials
        }

        return "demo.jwt.\(normalizedUsername).token"
    }

    func fetchDashboard() async throws -> DashboardData {
        try await Task.sleep(for: .milliseconds(650))

        return DashboardData(
            summary: DashboardSummary(
                plantStatus: "Nhà máy ổn định",
                activeShift: "2",
                lastSyncLabel: "Đồng bộ 2 phút trước"
            ),
            metrics: [
                DashboardMetric(
                    title: "Doanh thu hôm nay",
                    value: currencyString(for: 186_500_000),
                    subtitle: "Tăng 12% so với trung bình tuần",
                    iconName: "arrow.up.right.circle.fill",
                    tone: .positive
                ),
                DashboardMetric(
                    title: "Đơn hàng chờ xử lý",
                    value: "18 đơn",
                    subtitle: "6 đơn cần duyệt trong 2 giờ tới",
                    iconName: "clock.badge.exclamationmark.fill",
                    tone: .warning
                ),
                DashboardMetric(
                    title: "Kế hoạch hoàn thành",
                    value: "87%",
                    subtitle: "3 tổ đang vượt năng suất mục tiêu",
                    iconName: "chart.bar.fill",
                    tone: .accent
                ),
                DashboardMetric(
                    title: "Cảnh báo chất lượng",
                    value: "2 cảnh báo",
                    subtitle: "Ưu tiên kiểm tra tổ ép nhựa",
                    iconName: "exclamationmark.triangle.fill",
                    tone: .critical
                )
            ],
            inventoryAlerts: [
                InventoryAlert(itemName: "Nhựa ABS hạt", remainingQuantity: 4, unit: "bao", message: "Dưới ngưỡng an toàn, cần lên lệnh nhập bổ sung.", severity: .critical),
                InventoryAlert(itemName: "Bộ vít M4", remainingQuantity: 12, unit: "hộp", message: "Tồn kho thấp trong 2 ngày tới.", severity: .warning),
                InventoryAlert(itemName: "Tem QR kiểm định", remainingQuantity: 28, unit: "cuộn", message: "Đủ dùng cho ca hiện tại.", severity: .normal)
            ],
            topProducts: [
                TopProduct(name: "Tổ lắp ráp A", quantity: 168, accentColor: Color(red: 0.12, green: 0.48, blue: 0.72)),
                TopProduct(name: "Tổ đóng gói", quantity: 142, accentColor: Color(red: 0.17, green: 0.61, blue: 0.39)),
                TopProduct(name: "Tổ ép nhựa", quantity: 126, accentColor: Color(red: 0.92, green: 0.54, blue: 0.15))
            ]
        )
    }

    func fetchReport(type: ReportType, from: Date, to: Date) async throws -> ReportDocument {
        try await Task.sleep(for: .milliseconds(520))

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "dd/MM/yyyy"

        let rows = reportRows(for: type)
        let htmlRows = rows.map { row in
            """
            <tr>
                <td>\(row[0])</td>
                <td>\(row[1])</td>
                <td>\(row[2])</td>
                <td>\(row[3])</td>
            </tr>
            """
        }.joined()

        let html = """
        <h3>\(type.title)</h3>
        <p>Kỳ báo cáo từ \(formatter.string(from: from)) đến \(formatter.string(from: to))</p>
        <table>
            <thead>
                <tr>
                    <th>Mã</th>
                    <th>Nội dung</th>
                    <th>Số lượng</th>
                    <th>Trạng thái</th>
                </tr>
            </thead>
            <tbody>
                \(htmlRows)
            </tbody>
        </table>
        """

        return ReportDocument(
            title: type.title,
            html: html,
            generatedAt: Date(),
            highlights: [
                ReportHighlight(title: "Kỳ báo cáo", value: "\(formatter.string(from: from)) - \(formatter.string(from: to))"),
                ReportHighlight(title: "Bản ghi", value: "\(rows.count) dòng"),
                ReportHighlight(title: "Nguồn", value: "Fake API demo")
            ]
        )
    }

    func fetchProductCatalog() async -> [DemoProduct] {
        [
            DemoProduct(
                code: "SP-001",
                name: "Vỏ nhựa điều khiển",
                unit: "bộ",
                unitPrice: 185_000,
                details: [
                    ProductDetail(code: "ABS-TRANG", name: "ABS trắng tiêu chuẩn", note: "Dùng cho line OEM phổ thông", surcharge: 0),
                    ProductDetail(code: "ABS-NHAM", name: "ABS nhám chống trầy", note: "Ưu tiên khách hàng premium", surcharge: 18_000)
                ],
                promoCodes: [
                    PromoCode(code: "KM5", title: "Giảm trực tiếp 5.000đ", discountAmount: 5_000),
                    PromoCode(code: "BUNDLE12", title: "Combo điều khiển giảm 12.000đ", discountAmount: 12_000)
                ]
            ),
            DemoProduct(
                code: "SP-002",
                name: "Cụm cảm biến nhiệt",
                unit: "bộ",
                unitPrice: 245_000,
                details: [
                    ProductDetail(code: "NTC-01", name: "Đầu dò NTC chuẩn", note: "Dải nhiệt 0-120°C", surcharge: 0),
                    ProductDetail(code: "NTC-02", name: "Đầu dò NTC chống ẩm", note: "Dùng cho môi trường ẩm", surcharge: 22_000)
                ],
                promoCodes: [
                    PromoCode(code: "SENSOR10", title: "Khuyến mãi cảm biến 10.000đ", discountAmount: 10_000)
                ]
            ),
            DemoProduct(
                code: "SP-003",
                name: "Bảng mạch nguồn",
                unit: "cái",
                unitPrice: 315_000,
                details: [
                    ProductDetail(code: "PCB-220", name: "Bản 220V", note: "Phù hợp thị trường nội địa", surcharge: 0),
                    ProductDetail(code: "PCB-110", name: "Bản 110V export", note: "Dành cho đơn xuất khẩu", surcharge: 35_000)
                ],
                promoCodes: [
                    PromoCode(code: "PCB20", title: "Ưu đãi mạch nguồn 20.000đ", discountAmount: 20_000)
                ]
            ),
            DemoProduct(
                code: "SP-004",
                name: "Module đóng gói",
                unit: "thùng",
                unitPrice: 560_000,
                details: [
                    ProductDetail(code: "PACK-STD", name: "Bộ đóng gói tiêu chuẩn", note: "Dùng cho hàng bán lẻ", surcharge: 0),
                    ProductDetail(code: "PACK-EXPORT", name: "Bộ đóng gói xuất khẩu", note: "Bổ sung tem và xốp bảo vệ", surcharge: 48_000)
                ],
                promoCodes: [
                    PromoCode(code: "EXPORT30", title: "Khuyến mãi xuất khẩu 30.000đ", discountAmount: 30_000),
                    PromoCode(code: "BOX15", title: "Giảm chi phí bao bì 15.000đ", discountAmount: 15_000)
                ]
            )
        ]
    }

    func fetchOrderList() async throws -> [DemoSalesOrder] {
        try await Task.sleep(for: .milliseconds(400))

        return [
            DemoSalesOrder(
                orderNumber: "SO-100231",
                customerName: "Diamond Contract",
                projectName: "SO-000001",
                referenceCode: "PO-DC-0425",
                createdDate: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date(),
                totalAmount: 23_060_850,
                totalUnits: 42,
                status: .approved,
                itemCount: 4,
                priority: .strategic,
                notes: "Ưu tiên giao đợt đầu cho khách hàng chiến lược.",
                items: sampleOrderItems(),
                isOfflinePending: false
            ),
            DemoSalesOrder(
                orderNumber: "SO-100198",
                customerName: "Nhà máy Củ Chi",
                projectName: "SO-000198",
                referenceCode: "NB-CC-117",
                createdDate: Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date(),
                totalAmount: 8_450_000,
                totalUnits: 16,
                status: .draft,
                itemCount: 3,
                priority: .normal,
                notes: "Đơn cấp bổ sung cho line lắp ráp ca tối.",
                items: Array(sampleOrderItems().prefix(2)),
                isOfflinePending: false
            ),
            DemoSalesOrder(
                orderNumber: "SO-100176",
                customerName: "Dự án OEM miền Trung",
                projectName: "OEM-MT-301",
                referenceCode: "OEM-MT-301",
                createdDate: Calendar.current.date(byAdding: .day, value: -4, to: Date()) ?? Date(),
                totalAmount: 15_780_000,
                totalUnits: 29,
                status: .processing,
                itemCount: 5,
                priority: .urgent,
                notes: "Theo dõi sát lịch giao vì liên quan batch xuất khẩu.",
                items: Array(sampleOrderItems().suffix(2)),
                isOfflinePending: false
            )
        ]
    }

    func fetchCustomers() async throws -> [Customer] {
        try await Task.sleep(for: .milliseconds(420))

        return [
            Customer(
                code: "CUS-001",
                name: "Diamond Contract",
                group: .vip,
                phone: "0909 321 456",
                email: "purchasing@diamond-contract.vn",
                address: "KCN Tân Bình, TP.HCM",
                taxCode: "0301234567",
                debtAmount: 420_000_000,
                creditLimit: 800_000_000,
                lastOrderDate: Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date(),
                lastOrderValue: 230_608_50,
                contactName: "Nguyễn Phạm Minh Đức",
                status: .active,
                notes: "Khách hàng chiến lược, ưu tiên xử lý đơn gấp và giao từng phần.",
                recentOrders: [
                    CustomerOrderSnapshot(orderNumber: "SO-100231", date: Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date(), totalAmount: 23_060_850, statusTitle: "Approved"),
                    CustomerOrderSnapshot(orderNumber: "SO-100140", date: Calendar.current.date(byAdding: .day, value: -12, to: Date()) ?? Date(), totalAmount: 14_220_000, statusTitle: "Processing")
                ]
            ),
            Customer(
                code: "CUS-002",
                name: "Nhà máy Củ Chi",
                group: .internalPartner,
                phone: "0918 221 889",
                email: "supply.cc@factory.vn",
                address: "Củ Chi, TP.HCM",
                taxCode: "N/A",
                debtAmount: 85_000_000,
                creditLimit: 250_000_000,
                lastOrderDate: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date(),
                lastOrderValue: 8_450_000,
                contactName: "Trần Duy Tân",
                status: .active,
                notes: "Đơn cấp nội bộ, thường yêu cầu giao trong ngày.",
                recentOrders: [
                    CustomerOrderSnapshot(orderNumber: "SO-100198", date: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date(), totalAmount: 8_450_000, statusTitle: "Draft")
                ]
            ),
            Customer(
                code: "CUS-003",
                name: "Dự án OEM miền Trung",
                group: .project,
                phone: "0933 678 901",
                email: "oem.mt@partner.vn",
                address: "Đà Nẵng",
                taxCode: "0407654321",
                debtAmount: 610_000_000,
                creditLimit: 900_000_000,
                lastOrderDate: Calendar.current.date(byAdding: .day, value: -5, to: Date()) ?? Date(),
                lastOrderValue: 15_780_000,
                contactName: "Lê Quốc Hải",
                status: .watchlist,
                notes: "Cần theo dõi công nợ và xác nhận lịch giao trước khi chốt đơn mới.",
                recentOrders: [
                    CustomerOrderSnapshot(orderNumber: "SO-100176", date: Calendar.current.date(byAdding: .day, value: -5, to: Date()) ?? Date(), totalAmount: 15_780_000, statusTitle: "Processing"),
                    CustomerOrderSnapshot(orderNumber: "SO-100091", date: Calendar.current.date(byAdding: .day, value: -22, to: Date()) ?? Date(), totalAmount: 42_350_000, statusTitle: "Approved")
                ]
            ),
            Customer(
                code: "CUS-004",
                name: "An Phát Retail",
                group: .retail,
                phone: "0981 555 228",
                email: "ops@anphat-retail.vn",
                address: "Bình Dương",
                taxCode: "3709988776",
                debtAmount: 0,
                creditLimit: 150_000_000,
                lastOrderDate: Calendar.current.date(byAdding: .day, value: -14, to: Date()) ?? Date(),
                lastOrderValue: 4_890_000,
                contactName: "Phạm Bảo Trân",
                status: .inactive,
                notes: "Khách hàng bán lẻ, tần suất mua thấp.",
                recentOrders: [
                    CustomerOrderSnapshot(orderNumber: "SO-099820", date: Calendar.current.date(byAdding: .day, value: -14, to: Date()) ?? Date(), totalAmount: 4_890_000, statusTitle: "Approved")
                ]
            )
        ]
    }

    func fetchInventoryStocks() async throws -> [InventoryStockItem] {
        try await Task.sleep(for: .milliseconds(360))

        return [
            InventoryStockItem(code: "MAT-001", name: "Nhựa ABS hạt", warehouse: "Main", availableQuantity: 4, reorderPoint: 12, unit: "bao", status: .critical, lastUpdated: "08:45", note: "Cần lên phiếu mua bổ sung trong ngày."),
            InventoryStockItem(code: "MAT-002", name: "Bộ vít M4", warehouse: "Main", availableQuantity: 12, reorderPoint: 20, unit: "hộp", status: .warning, lastUpdated: "09:10", note: "Tiêu hao tăng do line lắp ráp A."),
            InventoryStockItem(code: "FG-014", name: "Module đóng gói", warehouse: "Production", availableQuantity: 56, reorderPoint: 30, unit: "thùng", status: .healthy, lastUpdated: "09:20", note: "Đủ đáp ứng kế hoạch 2 ngày."),
            InventoryStockItem(code: "MAT-019", name: "Tem QR kiểm định", warehouse: "Production", availableQuantity: 28, reorderPoint: 15, unit: "cuộn", status: .healthy, lastUpdated: "08:35", note: "Theo dõi bổ sung theo tuần.")
        ]
    }

    func fetchWarehouseTransactions() async throws -> [WarehouseTransaction] {
        try await Task.sleep(for: .milliseconds(380))

        return [
            WarehouseTransaction(documentNumber: "NK-240318-01", title: "Nhập nhựa ABS hạt", type: .receipt, fromWarehouse: "Nhà cung cấp", toWarehouse: "Main", lineCount: 3, operatorName: "Lê Tuấn Anh", timeLabel: "08:30"),
            WarehouseTransaction(documentNumber: "XK-240318-05", title: "Xuất vật tư cho line A", type: .issue, fromWarehouse: "Main", toWarehouse: "Production", lineCount: 5, operatorName: "Nguyễn Gia Huy", timeLabel: "09:15"),
            WarehouseTransaction(documentNumber: "CK-240318-02", title: "Chuyển kho thành phẩm", type: .transfer, fromWarehouse: "Production", toWarehouse: "Finished Goods", lineCount: 2, operatorName: "Trần Quốc Bảo", timeLabel: "10:05")
        ]
    }

    func createOrder(_ draft: SalesOrderDraft) async throws -> CreatedOrderResult {
        try await Task.sleep(for: .milliseconds(700))

        guard !draft.customerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw APIServiceError.invalidOrder("Cần nhập tên khách hàng hoặc phòng ban nhận hàng.")
        }

        guard !draft.items.isEmpty else {
            throw APIServiceError.invalidOrder("Đơn hàng phải có ít nhất một mặt hàng.")
        }

        let total = draft.items.reduce(0) { $0 + $1.lineTotal }
        let orderNumber = "SO-\(Int.random(in: 1200 ... 8999))"

        return CreatedOrderResult(
            orderNumber: orderNumber,
            submittedAt: Date(),
            totalAmount: total,
            approvalNote: "Đơn demo đã được gửi sang luồng duyệt nội bộ."
        )
    }

    private func reportRows(for type: ReportType) -> [[String]] {
        switch type {
        case .sales:
            return [
                ["DH-1021", "Xuất hàng miền Nam", "42", "Đã duyệt"],
                ["DH-1022", "Bổ sung đại lý cấp 1", "18", "Chờ xuất kho"],
                ["DH-1023", "Khách dự án OEM", "27", "Đang chuẩn bị"]
            ]
        case .production:
            return [
                ["LSX-220", "Lắp ráp ca sáng", "168", "Đúng tiến độ"],
                ["LSX-221", "Ép nhựa module", "126", "Cần kiểm tra"],
                ["LSX-222", "Đóng gói xuất kho", "142", "Ổn định"]
            ]
        case .service:
            return [
                ["DV-310", "Bảo trì dây chuyền A", "5", "Đang xử lý"],
                ["DV-311", "Hiệu chuẩn cảm biến", "9", "Đã hoàn tất"],
                ["DV-312", "Kiểm tra lỗi công đoạn", "3", "Đang xử lý"]
            ]
        case .purchases:
            return [
                ["MH-501", "Nhựa ABS hạt", "12", "Đang giao"],
                ["MH-502", "Vít M4", "28", "Đã nhập"],
                ["MH-503", "Thùng carton", "16", "Chờ duyệt"]
            ]
        }
    }

    private func sampleOrderItems() -> [SalesOrderItem] {
        let catalog = fetchProductCatalogSync()
        guard
            let productA = catalog.first,
            let productB = catalog.dropFirst().first,
            let detailA = productA.details.first,
            let detailB = productB.details.last
        else {
            return []
        }

        return [
            SalesOrderItem(product: productA, detail: detailA, promoCode: productA.promoCodes.first, quantity: 12),
            SalesOrderItem(product: productB, detail: detailB, promoCode: nil, quantity: 8)
        ]
    }

    private func fetchProductCatalogSync() -> [DemoProduct] {
        [
            DemoProduct(
                code: "SP-001",
                name: "Vỏ nhựa điều khiển",
                unit: "bộ",
                unitPrice: 185_000,
                details: [
                    ProductDetail(code: "ABS-TRANG", name: "ABS trắng tiêu chuẩn", note: "Dùng cho line OEM phổ thông", surcharge: 0),
                    ProductDetail(code: "ABS-NHAM", name: "ABS nhám chống trầy", note: "Ưu tiên khách hàng premium", surcharge: 18_000)
                ],
                promoCodes: [
                    PromoCode(code: "KM5", title: "Giảm trực tiếp 5.000đ", discountAmount: 5_000),
                    PromoCode(code: "BUNDLE12", title: "Combo điều khiển giảm 12.000đ", discountAmount: 12_000)
                ]
            ),
            DemoProduct(
                code: "SP-002",
                name: "Cụm cảm biến nhiệt",
                unit: "bộ",
                unitPrice: 245_000,
                details: [
                    ProductDetail(code: "NTC-01", name: "Đầu dò NTC chuẩn", note: "Dải nhiệt 0-120°C", surcharge: 0),
                    ProductDetail(code: "NTC-02", name: "Đầu dò NTC chống ẩm", note: "Dùng cho môi trường ẩm", surcharge: 22_000)
                ],
                promoCodes: [
                    PromoCode(code: "SENSOR10", title: "Khuyến mãi cảm biến 10.000đ", discountAmount: 10_000)
                ]
            ),
            DemoProduct(
                code: "SP-003",
                name: "Bảng mạch nguồn",
                unit: "cái",
                unitPrice: 315_000,
                details: [
                    ProductDetail(code: "PCB-220", name: "Bản 220V", note: "Phù hợp thị trường nội địa", surcharge: 0),
                    ProductDetail(code: "PCB-110", name: "Bản 110V export", note: "Dành cho đơn xuất khẩu", surcharge: 35_000)
                ],
                promoCodes: [
                    PromoCode(code: "PCB20", title: "Ưu đãi mạch nguồn 20.000đ", discountAmount: 20_000)
                ]
            ),
            DemoProduct(
                code: "SP-004",
                name: "Module đóng gói",
                unit: "thùng",
                unitPrice: 560_000,
                details: [
                    ProductDetail(code: "PACK-STD", name: "Bộ đóng gói tiêu chuẩn", note: "Dùng cho hàng bán lẻ", surcharge: 0),
                    ProductDetail(code: "PACK-EXPORT", name: "Bộ đóng gói xuất khẩu", note: "Bổ sung tem và xốp bảo vệ", surcharge: 48_000)
                ],
                promoCodes: [
                    PromoCode(code: "EXPORT30", title: "Khuyến mãi xuất khẩu 30.000đ", discountAmount: 30_000),
                    PromoCode(code: "BOX15", title: "Giảm chi phí bao bì 15.000đ", discountAmount: 15_000)
                ]
            )
        ]
    }

    private func currencyString(for value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.numberStyle = .currency
        formatter.currencyCode = "VND"
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "\(Int(value)) đ"
    }
}

enum APIServiceError: LocalizedError {
    case invalidCredentials
    case invalidOrder(String)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Sai tài khoản demo. Dùng `demo / 123456` để đăng nhập."
        case .invalidOrder(let message):
            return message
        }
    }
}

enum AppRole: String, CaseIterable, Identifiable {
    case warehouseStaff
    case manager

    var id: String { rawValue }

    var title: String {
        switch self {
        case .warehouseStaff:
            return "Warehouse Staff"
        case .manager:
            return "Manager"
        }
    }

    var subtitle: String {
        switch self {
        case .warehouseStaff:
            return "Tác nghiệp kho"
        case .manager:
            return "Điều hành và duyệt"
        }
    }
}

struct DashboardData {
    let summary: DashboardSummary
    let metrics: [DashboardMetric]
    let inventoryAlerts: [InventoryAlert]
    let topProducts: [TopProduct]
}

struct DashboardSummary {
    let plantStatus: String
    let activeShift: String
    let lastSyncLabel: String
}

struct DashboardMetric: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let subtitle: String
    let iconName: String
    let tone: MetricTone
}

enum MetricTone {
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
            return Color(red: 0.12, green: 0.48, blue: 0.72)
        }
    }
}

struct InventoryAlert: Identifiable {
    let id = UUID()
    let itemName: String
    let remainingQuantity: Int
    let unit: String
    let message: String
    let severity: AlertSeverity
}

enum AlertSeverity {
    case normal
    case warning
    case critical

    var color: Color {
        switch self {
        case .normal:
            return Color(red: 0.17, green: 0.61, blue: 0.39)
        case .warning:
            return Color(red: 0.92, green: 0.54, blue: 0.15)
        case .critical:
            return Color(red: 0.82, green: 0.24, blue: 0.18)
        }
    }
}

struct TopProduct: Identifiable {
    let id = UUID()
    let name: String
    let quantity: Int
    let accentColor: Color
}

enum ReportType: String, CaseIterable, Identifiable {
    case sales
    case purchases
    case service
    case production

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sales:
            return "Báo cáo bán hàng"
        case .purchases:
            return "Báo cáo mua hàng"
        case .service:
            return "Báo cáo dịch vụ"
        case .production:
            return "Báo cáo sản xuất"
        }
    }

    var subtitle: String {
        switch self {
        case .sales:
            return "Theo dõi đơn xuất và trạng thái xử lý"
        case .purchases:
            return "Tổng hợp kế hoạch nhập vật tư"
        case .service:
            return "Theo dõi phiếu dịch vụ nội bộ"
        case .production:
            return "Tiến độ lệnh sản xuất theo tổ"
        }
    }
}

struct ReportDocument {
    let title: String
    let html: String
    let generatedAt: Date
    let highlights: [ReportHighlight]
}

struct ReportHighlight: Identifiable {
    let id = UUID()
    let title: String
    let value: String
}

struct DemoProduct: Identifiable, Hashable {
    let id = UUID()
    let code: String
    let name: String
    let unit: String
    let unitPrice: Double
    let details: [ProductDetail]
    let promoCodes: [PromoCode]
}

struct ProductDetail: Identifiable, Hashable {
    let id = UUID()
    let code: String
    let name: String
    let note: String
    let surcharge: Double
}

struct PromoCode: Identifiable, Hashable {
    let id = UUID()
    let code: String
    let title: String
    let discountAmount: Double
}

struct SalesOrderItem: Identifiable {
    let id = UUID()
    let product: DemoProduct
    let detail: ProductDetail
    let promoCode: PromoCode?
    let quantity: Int

    var lineTotal: Double {
        let baseAmount = Double(quantity) * (product.unitPrice + detail.surcharge)
        let discount = Double(quantity) * (promoCode?.discountAmount ?? 0)
        return max(baseAmount - discount, 0)
    }
}

struct SalesOrderDraft {
    let customerName: String
    let projectName: String
    let deliveryDate: Date
    let priority: OrderPriority
    let notes: String
    let items: [SalesOrderItem]
}

struct CreatedOrderResult {
    let orderNumber: String
    let submittedAt: Date
    let totalAmount: Double
    let approvalNote: String
}

struct DemoSalesOrder: Identifiable {
    let id = UUID()
    let orderNumber: String
    let customerName: String
    let projectName: String
    let referenceCode: String
    let createdDate: Date
    let totalAmount: Double
    let totalUnits: Int
    let status: DemoSalesOrderStatus
    let itemCount: Int
    let priority: OrderPriority
    let notes: String
    let items: [SalesOrderItem]
    let isOfflinePending: Bool
}

struct OfflineSalesOrderRecord: Codable, Identifiable {
    let id: UUID
    let orderNumber: String
    let customerName: String
    let projectName: String
    let referenceCode: String
    let createdDate: Date
    let totalAmount: Double
    let totalUnits: Int
    let itemCount: Int
    let priority: String
    let notes: String

    func asDemoSalesOrder() -> DemoSalesOrder {
        DemoSalesOrder(
            orderNumber: orderNumber,
            customerName: customerName,
            projectName: projectName,
            referenceCode: referenceCode,
            createdDate: createdDate,
            totalAmount: totalAmount,
            totalUnits: totalUnits,
            status: .draft,
            itemCount: itemCount,
            priority: OrderPriority(rawValue: priority) ?? .normal,
            notes: notes,
            items: [],
            isOfflinePending: true
        )
    }
}

final class OfflineOrderQueueStore {
    static let shared = OfflineOrderQueueStore()

    private let storageKey = "offline_order_queue"

    private init() { }

    func loadRecords() -> [OfflineSalesOrderRecord] {
        guard
            let data = UserDefaults.standard.data(forKey: storageKey),
            let records = try? JSONDecoder().decode([OfflineSalesOrderRecord].self, from: data)
        else {
            return []
        }

        return records
    }

    func enqueue(
        customerName: String,
        projectName: String,
        referenceCode: String,
        createdDate: Date,
        priority: OrderPriority,
        notes: String,
        items: [SalesOrderItem]
    ) -> OfflineSalesOrderRecord {
        let record = OfflineSalesOrderRecord(
            id: UUID(),
            orderNumber: "OFF-\(Int.random(in: 2000 ... 8999))",
            customerName: customerName,
            projectName: projectName,
            referenceCode: referenceCode,
            createdDate: createdDate,
            totalAmount: items.reduce(0) { $0 + $1.lineTotal },
            totalUnits: items.reduce(0) { $0 + $1.quantity },
            itemCount: items.count,
            priority: priority.rawValue,
            notes: notes
        )

        var records = loadRecords()
        records.insert(record, at: 0)
        save(records)
        return record
    }

    func removeAll() {
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    func syncAll() async throws -> [DemoSalesOrder] {
        let records = loadRecords()
        guard !records.isEmpty else { return [] }

        try await Task.sleep(for: .milliseconds(750))
        removeAll()
        return records.map { record in
            DemoSalesOrder(
                orderNumber: "SO-\(Int.random(in: 9100 ... 9999))",
                customerName: record.customerName,
                projectName: record.projectName,
                referenceCode: record.referenceCode,
                createdDate: Date(),
                totalAmount: record.totalAmount,
                totalUnits: record.totalUnits,
                status: .processing,
                itemCount: record.itemCount,
                priority: OrderPriority(rawValue: record.priority) ?? .normal,
                notes: "\(record.notes) • Đã sync từ offline queue",
                items: [],
                isOfflinePending: false
            )
        }
    }

    private func save(_ records: [OfflineSalesOrderRecord]) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
}

struct StoredSalesOrderDraft: Codable {
    let customerName: String
    let projectName: String
    let referenceCode: String
    let deliveryDate: Date
    let priority: String
    let notes: String
    let items: [StoredSalesOrderDraftItem]
    let savedAt: Date
}

struct StoredSalesOrderDraftItem: Codable {
    let productCode: String
    let detailCode: String
    let promoCode: String?
    let quantity: Int
}

final class SalesOrderDraftStore {
    static let shared = SalesOrderDraftStore()

    private let storageKey = "pending_sales_order_draft"

    private init() { }

    func saveDraft(
        customerName: String,
        projectName: String,
        referenceCode: String,
        deliveryDate: Date,
        priority: OrderPriority,
        notes: String,
        items: [SalesOrderItem]
    ) {
        let draft = StoredSalesOrderDraft(
            customerName: customerName,
            projectName: projectName,
            referenceCode: referenceCode,
            deliveryDate: deliveryDate,
            priority: priority.rawValue,
            notes: notes,
            items: items.map {
                StoredSalesOrderDraftItem(
                    productCode: $0.product.code,
                    detailCode: $0.detail.code,
                    promoCode: $0.promoCode?.code,
                    quantity: $0.quantity
                )
            },
            savedAt: Date()
        )

        guard let data = try? JSONEncoder().encode(draft) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    func loadDraft() -> StoredSalesOrderDraft? {
        guard
            let data = UserDefaults.standard.data(forKey: storageKey),
            let draft = try? JSONDecoder().decode(StoredSalesOrderDraft.self, from: data)
        else {
            return nil
        }

        return draft
    }

    func clearDraft() {
        UserDefaults.standard.removeObject(forKey: storageKey)
    }
}

@MainActor
@Observable
final class ConnectivityMonitor {
    static let shared = ConnectivityMonitor()

    var isConnected = true

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "TQG.ERPAppMobile.NetworkMonitor")

    private init() {
        monitor.pathUpdateHandler = { path in
            let isSatisfied = path.status == .satisfied
            Task { @MainActor in
                ConnectivityMonitor.shared.isConnected = isSatisfied
            }
        }
        monitor.start(queue: queue)
    }
}

enum DemoSalesOrderStatus: String {
    case draft
    case processing
    case approved

    var title: String {
        switch self {
        case .draft:
            return "Draft"
        case .processing:
            return "Processing"
        case .approved:
            return "Approved"
        }
    }

    var color: Color {
        switch self {
        case .draft:
            return Color(red: 0.92, green: 0.54, blue: 0.15)
        case .processing:
            return Color(red: 0.05, green: 0.41, blue: 0.61)
        case .approved:
            return Color(red: 0.17, green: 0.61, blue: 0.39)
        }
    }
}

struct Customer: Identifiable {
    let id = UUID()
    let code: String
    let name: String
    let group: CustomerGroup
    let phone: String
    let email: String
    let address: String
    let taxCode: String
    let debtAmount: Double
    let creditLimit: Double
    let lastOrderDate: Date
    let lastOrderValue: Double
    let contactName: String
    let status: CustomerStatus
    let notes: String
    let recentOrders: [CustomerOrderSnapshot]
}

enum CustomerGroup: String, CaseIterable, Identifiable {
    case vip
    case project
    case retail
    case internalPartner

    var id: String { rawValue }

    var title: String {
        switch self {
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
}

enum CustomerStatus: String, CaseIterable, Identifiable {
    case active
    case watchlist
    case inactive

    var id: String { rawValue }

    var title: String {
        switch self {
        case .active:
            return "Đang hoạt động"
        case .watchlist:
            return "Theo dõi"
        case .inactive:
            return "Ngưng giao dịch"
        }
    }

    var color: Color {
        switch self {
        case .active:
            return Color(red: 0.17, green: 0.61, blue: 0.39)
        case .watchlist:
            return Color(red: 0.92, green: 0.54, blue: 0.15)
        case .inactive:
            return Color(red: 0.55, green: 0.14, blue: 0.13)
        }
    }
}

struct CustomerOrderSnapshot: Identifiable {
    let id = UUID()
    let orderNumber: String
    let date: Date
    let totalAmount: Double
    let statusTitle: String
}

struct InventoryStockItem: Identifiable {
    let id = UUID()
    let code: String
    let name: String
    let warehouse: String
    let availableQuantity: Int
    let reorderPoint: Int
    let unit: String
    let status: InventoryStockStatus
    let lastUpdated: String
    let note: String
}

enum InventoryStockStatus {
    case healthy
    case warning
    case critical

    var title: String {
        switch self {
        case .healthy:
            return "Ổn định"
        case .warning:
            return "Sắp thiếu"
        case .critical:
            return "Thiếu gấp"
        }
    }

    var color: Color {
        switch self {
        case .healthy:
            return Color(red: 0.17, green: 0.61, blue: 0.39)
        case .warning:
            return Color(red: 0.92, green: 0.54, blue: 0.15)
        case .critical:
            return Color(red: 0.82, green: 0.24, blue: 0.18)
        }
    }
}

struct WarehouseTransaction: Identifiable {
    let id = UUID()
    let documentNumber: String
    let title: String
    let type: WarehouseTransactionType
    let fromWarehouse: String
    let toWarehouse: String
    let lineCount: Int
    let operatorName: String
    let timeLabel: String
}

enum WarehouseTransactionType {
    case receipt
    case issue
    case transfer

    var title: String {
        switch self {
        case .receipt:
            return "Nhập kho"
        case .issue:
            return "Xuất kho"
        case .transfer:
            return "Chuyển kho"
        }
    }

    var color: Color {
        switch self {
        case .receipt:
            return Color(red: 0.17, green: 0.61, blue: 0.39)
        case .issue:
            return Color(red: 0.82, green: 0.24, blue: 0.18)
        case .transfer:
            return Color(red: 0.05, green: 0.41, blue: 0.61)
        }
    }
}

enum OrderPriority: String, CaseIterable, Identifiable {
    case normal
    case urgent
    case strategic

    var id: String { rawValue }

    var title: String {
        switch self {
        case .normal:
            return "Thường"
        case .urgent:
            return "Gấp"
        case .strategic:
            return "Chiến lược"
        }
    }

    var sortRank: Int {
        switch self {
        case .urgent:
            return 0
        case .strategic:
            return 1
        case .normal:
            return 2
        }
    }

    var highlightTitle: String {
        switch self {
        case .urgent:
            return "Ưu tiên xử lý"
        case .strategic:
            return "Khách hàng trọng điểm"
        case .normal:
            return "Theo kế hoạch"
        }
    }

    var color: Color {
        switch self {
        case .urgent:
            return Color(red: 0.84, green: 0.24, blue: 0.18)
        case .strategic:
            return Color(red: 0.92, green: 0.54, blue: 0.15)
        case .normal:
            return Color(red: 0.05, green: 0.41, blue: 0.61)
        }
    }

    var accentBackground: Color {
        switch self {
        case .urgent:
            return Color(red: 1.0, green: 0.94, blue: 0.93)
        case .strategic:
            return Color(red: 1.0, green: 0.97, blue: 0.91)
        case .normal:
            return Color(red: 0.97, green: 0.98, blue: 1.0)
        }
    }

    var iconName: String {
        switch self {
        case .urgent:
            return "bolt.fill"
        case .strategic:
            return "star.fill"
        case .normal:
            return "calendar"
        }
    }
}
