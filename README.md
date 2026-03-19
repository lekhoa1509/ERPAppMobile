# ERPAppMobile

Ứng dụng iOS viết bằng SwiftUI để đăng nhập vào hệ thống ERP/1C, lưu JWT bằng Keychain, xem dashboard điều hành và đọc báo cáo HTML từ Node.js gateway kết nối 1C.

## Chức năng chính

- Đăng nhập qua `POST /api/login`
- Lưu token bằng `Keychain`
- Tự động đăng nhập nếu bật ghi nhớ phiên
- Dashboard ERP với dữ liệu từ `GET /api/dashboard`
- Mục báo cáo riêng, gọi `GET /api/reports/:methodName`
- Hỗ trợ refresh thủ công và kéo xuống để tải lại dữ liệu

## Cấu trúc chính

```text
ERPAppMobile/
├── ERPAppMobile/
│   ├── APIService.swift
│   ├── AuthViewModel.swift
│   ├── ContentView.swift
│   ├── HomeView.swift
│   ├── KeychainService.swift
│   ├── LoginView.swift
│   └── ReportView.swift
└── node-api/
    ├── server.js
    ├── reportRoutes.js
    └── package.json
```

## Yêu cầu

- Xcode
- iOS Simulator hoặc thiết bị iPhone
- Node.js 18+

## Chạy iOS app

1. Mở `ERPAppMobile.xcodeproj` trong Xcode.
2. Chọn simulator hoặc thiết bị.
3. Build và Run app.

## Chạy Node.js gateway

```bash
cd node-api
npm install
npm start
```

Tạo file `.env` trong `node-api/` với các biến tối thiểu:

```env
PORT=3000
URL_1C=https://your-1c-host/hs/auth
URL_1C_REPORT=https://your-1c-host/hs/APISalesOrder
USER_1C=your_1c_user
PASS_1C=your_1c_password
JWT_SECRET=your_jwt_secret
```

## API đang dùng

- `POST /api/login`
- `GET /api/dashboard`
- `GET /api/reports/:methodName?from=YYYY-MM-DD&to=YYYY-MM-DD`

## Ghi chú

- Không commit `.env`
- Không commit `node_modules`
- Nếu test trên iPhone thật, đổi `localhost` trong app thành IP LAN của máy chạy Node.js
