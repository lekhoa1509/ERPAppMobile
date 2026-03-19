//
//  ReportView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import SwiftUI
import UIKit
import WebKit

struct ReportView: View {
    let refreshTrigger: Int

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedReport: ReportMenuOption = .sales
    @State private var reportFromDate = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    @State private var reportToDate = Date()
    @State private var reportHTML = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var isShowingFilterSheet = false
    @State private var pageZoom: CGFloat = 1.0
    @State private var reloadTrigger = 0
    @State private var isShowingShareSheet = false
    @State private var lastReportRefreshAt: Date?

    private let apiService = APIService()

    private var isCompact: Bool {
        horizontalSizeClass == .compact
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            summaryBar
            contentPanel
        }
        .padding(22)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .sheet(isPresented: $isShowingFilterSheet) {
            ReportFilterSheet(
                selectedReport: $selectedReport,
                reportFromDate: $reportFromDate,
                reportToDate: $reportToDate,
                onApply: {
                    Task {
                        await loadReport()
                    }
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $isShowingShareSheet) {
            ShareSheet(items: [reportHTML])
        }
        .task(id: refreshTrigger) {
            guard refreshTrigger > 0 else { return }
            await loadReport()
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Báo cáo")
                    .font(.title3.bold())
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Text(selectedReport.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                isShowingFilterSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.headline)
                    .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                    .frame(width: 42, height: 42)
                    .background(Color(red: 0.92, green: 0.96, blue: 0.99))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private var summaryBar: some View {
        HStack(spacing: 10) {
            SummaryPill(title: selectedReport.methodName, isAccent: true)
            SummaryPill(title: "\(reportFromDate.shortDateString) - \(reportToDate.shortDateString)", isAccent: false)
            if let lastReportRefreshAt {
                SummaryPill(title: "Lúc \(lastReportRefreshAt.shortTimeString)", isAccent: false)
            }

            Spacer()

            Button(isLoading ? "Đang tải..." : "Tải") {
                Task {
                    await loadReport()
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(isCompact ? .small : .regular)
            .disabled(isLoading)
        }
        .font(.subheadline)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    private var contentPanel: some View {
        Group {
            if isLoading {
                ReportLoadingState()
            } else if !errorMessage.isEmpty {
                ReportErrorState(message: errorMessage) {
                    Task {
                        await loadReport()
                    }
                }
            } else if !reportHTML.isEmpty {
                ReportReaderCard(
                    html: reportHTML,
                    pageZoom: $pageZoom,
                    reloadTrigger: $reloadTrigger,
                    onZoomOut: { pageZoom = max(0.7, pageZoom - 0.1) },
                    onZoomIn: { pageZoom = min(2.0, pageZoom + 0.1) },
                    onReload: { reloadTrigger += 1 },
                    onShare: { isShowingShareSheet = true }
                )
            } else {
                ReportEmptyState()
            }
        }
    }

    private func filterCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.34))

            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @MainActor
    private func loadReport() async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            reportHTML = try await apiService.fetchReportHTML(
                methodName: selectedReport.methodName,
                from: reportFromDate,
                to: reportToDate
            )
            lastReportRefreshAt = Date()
            pageZoom = 1.0
            reloadTrigger = 0
        } catch is CancellationError {
            return
        } catch let error as APIServiceError {
            if reportHTML.isEmpty {
                reportHTML = ""
            }
            errorMessage = error.localizedDescription
        } catch {
            if reportHTML.isEmpty {
                reportHTML = ""
            }
            errorMessage = error.localizedDescription
        }
    }
}

private struct SummaryPill: View {
    let title: String
    let isAccent: Bool

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(isAccent ? Color(red: 0.05, green: 0.41, blue: 0.61) : .secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(isAccent ? Color(red: 0.92, green: 0.96, blue: 0.99) : Color(red: 0.95, green: 0.96, blue: 0.98))
            .clipShape(Capsule())
    }
}

private struct ReportFilterSheet: View {
    @Binding var selectedReport: ReportMenuOption
    @Binding var reportFromDate: Date
    @Binding var reportToDate: Date
    let onApply: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                VStack(spacing: 14) {
                    filterCard(title: "Loại báo cáo") {
                        Picker("Loại báo cáo", selection: $selectedReport) {
                            ForEach(ReportMenuOption.allCases) { option in
                                Text(option.title).tag(option)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    filterCard(title: "Từ ngày") {
                        DatePicker("", selection: $reportFromDate, displayedComponents: .date)
                            .labelsHidden()
                    }

                    filterCard(title: "Đến ngày") {
                        DatePicker("", selection: $reportToDate, displayedComponents: .date)
                            .labelsHidden()
                    }
                }
                .padding(18)
                .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                Spacer()

                Button {
                    dismiss()
                    onApply()
                } label: {
                    Text("Áp dụng bộ lọc")
                        .fontWeight(.semibold)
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
            }
            .padding(20)
            .navigationTitle("Bộ lọc báo cáo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func filterCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 0.16, green: 0.24, blue: 0.34))

            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum ReportMenuOption: String, CaseIterable, Identifiable {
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

private struct ReportReaderCard: View {
    let html: String
    @Binding var pageZoom: CGFloat
    @Binding var reloadTrigger: Int
    let onZoomOut: () -> Void
    let onZoomIn: () -> Void
    let onReload: () -> Void
    let onShare: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Nội dung báo cáo")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Spacer()

                ReportToolbarButton(systemName: "minus.magnifyingglass", action: onZoomOut)
                ReportToolbarButton(systemName: "plus.magnifyingglass", action: onZoomIn)
                ReportToolbarButton(systemName: "arrow.clockwise", action: onReload)
                ReportToolbarButton(systemName: "square.and.arrow.up", action: onShare)
            }

            Text("Zoom \(Int(pageZoom * 100))%")
                .font(.caption)
                .foregroundStyle(.secondary)

            ReportHTMLWebView(html: html, pageZoom: pageZoom, reloadTrigger: reloadTrigger)
                .frame(minHeight: 560)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .padding(14)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct ReportToolbarButton: View {
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                .frame(width: 34, height: 34)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct ReportLoadingState: View {
    var body: some View {
        VStack(spacing: 14) {
            ProgressView()
            Text("Đang tải báo cáo từ 1C...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct ReportErrorState: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Không tải được báo cáo")
                .font(.headline)
                .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button("Tải lại báo cáo", action: retry)
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(Color(red: 0.99, green: 0.94, blue: 0.93))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct ReportEmptyState: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.richtext")
                .font(.system(size: 36))
                .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))

            Text("Chưa tải báo cáo")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Text("Mở bộ lọc, chọn loại báo cáo và nhấn Tải để xem nội dung từ hệ thống 1C.")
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

private struct ReportHTMLWebView: UIViewRepresentable {
    let html: String
    let pageZoom: CGFloat
    let reloadTrigger: Int

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.scrollView.showsHorizontalScrollIndicator = true
        webView.scrollView.showsVerticalScrollIndicator = true
        webView.pageZoom = pageZoom
        context.coordinator.lastHTML = html
        context.coordinator.lastReloadTrigger = reloadTrigger
        webView.loadHTMLString(htmlDocument, baseURL: nil)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.lastHTML != html {
            context.coordinator.lastHTML = html
            webView.loadHTMLString(htmlDocument, baseURL: nil)
        }

        if webView.pageZoom != pageZoom {
            webView.pageZoom = pageZoom
        }

        if context.coordinator.lastReloadTrigger != reloadTrigger {
            context.coordinator.lastReloadTrigger = reloadTrigger
            webView.reload()
        }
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

    final class Coordinator {
        var lastHTML = ""
        var lastReloadTrigger = 0
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) { }
}

private extension Date {
    var shortDateString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "dd/MM"
        return formatter.string(from: self)
    }

    var shortTimeString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: self)
    }
}
