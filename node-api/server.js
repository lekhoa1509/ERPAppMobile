require("dotenv").config();
const express = require("express");
const axios = require("axios");
const jwt = require("jsonwebtoken");
const cors = require("cors");
const reportRouter = require("./reportRoutes");
const app = express();
app.use(express.json());
app.use(cors()); // Cho phép gọi từ Web Dashboard nếu cần

const PORT = process.env.PORT || 3000;
const URL_1C = process.env.URL_1C; // URL gốc của OData/HTTP Service
const JWT_SECRET = process.env.JWT_SECRET;

// Helper function để format tiền tệ VNĐ cho chuyên nghiệp
const formatVND = (value) => {
  return new Intl.NumberFormat("vi-VN", {
    style: "currency",
    currency: "VND",
  }).format(value || 0);
};

// --- Middleware xác thực Token ---
const verifyToken = (req, res, next) => {
  const authHeader = req.headers["authorization"];
  const token = authHeader && authHeader.split(" ")[1];

  if (!token)
    return res
      .status(401)
      .json({ message: "Access Denied: No Token Provided" });

  jwt.verify(token, JWT_SECRET, (err, decoded) => {
    if (err)
      return res.status(403).json({ message: "Invalid or Expired Token" });
    req.user = decoded;
    next();
  });
};

// --- API LOGIN: Xác thực qua 1C và cấp JWT ---
app.post("/api/login", async (req, res) => {
  const { username, password } = req.body;

  try {
    // Gọi sang hàm LoginPOST trong 1C dùng Basic Auth của chính user đó
    const response1C = await axios.post(
      `${URL_1C}/login`,
      {},
      {
        auth: { username, password },
        timeout: 10000,
      },
    );

    if (response1C.data.success) {
      const payload = {
        user_id: response1C.data.user_id,
        full_name: response1C.data.full_name,
        username: username,
      };

      const token = jwt.sign(payload, JWT_SECRET, { expiresIn: "7d" });

      res.json({
        message: "Đăng nhập thành công",
        token: token,
        user: payload,
      });
    }
  } catch (error) {
    console.error("Login Error:", error.message);
    const status = error.response ? error.response.status : 500;
    res.status(status).json({ message: "Sai tài khoản hoặc lỗi hệ thống 1C" });
  }
});

// --- API DASHBOARD: Lấy dữ liệu tổng hợp ---
app.get("/api/dashboard", verifyToken, async (req, res) => {
  try {
    // Khi gọi Dashboard, ta dùng account cố định trong .env để 1C xử lý query nặng
    const response1C = await axios.get(`${URL_1C}/Dashboard`, {
      auth: {
        username: process.env.USER_1C,
        password: process.env.PASS_1C,
      },
      timeout: 20000,
    });

    const data = response1C.data;

    // Xử lý làm đẹp dữ liệu trước khi gửi về Mobile
    const professionalData = {
      overview: {
        revenue_raw: data.Overview.TotalRevenue,
        revenue_pretty: formatVND(data.Overview.TotalRevenue),
        orders: data.Overview.OrderCount,
        new_customers: data.Overview.NewCustomers,
      },
      debts: {
        customer_debt: formatVND(data.DebtOverview.CustomerDebt),
        supplier_debt: formatVND(data.DebtOverview.SupplierDebt),
        net_balance: formatVND(
          data.DebtOverview.CustomerDebt - data.DebtOverview.SupplierDebt,
        ),
      },
      inventory: data.InventoryAlert.map((item) => ({
        label: item.item,
        value: item.stock,
        status: item.stock < 5 ? "Critical" : "Warning",
      })),
      top_products: data.TopProducts,
      last_sync: new Date().toLocaleString("vi-VN"),
    };

    res.json({
      success: true,
      data: professionalData,
    });
  } catch (error) {
    console.error(
      "Dashboard Error Detail:",
      error.response?.data || error.message,
    );
    res.status(500).json({
      message: "Lỗi đồng bộ dữ liệu ERP",
      error: error.message,
    });
  }
});
app.use("/api/reports", reportRouter);
app.listen(PORT, () => {
  console.log(`🚀 Gateway Server running at http://localhost:${PORT}`);
});
