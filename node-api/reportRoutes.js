const express = require("express");
const router = express.Router();
const axios = require("axios");

// Định nghĩa API gọi báo cáo từ 1C
// URL: http://localhost:3000/api/reports/:methodName
router.get("/:methodName", async (req, res) => {
  const { methodName } = req.params;
  const { from, to } = req.query;

  // Lấy URL gốc từ .env (Ví dụ: https://tiwasof.vn/.../hs/APISalesOrder)
  const URL_1C_BASE = process.env.URL_1C_REPORT;

  try {
    const response = await axios.get(`${URL_1C_BASE}/v1/${methodName}`, {
      params: { from, to },
      auth: {
        username: process.env.USER_1C,
        password: process.env.PASS_1C,
      },
      timeout: 60000,
    });
    res.send(response.data); // Trả về HTML cho phía Client
  } catch (error) {
    console.error("Lỗi Report:", error.message);
    res.status(500).json({ message: "Lỗi kết nối 1C khi lấy báo cáo" });
  }
});

module.exports = router;
