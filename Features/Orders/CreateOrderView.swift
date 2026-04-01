//
//  CreateOrderView.swift
//  ERPAppMobile
//
//  Created by Le on 18/3/26.
//

import SwiftUI

struct CreateOrderView: View {
    let initialOrder: DemoSalesOrder?
    let initialDraftSnapshot: StoredSalesOrderDraft?
    let onOrderCreated: ((DemoSalesOrder) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @AppStorage("offline_mode_enabled") private var offlineModeEnabled = false

    @State private var connectivityMonitor = ConnectivityMonitor.shared
    @State private var customerName = ""
    @State private var projectName = ""
    @State private var poReference = ""
    @State private var deliveryDate = Date()
    @State private var priority: OrderPriority = .normal
    @State private var notes = ""
    @State private var products: [DemoProduct] = []
    @State private var orderItems: [SalesOrderItem] = []
    @State private var isSubmitting = false
    @State private var errorMessage = ""
    @State private var createdOrder: CreatedOrderResult?
    @State private var isShowingLineSheet = false
    @State private var didApplyInitialDraft = false

    private let apiService = APIService()

    init(
        initialOrder: DemoSalesOrder? = nil,
        initialDraftSnapshot: StoredSalesOrderDraft? = nil,
        onOrderCreated: ((DemoSalesOrder) -> Void)? = nil
    ) {
        self.initialOrder = initialOrder
        self.initialDraftSnapshot = initialDraftSnapshot
        self.onOrderCreated = onOrderCreated
        _customerName = State(initialValue: initialOrder?.customerName ?? "")
        _projectName = State(initialValue: initialOrder?.projectName ?? "")
        _poReference = State(initialValue: initialOrder?.referenceCode ?? "")
        _deliveryDate = State(initialValue: initialOrder?.createdDate ?? Date())
        _priority = State(initialValue: initialOrder?.priority ?? .normal)
        _notes = State(initialValue: initialOrder?.notes ?? "")
        _orderItems = State(initialValue: initialOrder?.items ?? [])
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                orderHeaderCard
                orderInfoCard
                lineItemsCard
                memoAndTotalCard
            }
            .padding(20)
        }
        .task {
            if products.isEmpty {
                products = await apiService.fetchProductCatalog()
            }
            applyInitialDraftIfNeeded()
        }
        .sheet(isPresented: $isShowingLineSheet) {
            OrderLineEditorSheet(
                products: products,
                onAddLine: { item in
                    orderItems.append(item)
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    private var orderHeaderCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(createdOrder?.orderNumber ?? initialOrder?.orderNumber ?? "Sales Order Draft")
                        .font(.title3.bold())
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    Text("Mẫu mobile tối ưu cho thao tác tạo đơn hàng trên điện thoại.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Menu {
                    Button("Thêm dòng hàng") {
                        isShowingLineSheet = true
                    }
                    Button("Xóa toàn bộ", role: .destructive) {
                        orderItems.removeAll()
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                }
            }

            HStack(spacing: 10) {
                HeaderActionButton(
                    title: "Gửi duyệt",
                    accent: true,
                    action: {
                        Task {
                            await submitOrder()
                        }
                    }
                )
                .disabled(isSubmitting || orderItems.isEmpty)

                HeaderActionButton(
                    title: "Thêm hàng",
                    accent: false,
                    action: {
                        isShowingLineSheet = true
                    }
                )
            }

            HStack(spacing: 10) {
                InfoBadge(title: "Ngày \(deliveryDate.formatted(date: .abbreviated, time: .omitted))")
                InfoBadge(title: "Ưu tiên \(priority.title)")
                InfoBadge(title: orderItems.isEmpty ? "Chưa có dòng hàng" : "\(orderItems.count) dòng hàng")
                if offlineModeEnabled {
                    InfoBadge(title: "Offline mode")
                }
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var orderInfoCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(title: "Thông tin chính", caption: "Main")

            MobileField(title: "Khách hàng") {
                TextField("Chọn khách hàng / phòng ban", text: $customerName)
                    .textFieldStyle(.roundedBorder)
            }

            MobileField(title: "Ngày đơn") {
                DatePicker("", selection: $deliveryDate, displayedComponents: .date)
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            MobileField(title: "Dự án / Sales order #") {
                TextField("Ví dụ: SO-000031 hoặc PO nội bộ", text: $projectName)
                    .textFieldStyle(.roundedBorder)
            }

            MobileField(title: "Cust. P.O / Ref #") {
                TextField("Mã tham chiếu / P.O", text: $poReference)
                    .textFieldStyle(.roundedBorder)
            }

            MobileField(title: "Mức ưu tiên") {
                Picker("Mức ưu tiên", selection: $priority) {
                    ForEach(OrderPriority.allCases) { level in
                        Text(level.title).tag(level)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var lineItemsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                sectionHeader(title: "Dòng hàng", caption: "Items")

                Spacer()

                Button {
                    isShowingLineSheet = true
                } label: {
                    Label("Add", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color(red: 0.92, green: 0.96, blue: 0.99))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            if orderItems.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "cart.badge.plus")
                        .font(.system(size: 28))
                        .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))

                    Text("Chưa có sản phẩm nào trong đơn")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    Text("Nhấn Add để chọn sản phẩm, detail và mã khuyến mãi theo từng dòng hàng.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(Color(red: 0.97, green: 0.98, blue: 1.0))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                ForEach(Array(orderItems.enumerated()), id: \.element.id) { index, item in
                    MobileLineItemCard(
                        index: index + 1,
                        item: item,
                        onDelete: {
                            orderItems.removeAll { $0.id == item.id }
                        }
                    )
                }
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var memoAndTotalCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(title: "Memo & Total", caption: "Footer")

            TextField("Memo / ghi chú cho điều phối và kho", text: $notes, axis: .vertical)
                .lineLimit(4, reservesSpace: true)
                .textFieldStyle(.roundedBorder)

            Toggle("Tạo đơn offline, sync sau", isOn: $offlineModeEnabled)
                .tint(Color(red: 0.92, green: 0.54, blue: 0.15))

            VStack(spacing: 12) {
                SummaryRow(title: "Số dòng hàng", value: "\(orderItems.count)")
                SummaryRow(title: "Tổng số lượng", value: "\(totalUnits)")
                SummaryRow(title: "Tổng tiền", value: currencyString(totalAmount), emphasize: true)
            }
            .padding(14)
            .background(Color(red: 0.97, green: 0.98, blue: 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(Color(red: 0.55, green: 0.14, blue: 0.13))
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(red: 0.99, green: 0.94, blue: 0.93))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if let createdOrder {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Đã tạo đơn \(createdOrder.orderNumber)")
                        .font(.headline)
                        .foregroundStyle(Color(red: 0.17, green: 0.61, blue: 0.39))

                    Text(createdOrder.approvalNote)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("Giá trị: \(currencyString(createdOrder.totalAmount))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(red: 0.93, green: 0.98, blue: 0.95))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            if !connectivityMonitor.isConnected && !offlineModeEnabled {
                Text("Mất kết nối mạng. Nếu bấm lưu lúc này, app sẽ tự lưu bản nháp và hỏi khôi phục khi mạng quay lại.")
                    .font(.caption)
                    .foregroundStyle(Color(red: 0.92, green: 0.54, blue: 0.15))
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var totalAmount: Double {
        orderItems.reduce(0) { $0 + $1.lineTotal }
    }

    private var totalUnits: Int {
        orderItems.reduce(0) { $0 + $1.quantity }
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

    @MainActor
    private func submitOrder() async {
        isSubmitting = true
        errorMessage = ""
        defer { isSubmitting = false }

        let projectValue = projectName.isEmpty ? poReference : projectName
        let referenceValue = poReference.isEmpty ? projectValue : poReference

        if offlineModeEnabled {
            let record = OfflineOrderQueueStore.shared.enqueue(
                customerName: customerName,
                projectName: projectValue,
                referenceCode: referenceValue,
                createdDate: deliveryDate,
                priority: priority,
                notes: notes,
                items: orderItems
            )
            createdOrder = CreatedOrderResult(
                orderNumber: record.orderNumber,
                submittedAt: Date(),
                totalAmount: record.totalAmount,
                approvalNote: "Đơn đã lưu offline, sẽ sync khi bạn bấm đồng bộ từ danh sách đơn hàng."
            )
            onOrderCreated?(
                record.asDemoSalesOrder()
            )
            if onOrderCreated != nil {
                dismiss()
            }
            return
        }

        if !connectivityMonitor.isConnected {
            SalesOrderDraftStore.shared.saveDraft(
                customerName: customerName,
                projectName: projectValue,
                referenceCode: referenceValue,
                deliveryDate: deliveryDate,
                priority: priority,
                notes: notes,
                items: orderItems
            )
            createdOrder = CreatedOrderResult(
                orderNumber: initialOrder?.orderNumber ?? "DRAFT-\(Int.random(in: 200 ... 999))",
                submittedAt: Date(),
                totalAmount: totalAmount,
                approvalNote: "Mất mạng khi lưu. App đã cất bản nháp và sẽ hỏi khôi phục khi có mạng lại."
            )
            dismiss()
            return
        }

        do {
            let result = try await apiService.createOrder(
                SalesOrderDraft(
                    customerName: customerName,
                    projectName: projectValue,
                    deliveryDate: deliveryDate,
                    priority: priority,
                    notes: notes,
                    items: orderItems
                )
            )
            let savedResult = CreatedOrderResult(
                orderNumber: initialOrder?.orderNumber ?? result.orderNumber,
                submittedAt: result.submittedAt,
                totalAmount: result.totalAmount,
                approvalNote: initialOrder == nil ? result.approvalNote : "Đơn demo đã được cập nhật và gửi lại luồng duyệt nội bộ."
            )
            createdOrder = savedResult
            onOrderCreated?(
                DemoSalesOrder(
                    orderNumber: savedResult.orderNumber,
                    customerName: customerName,
                    projectName: projectName.isEmpty ? poReference : projectName,
                    referenceCode: poReference.isEmpty ? projectName : poReference,
                    createdDate: deliveryDate,
                    totalAmount: savedResult.totalAmount,
                    totalUnits: totalUnits,
                    status: .processing,
                    itemCount: orderItems.count,
                    priority: priority,
                    notes: notes,
                    items: orderItems,
                    isOfflinePending: false
                )
            )
            SalesOrderDraftStore.shared.clearDraft()
            if onOrderCreated != nil {
                dismiss()
            }
        } catch {
            SalesOrderDraftStore.shared.saveDraft(
                customerName: customerName,
                projectName: projectValue,
                referenceCode: referenceValue,
                deliveryDate: deliveryDate,
                priority: priority,
                notes: notes,
                items: orderItems
            )
            errorMessage = error.localizedDescription
        }
    }

    private func applyInitialDraftIfNeeded() {
        guard !didApplyInitialDraft, let initialDraftSnapshot else { return }
        didApplyInitialDraft = true
        customerName = initialDraftSnapshot.customerName
        projectName = initialDraftSnapshot.projectName
        poReference = initialDraftSnapshot.referenceCode
        deliveryDate = initialDraftSnapshot.deliveryDate
        priority = OrderPriority(rawValue: initialDraftSnapshot.priority) ?? .normal
        notes = initialDraftSnapshot.notes
        orderItems = initialDraftSnapshot.items.compactMap { item in
            guard
                let product = products.first(where: { $0.code == item.productCode }),
                let detail = product.details.first(where: { $0.code == item.detailCode })
            else {
                return nil
            }

            let promo = product.promoCodes.first(where: { $0.code == item.promoCode })
            return SalesOrderItem(product: product, detail: detail, promoCode: promo, quantity: item.quantity)
        }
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

private struct HeaderActionButton: View {
    let title: String
    let accent: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(accent ? Color(red: 1.0, green: 0.80, blue: 0.16) : Color.white)
                .foregroundStyle(Color(red: 0.12, green: 0.20, blue: 0.32))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.black.opacity(accent ? 0 : 0.08), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }
}

private struct InfoBadge: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(red: 0.92, green: 0.96, blue: 0.99))
            .clipShape(Capsule())
    }
}

private struct MobileField<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content
        }
    }
}

private struct SummaryRow: View {
    let title: String
    let value: String
    var emphasize = false

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(emphasize ? .headline : .subheadline.weight(.semibold))
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
        }
    }
}

private struct MobileLineItemCard: View {
    let index: Int
    let item: SalesOrderItem
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text("#\(index)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                    .frame(width: 34, height: 34)
                    .background(Color(red: 0.92, green: 0.96, blue: 0.99))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.product.code)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)

                    Text(item.product.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

                    Text(item.detail.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
            }

            HStack {
                MiniMetric(title: "Qty", value: "\(item.quantity)")
                MiniMetric(title: "Promo", value: item.promoCode?.code ?? "-")
                MiniMetric(title: "Total", value: currencyString(item.lineTotal))
            }
        }
        .padding(14)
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

private struct MiniMetric: View {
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

private struct OrderLineEditorSheet: View {
    let products: [DemoProduct]
    let onAddLine: (SalesOrderItem) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var selectedProductID: DemoProduct.ID?
    @State private var selectedDetailID: ProductDetail.ID?
    @State private var selectedPromoCodeID: PromoCode.ID?
    @State private var quantity = 1

    private var selectedProduct: DemoProduct? {
        products.first { $0.id == selectedProductID }
    }

    private var selectedDetail: ProductDetail? {
        selectedProduct?.details.first { $0.id == selectedDetailID }
    }

    private var selectedPromoCode: PromoCode? {
        selectedProduct?.promoCodes.first { $0.id == selectedPromoCodeID }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    pickerCard

                    if let selectedProduct {
                        detailCard(selectedProduct)
                    }

                    if let selectedProduct, selectedDetail != nil {
                        promoCard(selectedProduct)
                        quantityCard
                        previewCard
                    }
                }
                .padding(20)
            }
            .navigationTitle("Thêm dòng hàng")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Đóng") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Thêm") {
                        guard let selectedProduct, let selectedDetail else { return }
                        onAddLine(
                            SalesOrderItem(
                                product: selectedProduct,
                                detail: selectedDetail,
                                promoCode: selectedPromoCode,
                                quantity: quantity
                            )
                        )
                        dismiss()
                    }
                    .disabled(selectedProduct == nil || selectedDetail == nil)
                }
            }
            .task {
                guard selectedProductID == nil else { return }
                selectedProductID = products.first?.id
                selectedDetailID = products.first?.details.first?.id
            }
        }
    }

    private var pickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("1. Chọn sản phẩm")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Picker("Sản phẩm", selection: Binding(
                get: { selectedProductID },
                set: { newValue in
                    selectedProductID = newValue
                    let product = products.first { $0.id == newValue }
                    selectedDetailID = product?.details.first?.id
                    selectedPromoCodeID = nil
                }
            )) {
                ForEach(products) { product in
                    Text(product.name).tag(Optional(product.id))
                }
            }
            .pickerStyle(.menu)
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(Color(red: 0.97, green: 0.98, blue: 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func detailCard(_ product: DemoProduct) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("2. Chọn detail")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            ForEach(product.details) { detail in
                Button {
                    selectedDetailID = detail.id
                    selectedPromoCodeID = nil
                } label: {
                    HStack {
                        Image(systemName: selectedDetailID == detail.id ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(Color(red: 0.17, green: 0.61, blue: 0.39))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(detail.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))
                            Text(detail.note)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Text(detail.surcharge > 0 ? "+\(currencyString(detail.surcharge))" : "Std")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
                    }
                    .padding(14)
                    .background(selectedDetailID == detail.id ? Color(red: 0.93, green: 0.98, blue: 0.95) : Color(red: 0.97, green: 0.98, blue: 1.0))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func promoCard(_ product: DemoProduct) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("3. Mã khuyến mãi")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Button {
                selectedPromoCodeID = nil
            } label: {
                HStack {
                    Text("Không áp dụng khuyến mãi")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    if selectedPromoCodeID == nil {
                        Image(systemName: "checkmark")
                    }
                }
                .padding(14)
                .background(selectedPromoCodeID == nil ? Color(red: 1.0, green: 0.97, blue: 0.90) : Color(red: 0.97, green: 0.98, blue: 1.0))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)

            ForEach(product.promoCodes) { promo in
                Button {
                    selectedPromoCodeID = promo.id
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(promo.code)
                                .font(.subheadline.weight(.bold))
                            Text(promo.title)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("-\(currencyString(promo.discountAmount))")
                            .font(.caption.weight(.semibold))
                    }
                    .padding(14)
                    .background(selectedPromoCodeID == promo.id ? Color(red: 1.0, green: 0.97, blue: 0.90) : Color(red: 0.97, green: 0.98, blue: 1.0))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var quantityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("4. Số lượng")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            Stepper(value: $quantity, in: 1 ... 99) {
                Text("Số lượng: \(quantity)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(red: 0.05, green: 0.41, blue: 0.61))
            }
            .padding(14)
            .background(Color(red: 0.97, green: 0.98, blue: 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Preview")
                .font(.headline)
                .foregroundStyle(Color(red: 0.08, green: 0.15, blue: 0.26))

            if let selectedProduct, let selectedDetail {
                Text(selectedProduct.name)
                    .font(.subheadline.weight(.semibold))
                Text(selectedDetail.name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(selectedPromoCode?.code ?? "Không mã KM")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(currencyString(previewTotal))
                    .font(.headline)
                    .foregroundStyle(Color(red: 0.17, green: 0.61, blue: 0.39))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(red: 0.93, green: 0.98, blue: 0.95))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var previewTotal: Double {
        guard let selectedProduct, let selectedDetail else { return 0 }
        return SalesOrderItem(
            product: selectedProduct,
            detail: selectedDetail,
            promoCode: selectedPromoCode,
            quantity: quantity
        ).lineTotal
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

#Preview {
    CreateOrderView()
}
