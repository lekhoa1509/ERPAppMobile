//
//  InventoryView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import AVFoundation
import SwiftUI

struct InventoryView: View {
    @State private var inventoryItems: [InventoryStockItem] = []
    @State private var products: [DemoProduct] = []
    @State private var searchText = ""
    @State private var selectedWarehouse: InventoryWarehouseFilter = .all
    @State private var showCriticalOnly = false
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var isShowingScanSheet = false
    @State private var isShowingCountSheet = false
    @State private var scannedPackage: ScannedPackage?
    @State private var latestCountResult: QuickCountResult?
    @State private var lastRealtimeCheck = Date()

    private let apiService = APIService()

    private var filteredItems: [InventoryStockItem] {
        inventoryItems.filter { item in
            let matchesSearch = searchText.isEmpty || item.name.localizedCaseInsensitiveContains(searchText) || item.code.localizedCaseInsensitiveContains(searchText)
            let matchesWarehouse = selectedWarehouse.matches(item.warehouse)
            let matchesCritical = !showCriticalOnly || item.status == .critical
            return matchesSearch && matchesWarehouse && matchesCritical
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            headerCard
            actionCard
            filterCard
            contentCard
        }
        .task {
            guard inventoryItems.isEmpty else { return }
            await loadInventory()
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Tồn kho")
                .font(.title3.bold())
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Text("Theo dõi tồn khả dụng, điểm đặt hàng lại và cảnh báo mã hàng sắp thiếu trên mobile.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(4)

            HStack(spacing: 10) {
                InventoryBadge(title: "\(inventoryItems.count) mã hàng", color: Color(red: 0.05, green: 0.41, blue: 0.61))
                InventoryBadge(title: "\(inventoryItems.filter { $0.status == .critical }.count) thiếu gấp", color: Color(red: 0.82, green: 0.24, blue: 0.18))
                InventoryBadge(title: "\(inventoryItems.filter { $0.status == .warning }.count) sắp chạm ngưỡng", color: Color(red: 0.92, green: 0.54, blue: 0.15))
            }

            HStack(spacing: 10) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .foregroundStyle(Color(red: 0.17, green: 0.61, blue: 0.39))
                Text("Check tồn realtime demo lúc \(lastRealtimeCheck.formatted(date: .omitted, time: .shortened))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Tác vụ nhanh")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            HStack(spacing: 12) {
                InventoryActionButton(
                    title: "Scan mã",
                    subtitle: "Barcode / QR",
                    systemImage: "qrcode.viewfinder",
                    color: Color(red: 0.05, green: 0.41, blue: 0.61)
                ) {
                    isShowingScanSheet = true
                }

                InventoryActionButton(
                    title: "Kiểm kê",
                    subtitle: "Đếm nhanh",
                    systemImage: "checklist.checked",
                    color: Color(red: 0.92, green: 0.54, blue: 0.15)
                ) {
                    isShowingCountSheet = true
                }
            }

            if let scannedPackage {
                ScannedPackageCard(package: scannedPackage)
            }

            if let latestCountResult {
                QuickCountSummaryCard(result: latestCountResult)
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .sheet(isPresented: $isShowingScanSheet) {
            ScanPackageSheet { package in
                scannedPackage = package
                lastRealtimeCheck = Date()
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $isShowingCountSheet) {
            QuickCountSheet(items: inventoryItems) { result in
                latestCountResult = result
                lastRealtimeCheck = Date()
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private var filterCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("Tìm theo mã hoặc tên vật tư", text: $searchText)
                .textFieldStyle(.roundedBorder)

            Picker("Kho", selection: $selectedWarehouse) {
                ForEach(InventoryWarehouseFilter.allCases) { filter in
                    Text(filter.title).tag(filter)
                }
            }
            .pickerStyle(.segmented)

            Toggle("Chỉ hiện hàng thiếu gấp", isOn: $showCriticalOnly)
                .tint(Color(red: 0.82, green: 0.24, blue: 0.18))
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private var contentCard: some View {
        if isLoading && inventoryItems.isEmpty {
            loadingCard
        } else if !errorMessage.isEmpty && inventoryItems.isEmpty {
            errorCard
        } else {
            VStack(alignment: .leading, spacing: 14) {
                sectionHeader(title: "Danh mục tồn khả dụng")
                ForEach(filteredItems) { item in
                    InventoryRow(item: item)
                }

                if !products.isEmpty {
                    sectionHeader(title: "Danh sách sản phẩm + tồn kho")
                        .padding(.top, 8)

                    ForEach(Array(products.enumerated()), id: \.element.id) { index, product in
                        ProductStockRow(
                            product: product,
                            stockItem: inventoryItems[index % max(inventoryItems.count, 1)]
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
            Text("Đang tải dữ liệu tồn kho...")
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
            Text("Không tải được dữ liệu tồn kho")
                .font(.headline)
                .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))
            Text(errorMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @MainActor
    private func loadInventory() async {
        isLoading = true
        errorMessage = ""
        defer { isLoading = false }

        do {
            inventoryItems = try await apiService.fetchInventoryStocks()
            products = await apiService.fetchProductCatalog()
            lastRealtimeCheck = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct InventoryActionButton: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: systemImage)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(color)
                    .frame(width: 40, height: 40)
                    .background(color.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color(red: 0.97, green: 0.98, blue: 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct ScannedPackageCard: View {
    let package: ScannedPackage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Thông tin thùng hàng")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                Spacer()
                Text(package.packageCode)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
            }

            HStack {
                InventoryMiniMetric(title: "Mặt hàng", value: package.itemName)
                InventoryMiniMetric(title: "Lô", value: package.lotNumber)
            }

            HStack {
                InventoryMiniMetric(title: "Số lượng", value: "\(package.quantity) \(package.unit)")
                InventoryMiniMetric(title: "Vị trí", value: package.location)
            }

            Text(package.note)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(Color(red: 0.93, green: 0.97, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct QuickCountSummaryCard: View {
    let result: QuickCountResult

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Kiểm kê nhanh")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                Spacer()
                Text(result.variance == 0 ? "Khớp" : (result.variance > 0 ? "Dư \(result.variance)" : "Thiếu \(abs(result.variance))"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(result.variance == 0 ? Color(red: 0.17, green: 0.61, blue: 0.39) : Color(red: 0.82, green: 0.24, blue: 0.18))
            }

            Text(result.item.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack {
                InventoryMiniMetric(title: "Sổ sách", value: "\(result.expectedCount) \(result.item.unit)")
                InventoryMiniMetric(title: "Thực đếm", value: "\(result.actualCount) \(result.item.unit)")
                InventoryMiniMetric(title: "Kho", value: result.item.warehouse)
            }
        }
        .padding(16)
        .background(Color(red: 1.0, green: 0.97, blue: 0.91))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct InventoryRow: View {
    let item: InventoryStockItem

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name)
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                    Text("\(item.code) • \(item.warehouse)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(item.status.title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(item.status.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(item.status.color.opacity(0.12))
                    .clipShape(Capsule())
            }

            HStack {
                InventoryMiniMetric(title: "Khả dụng", value: "\(item.availableQuantity) \(item.unit)")
                InventoryMiniMetric(title: "Reorder", value: "\(item.reorderPoint) \(item.unit)")
                InventoryMiniMetric(title: "Cập nhật", value: item.lastUpdated)
            }

            Text(item.note)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct ProductStockRow: View {
    let product: DemoProduct
    let stockItem: InventoryStockItem

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(product.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                    Text("\(product.code) • \(product.unit)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(stockItem.status.title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(stockItem.status.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(stockItem.status.color.opacity(0.12))
                    .clipShape(Capsule())
            }

            HStack {
                InventoryMiniMetric(title: "Tồn gắn demo", value: "\(stockItem.availableQuantity) \(stockItem.unit)")
                InventoryMiniMetric(title: "Đơn giá", value: currencyString(product.unitPrice))
                InventoryMiniMetric(title: "Chi tiết", value: "\(product.details.count) option")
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

private struct ScanPackageSheet: View {
    @Environment(\.dismiss) private var dismiss

    let onSelect: (ScannedPackage) -> Void
    @State private var scanResult = ""
    @State private var cameraAvailable = AVCaptureDevice.default(for: .video) != nil
        && Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") != nil

    private let packages = [
        ScannedPackage(packageCode: "PKG-ABS-2401", itemName: "Nhựa ABS hạt", lotNumber: "LOT-ABS-18", quantity: 4, unit: "bao", location: "Kệ A1", note: "Thùng chuẩn bị cấp cho line ép nhựa."),
        ScannedPackage(packageCode: "PKG-BOX-003", itemName: "Module đóng gói", lotNumber: "LOT-PACK-04", quantity: 12, unit: "thùng", location: "Kệ FG-2", note: "Đã dán tem chờ xuất kho."),
        ScannedPackage(packageCode: "PKG-QR-782", itemName: "Tem QR kiểm định", lotNumber: "LOT-QR-09", quantity: 28, unit: "cuộn", location: "Kệ QA-1", note: "Đủ dùng cho ca hiện tại.")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if cameraAvailable {
                        BarcodeScannerView { code in
                            scanResult = code
                            if let package = packages.first(where: { $0.packageCode == code }) {
                                onSelect(package)
                                dismiss()
                            }
                        }
                        .frame(height: 260)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                        Text(scanResult.isEmpty ? "Đưa barcode / QR vào vùng camera để nhập kho." : "Đã quét: \(scanResult)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Simulator không có camera. Dùng danh sách mẫu bên dưới để test flow nhập kho.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    ForEach(packages) { package in
                        Button {
                            onSelect(package)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(package.packageCode)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                                Text(package.itemName)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("\(package.quantity) \(package.unit) • \(package.location)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .navigationTitle("Scan barcode / QR")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct BarcodeScannerView: UIViewControllerRepresentable {
    let onCodeScanned: (String) -> Void

    func makeUIViewController(context: Context) -> BarcodeScannerViewController {
        let controller = BarcodeScannerViewController()
        controller.onCodeScanned = onCodeScanned
        return controller
    }

    func updateUIViewController(_ uiViewController: BarcodeScannerViewController, context: Context) { }
}

final class BarcodeScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCodeScanned: ((String) -> Void)?

    private let session = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var hasScanned = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureScanner()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !session.isRunning {
            session.startRunning()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if session.isRunning {
            session.stopRunning()
        }
    }

    private func configureScanner() {
        guard
            let device = AVCaptureDevice.default(for: .video),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input)
        else {
            return
        }

        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else { return }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
        output.metadataObjectTypes = [.qr, .ean13, .code128]

        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        self.previewLayer = previewLayer
        view.layer.addSublayer(previewLayer)
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard
            !hasScanned,
            let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
            let code = object.stringValue
        else {
            return
        }

        hasScanned = true
        onCodeScanned?(code)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.hasScanned = false
        }
    }
}

private struct QuickCountSheet: View {
    @Environment(\.dismiss) private var dismiss

    let items: [InventoryStockItem]
    let onSubmit: (QuickCountResult) -> Void

    @State private var selectedItemID: InventoryStockItem.ID?
    @State private var actualCount = 0

    private var selectedItem: InventoryStockItem? {
        items.first { $0.id == selectedItemID } ?? items.first
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Mặt hàng", selection: Binding(
                    get: { selectedItemID ?? items.first?.id },
                    set: { selectedItemID = $0 }
                )) {
                    ForEach(items) { item in
                        Text("\(item.code) • \(item.name)").tag(Optional(item.id))
                    }
                }

                if let selectedItem {
                    Section("Số liệu kiểm kê") {
                        LabeledContent("Sổ sách", value: "\(selectedItem.availableQuantity) \(selectedItem.unit)")
                        Stepper("Thực đếm: \(actualCount) \(selectedItem.unit)", value: $actualCount, in: 0 ... 500)
                    }
                }
            }
            .navigationTitle("Kiểm kê nhanh")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        guard let selectedItem else { return }
                        onSubmit(
                            QuickCountResult(
                                item: selectedItem,
                                expectedCount: selectedItem.availableQuantity,
                                actualCount: actualCount
                            )
                        )
                        dismiss()
                    }
                }
            }
            .onAppear {
                if selectedItemID == nil {
                    selectedItemID = items.first?.id
                    actualCount = items.first?.availableQuantity ?? 0
                }
            }
            .onChange(of: selectedItemID) { _, _ in
                actualCount = selectedItem?.availableQuantity ?? 0
            }
        }
    }
}

private struct InventoryMiniMetric: View {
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

private struct InventoryBadge: View {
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

private enum InventoryWarehouseFilter: String, CaseIterable, Identifiable {
    case all
    case main
    case production

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Tất cả"
        case .main: return "Main"
        case .production: return "Sản xuất"
        }
    }

    func matches(_ warehouse: String) -> Bool {
        switch self {
        case .all: return true
        case .main: return warehouse == "Main"
        case .production: return warehouse == "Production"
        }
    }
}

private struct ScannedPackage: Identifiable {
    let id = UUID()
    let packageCode: String
    let itemName: String
    let lotNumber: String
    let quantity: Int
    let unit: String
    let location: String
    let note: String
}

private struct QuickCountResult {
    let item: InventoryStockItem
    let expectedCount: Int
    let actualCount: Int

    var variance: Int {
        actualCount - expectedCount
    }
}

private func sectionHeader(title: String) -> some View {
    Text(title)
        .font(.headline)
        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
}

#Preview {
    InventoryView()
}
