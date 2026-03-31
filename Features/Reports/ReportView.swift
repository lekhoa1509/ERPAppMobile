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

    @State private var selectedReport: ReportType = .sales
    @State private var reportFromDate = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
    @State private var reportToDate = Date()
    @State private var reportDocument: ReportDocument?
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var pageZoom: CGFloat = 1.0
    @State private var reloadTrigger = 0
    @State private var isShowingFilterSheet = false
    @State private var isShowingShareSheet = false

    private let apiService = APIService()

    private var isCompact: Bool {
        horizontalSizeClass == .compact
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            if let reportDocument {
                highlightStrip(reportDocument)
            }
            contentPanel
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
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
            ShareSheet(items: [reportDocument?.html ?? ""])
        }
        .task(id: refreshTrigger) {
            guard refreshTrigger > 0 else { return }
            await loadReport()
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Trung tâm báo cáo")
                    .font(.title3.bold())
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Text(selectedReport.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 10) {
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

                Button(isLoading ? "Đang tải..." : "Tải") {
                    Task {
                        await loadReport()
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(isCompact ? .small : .regular)
                .disabled(isLoading)
            }
        }
    }

    private func highlightStrip(_ document: ReportDocument) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(document.highlights) { highlight in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(highlight.title)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(highlight.value)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    @ViewBuilder
    private var contentPanel: some View {
        if isLoading {
            loadingState
        } else if !errorMessage.isEmpty {
            errorState
        } else if let reportDocument {
            ReportReaderCard(
                html: reportDocument.html,
                pageZoom: $pageZoom,
                reloadTrigger: $reloadTrigger,
                generatedAt: reportDocument.generatedAt,
                onZoomOut: { pageZoom = max(0.7, pageZoom - 0.1) },
                onZoomIn: { pageZoom = min(2.0, pageZoom + 0.1) },
                onReload: { reloadTrigger += 1 },
                onShare: { isShowingShareSheet = true }
            )
        } else {
            emptyState
        }
    }

    private var loadingState: some View {
        VStack(spacing: 14) {
            ProgressView()
            Text("Đang dựng báo cáo demo...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var errorState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Không tải được báo cáo")
                .font(.headline)
                .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))

            Text(errorMessage)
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
        .padding(20)
        .background(Color(red: 0.99, green: 0.94, blue: 0.93))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 34))
                .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))

            Text("Chưa tải báo cáo")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Text("Mở bộ lọc, chọn nhóm báo cáo và nhấn Tải để xem dữ liệu demo.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @MainActor
    private func loadReport() async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            reportDocument = try await apiService.fetchReport(
                type: selectedReport,
                from: reportFromDate,
                to: reportToDate
            )
            pageZoom = 1.0
            reloadTrigger = 0
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct ReportFilterSheet: View {
    @Binding var selectedReport: ReportType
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
                            ForEach(ReportType.allCases) { type in
                                Text(type.title).tag(type)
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
    }
}

private struct ReportReaderCard: View {
    let html: String
    @Binding var pageZoom: CGFloat
    @Binding var reloadTrigger: Int
    let generatedAt: Date
    let onZoomOut: () -> Void
    let onZoomIn: () -> Void
    let onReload: () -> Void
    let onShare: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Nội dung báo cáo")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    Text("Cập nhật \(generatedAt.shortTimeString)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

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

private struct ReportHTMLWebView: UIViewRepresentable {
    let html: String
    let pageZoom: CGFloat
    let reloadTrigger: Int

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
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
        p { color: #6b7280; margin-bottom: 12px; }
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
    var shortTimeString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: self)
    }
}

#Preview {
    ReportView(refreshTrigger: 0)
}
