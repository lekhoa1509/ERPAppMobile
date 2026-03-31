# ERPAppMobile

Ứng dụng iOS viết bằng SwiftUI theo hướng ERP mobile demo. Project hiện dùng fake data để mô phỏng luồng đăng nhập, dashboard, báo cáo, đơn hàng và khách hàng, phù hợp để dựng giao diện và quy trình trước khi nối API thật.

## Tính năng hiện có

- Đăng nhập demo bằng SwiftUI
- Lưu token bằng Keychain
- Ghi nhớ phiên và tự động vào app nếu còn token
- Dashboard điều hành dạng mobile
- Trung tâm báo cáo với HTML reader, zoom, reload và share
- Danh sách đơn hàng
- Tạo mới, chỉnh sửa, xóa đơn hàng
- Chọn sản phẩm, detail sản phẩm và mã khuyến mãi trong đơn
- Bộ lọc đơn hàng theo ngày và trạng thái
- Module khách hàng với tìm kiếm, lọc và màn chi tiết
- Menu ERP mở rộng để preview thêm các module cần có trên mobile

## Tài khoản demo

- `demo / 123456`
- `admin / 123456`
- `planner / 123456`

## Cấu trúc project

```text
ERPAppMobile/
├── App/
│   ├── ContentView.swift
│   └── ERPAppMobileApp.swift
├── Features/
│   ├── Auth/
│   │   ├── AuthViewModel.swift
│   │   └── LoginView.swift
│   ├── Customers/
│   │   └── CustomersView.swift
│   ├── Dashboard/
│   │   └── HomeView.swift
│   ├── Orders/
│   │   ├── CreateOrderView.swift
│   │   └── OrdersView.swift
│   └── Reports/
│       └── ReportView.swift
├── Models/
│   └── DemoModels.swift
├── Security/
│   └── KeychainService.swift
├── Services/
│   └── APIService.swift
└── ERPAppMobile/
    └── Assets.xcassets
```

## Module ERP hiện có

- `Tổng quan`: dashboard sản xuất và điều hành mẫu
- `Báo cáo`: đọc báo cáo HTML demo trên mobile
- `Đơn hàng`: danh sách đơn, thêm/sửa/xóa, line items
- `Khách hàng`: danh sách khách, công nợ, liên hệ, lịch sử đơn gần đây

## Module preview trong menu

- `Tồn kho`
- `Kho vận`
- `Phê duyệt`
- `Mua hàng`
- `Tài chính`

Các mục này hiện đang là preview để định hướng phạm vi ERP mobile trước khi triển khai chi tiết.

## Chạy project

1. Mở project trong Xcode.
2. Chọn simulator hoặc thiết bị iPhone.
3. Build và Run.

## Ghi chú kỹ thuật

- App hiện không phụ thuộc backend thật.
- Dữ liệu được sinh trong `APIService.swift`.
- Token demo vẫn được lưu trong Keychain để giữ luồng auth giống app production.
- Nếu chuyển sang API thật sau này, nên tách model dùng chung khỏi `APIService.swift` và nối lại từng module theo feature.
