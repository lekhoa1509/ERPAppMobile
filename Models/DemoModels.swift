//
//  DemoModels.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import Foundation
import SwiftUI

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
}

struct SalesOrderItem: Identifiable {
    let id = UUID()
    let product: DemoProduct
    let quantity: Int

    var lineTotal: Double {
        Double(quantity) * product.unitPrice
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
}
