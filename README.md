# ERPAppMobile

Ứng dụng iOS SwiftUI demo cho ERP mobile theo hướng doanh nghiệp sản xuất, kho vận và điều hành nội bộ.

## Tổng quan

Project hiện dùng fake data và fake API để mô phỏng luồng ERP mobile trước khi nối backend thật như 1C, Node.js hoặc gateway nội bộ.

Các luồng chính đã có:

- Đăng nhập demo, lưu token vào Keychain
- Phân quyền theo vai trò `Warehouse Staff` và `Manager`
- Dashboard điều hành
- Báo cáo mobile
- Đơn hàng bán
- Khách hàng
- Tồn kho
- Kho vận
- Purchase Order workflow
- Thông báo và phê duyệt
- Cảnh báo hệ thống / PLC demo

## Tài khoản demo

- `demo / 123456`
  Vai trò: `Warehouse Staff`
- `admin / 123456`
  Vai trò: `Manager`
- `planner / 123456`
  Vai trò: `Manager`

## Tính năng nổi bật

### 1. Auth

- Login SwiftUI
- Lưu token bằng `Keychain`
- `remember me`
- Auto login nếu còn token
- Logout xóa token

### 2. Phân vai trò UI

- `Warehouse Staff` chỉ thấy các module tác nghiệp phù hợp như đơn hàng, tồn kho, kho vận, khách hàng, báo cáo
- `Manager` thấy đầy đủ hơn, gồm mua hàng, phê duyệt, cảnh báo hệ thống

### 3. Đơn hàng

- Danh sách đơn hàng
- Lọc theo trạng thái và ngày
- Đơn gấp được đẩy lên đầu và highlight rõ
- Thêm, sửa, xóa đơn
- Tạo đơn theo flow:
  sản phẩm -> detail -> mã khuyến mãi -> số lượng
- Offline mode: lưu đơn chờ sync
- Khôi phục draft khi mất mạng lúc bấm lưu

### 4. Khôi phục đơn khi mất mạng

Flow hiện tại:

1. User đang lên đơn
2. Khi bấm lưu mà mạng bị rớt
3. App tự lưu bản nháp local
4. Khi mạng quay lại, app hỏi có muốn tiếp tục đơn cũ không
5. Nếu đồng ý, form sẽ được nạp lại toàn bộ dữ liệu cũ

## 5. Tồn kho

- Danh sách tồn kho
- Danh sách sản phẩm + tồn kho
- Check tồn kho realtime demo
- Kiểm kê nhanh
- Scan barcode / QR để xem thông tin thùng hàng

Lưu ý:
- Scanner hiện dùng hướng `AVFoundation`
- Nếu target chưa có quyền camera thì app tự fallback về flow demo an toàn

## 6. Kho vận

- Danh sách phiếu kho
- Nhập kho
- Xuất kho
- Chuyển kho
- Form tạo chứng từ kho trên mobile

## 7. Purchase Order

Workflow demo:

- `Draft`
- `Pending`
- `Approved`

Manager có thể:

- Tạo PO
- Gửi duyệt
- Duyệt PO

Warehouse Staff chỉ xem trạng thái workflow.

## 8. Thông báo / phê duyệt

- Danh sách workflow chờ duyệt
- Duyệt / từ chối ngay trên mobile
- Thông báo realtime kiểu `Redis pub/sub` demo

## 9. Cảnh báo hệ thống / PLC

- Cảnh báo queue ERP
- Cảnh báo gateway
- Cảnh báo PLC demo
- Xác nhận alert trên mobile

Kiến trúc đúng cho production:

`PLC / DLL .NET -> Gateway backend / Windows service -> REST/WebSocket/Redis -> iOS`

App iOS không gọi trực tiếp `.NET DLL`.

## Cấu trúc project

```text
ERPAppMobile/
├── App/
│   ├── ContentView.swift
│   └── ERPAppMobileApp.swift
├── Features/
│   ├── Auth/
│   ├── Customers/
│   ├── Dashboard/
│   ├── Inventory/
│   ├── Orders/
│   ├── Reports/
│   └── Warehouse/
├── Security/
│   └── KeychainService.swift
├── Services/
│   └── APIService.swift
└── ERPAppMobile/
    └── Assets.xcassets
```

## Công nghệ

- SwiftUI
- Observation
- Charts
- Security / Keychain
- Network framework (`NWPathMonitor`)
- AVFoundation cho barcode scan demo

## Chạy project

1. Mở `ERPAppMobile.xcodeproj`
2. Chọn simulator hoặc device
3. Build và Run

## Ghi chú

- Dữ liệu hiện là fake/demo
- Một số module mới đang được nhúng tạm vào `HomeView.swift` để phù hợp target membership hiện tại của project
- Có thể tách tiếp ra file/module riêng khi chuẩn hóa project navigator và build settings
