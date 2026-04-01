//
//  ApprovalsView.swift
//  ERPAppMobile
//
//  Created by OpenAI on 18/3/26.
//

import SwiftUI

struct ApprovalsView: View {
    @State private var approvals = ApprovalRequest.samples
    @State private var notifications = ApprovalNotification.samples
    @State private var selectedFilter: ApprovalFilter = .all

    private var filteredApprovals: [ApprovalRequest] {
        approvals.filter { selectedFilter.matches($0.type) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            headerCard
            filterCard
            notificationsCard
            approvalsCard
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Thông báo & phê duyệt")
                .font(.title3.bold())
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Text("Mobile nên là nơi quản lý duyệt chứng từ, nhận thông báo realtime từ workflow và xử lý nhanh các việc chờ ký.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(4)

            HStack(spacing: 10) {
                ApprovalBadge(title: "\(approvals.count) chờ duyệt", color: Color(red: 0.92, green: 0.54, blue: 0.15))
                ApprovalBadge(title: "\(notifications.filter { !$0.isRead }.count) chưa đọc", color: Color(red: 0.82, green: 0.24, blue: 0.18))
                ApprovalBadge(title: "Redis pub/sub demo", color: Color(red: 0.17, green: 0.61, blue: 0.39))
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var filterCard: some View {
        Picker("Loại duyệt", selection: $selectedFilter) {
            ForEach(ApprovalFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var notificationsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(title: "Thông báo realtime", caption: "Pub/Sub")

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
    }

    private var approvalsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(title: "Danh sách chờ duyệt", caption: "Workflow")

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
                        ApprovalMetric(title: "Giá trị", value: approval.valueLabel)
                        ApprovalMetric(title: "Mức ưu tiên", value: approval.priority)
                        ApprovalMetric(title: "Hạn xử lý", value: approval.deadline)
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

private struct ApprovalMetric: View {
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

private struct ApprovalBadge: View {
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

#Preview {
    ApprovalsView()
}
