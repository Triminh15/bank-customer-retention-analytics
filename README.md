# 🏦 Bank Customer Retention & Capital Risk Analytics
> **Mô hình Phân tích Giữ chân Khách hàng & Giảm thiểu Rủi ro Thất thoát Vốn (Bank Churn Case Study)**
---

## 📌 1. Bối cảnh Kinh doanh & Mục tiêu Dự án (Business Context)

### Thực trạng (Problem Statement)
Ngân hàng ghi nhận tỷ lệ khách hàng rời bỏ dịch vụ (**Churn Rate**) ở mức **20.37%** (tương đương 2.037 / 10.000 khách hàng), dẫn đến nguy cơ thất thoát dòng vốn tiền gửi nghiêm trọng.

### Mục tiêu Dự án (Objectives)
- **Chẩn đoán nguyên nhân gốc rễ (Diagnostic Analytics):** Bóc tách các điểm nghẽn hành vi, sản phẩm và thị trường khiến khách hàng đóng tài khoản.
- **Xây dựng khung chấm điểm rủi ro (Risk Scoring Model):** Phân tầng khách hàng theo nguy cơ rời bỏ trên thang điểm 100.
- **Bảo vệ nguồn vốn đang gặp rủi ro (Capital at Risk):** Khoanh vùng nhóm nguy cơ cao đang nắm giữ **185.59M EUR** tiền gửi và đề xuất ma trận hành động giữ chân kịp thời.

### Công nghệ sử dụng (Tech Stack)
- **Database & SQL:** Oracle SQL / PostgreSQL (Data Modeling, CTEs, SQL Views)
- **Business Intelligence:** Power BI (DAX Measures, Data Modeling, Star Schema, Dashboard UI)
- **Version Control:** Git / GitHub

---

## 🏗️ 2. Kiến trúc & Mô hình Dữ liệu (Data Modeling & ERD)

Dữ liệu được chuẩn hóa và thiết kế theo **Star Schema** (Mô hình hình sao) nhằm tối ưu hóa hiệu năng truy vấn phân tích:

- **Fact Table:** `fact_customer_churn` (10.000 bản ghi, lưu trữ các chỉ số: `balance`, `credit_score`, `num_of_products`, `is_active_member`, `is_churned`).
- **Dimension Tables:**
  - `dim_customer`: Thông tin nhân khẩu học (`customer_id`, `surname`, `gender`, `age`, `age_group`, `estimated_salary`).
  - `dim_geography`: Thông tin vị trí địa lý (`geography_id`, `country_name`, `country_code`, `region`).

```
           +-----------------------+
           |     dim_customer      |
           +-----------------------+
           | PK customer_id        |
           |    surname            |
           |    gender             |
           |    age                |
           |    estimated_salary   |
           +-----------+-----------+
                       | 1
                       |
                       | N
+----------------------+----------------------+        +-----------------------+
|                 fact_customer_churn         |        |     dim_geography     |
+---------------------------------------------+        +-----------------------+
| FK  customer_id                             | N    1 | PK geography_id       |
| FK  geography_id ---------------------------+--------|    country_name       |
|     credit_score                            |        |    country_code       |
|     balance                                 |        |    region             |
|     num_of_products                         |        +-----------------------+
|     is_active_member                        |
|     is_churned                              |
+---------------------------------------------+
```

---

## 🔍 3. Phát hiện Nguyên nhân Cốt lõi (Key Diagnostic Findings)

| Điểm nghẽn (Bottleneck) | Bằng chứng từ Dữ liệu (Data Evidence) | Suy luận Nghiệp vụ (Root Cause) |
| :--- | :--- | :--- |
| **Thị trường Đức (Germany)** | Tỷ lệ rời bỏ đạt **32.4%** (gấp đôi Pháp 16.1% và Tây Ban Nha 16.7%). 100% khách Đức đều có số dư tài khoản cao. | Chính sách lãi suất tiền gửi và gói phí dịch vụ tại Đức kém cạnh tranh so với các ngân hàng nội địa. |
| **Độ tuổi Khách hàng (Age)** | Nhóm khách hàng **trên 50 tuổi** có Churn Rate vọt lên **> 45%** (trong khi nhóm dưới 30 tuổi chỉ ~7.5%). | Rào cản trải nghiệm ngân hàng số (UI/UX ứng dụng khó thao tác) và thiếu kênh chăm sóc ưu tiên cho người cao tuổi. |
| **Nghịch lý Gói sản phẩm** | Khách dùng 2 sản phẩm có tỷ lệ rời bỏ thấp nhất (**7.6%**), nhưng dùng $\ge 3$ sản phẩm tỷ lệ rời đi vọt lên **> 80%** (4 sản phẩm là 100%). | Bức xúc vì bị tính phí quản lý chồng chéo cho từng sản phẩm hoặc bị tư vấn ép mua combo không thực sự cần thiết. |
| **Trạng thái Hoạt động** | Khách hàng không hoạt động (`is_active_member = 0`) có Churn Rate **26.8%** (so với 14.3% ở nhóm hoạt động). | Thiếu các chiến dịch kích hoạt (Re-engagement) và điểm chạm chăm sóc sau khi mở tài khoản. |

---

## ⚙️ 4. Khung Điểm Rủi ro & Ma trận Hành động (Prescriptive Analytics)

### 4.1. Công thức chấm điểm rủi ro rời bỏ (Thang điểm 100)

$$\text{Risk Score} = \text{Score}_{\text{Germany (25)}} + \text{Score}_{\text{Age} \ge 50\text{ (30)}} + \text{Score}_{\text{Products} \ge 3\text{ (30)}} + \text{Score}_{\text{Inactive (15)}}$$

### 4.2. Logic Phân luồng Hành động tác nghiệp (SQL Implementation)

```sql
WITH customer_base AS (
    SELECT 
        fc.customer_id,
        dc.surname,
        dg.country_name,
        dc.age,
        fc.balance,
        fc.num_of_products,
        fc.is_active_member,
        (
            CASE WHEN dg.country_name = 'Germany' THEN 25 ELSE 0 END +
            CASE WHEN dc.age >= 50 THEN 30 WHEN dc.age >= 40 THEN 15 ELSE 0 END +
            CASE WHEN fc.num_of_products >= 3 THEN 30 WHEN fc.num_of_products = 1 THEN 10 ELSE 0 END +
            CASE WHEN fc.is_active_member = 0 THEN 15 ELSE 0 END
        ) AS risk_score
    FROM fact_customer_churn fc
    JOIN dim_customer dc ON fc.customer_id = dc.customer_id
    JOIN dim_geography dg ON fc.geography_id = dg.geography_id
    WHERE fc.is_churned = 0
)
SELECT 
    customer_id,
    surname,
    country_name AS geo,
    age,
    balance,
    risk_score,
    CASE 
        WHEN risk_score >= 70 THEN 'High'
        WHEN risk_score >= 50 THEN 'Medium'
        ELSE 'Low'
    END AS risk_tier,
    CASE 
        WHEN risk_score >= 70 AND balance > 80000 
            THEN 'Schedule Account Review with VIP Manager'
        WHEN risk_score >= 70 AND balance <= 80000 
            THEN 'Tang voucher kich hoat giao dich va Email uu dai'
        WHEN is_active_member = 0 
            THEN 'Gui chien dich tai kich hoat (Re-engagement Campaign)'
        WHEN num_of_products >= 3 
            THEN 'Tu van gop goi san pham va mien phi quan ly tai khoan'
        ELSE 'Cham soc dinh ky tieu chuan'
    END AS action_suggested
FROM customer_base
ORDER BY risk_score DESC, balance DESC;
```

---

## 📊 5. Báo cáo Trực quan trên Power BI (Interactive Dashboard)

### Các chỉ số cốt lõi (Core DAX Measures)
- **Tỷ lệ rời bỏ (Churn Rate %):**
  $$\text{Churn Rate} = \frac{\text{Churned Customers}}{\text{Total Customers}} = 20.37\%$$
- **Tỷ lệ giữ chân (Retention Rate %):** `79.63%`
- **Vốn đang chịu rủi ro (Capital at Risk):** `185.59M EUR` (tổng số dư của nhóm khách hàng chưa rời đi nhưng có điểm rủi ro cao $\ge 60$).

---

## 💡 6. Khuyến nghị Chiến lược (Strategic Recommendations)

1. **Thiết kế gói sản phẩm đặc quyền cho thị trường Đức:** Tăng lãi suất bậc thang cho các tài khoản tiền gửi $> 100.000$ EUR để hạn chế dòng tiền chảy sang các ngân hàng đối thủ.
2. **Tái cấu trúc biểu phí gói combo:** Áp dụng chính sách miễn phí quản lý tài khoản khi khách hàng sử dụng từ 3 sản phẩm trở lên, biến combo thành lợi ích thay vì gánh nặng chi phí.
3. **Cải tiến giao diện Mobile Banking cho người lớn tuổi:** Đơn giản hóa luồng chuyển tiền/tiết kiệm, bổ sung đường dây nóng hỗ trợ ưu tiên cho nhóm khách hàng $> 50$ tuổi.
4. **Tự động hóa chăm sóc khách hàng theo ma trận rủi ro:** Phân luồng tức thì danh sách khách hàng có `risk_score >= 70` và số dư lớn để đội ngũ Giám đốc Quan hệ Khách hàng (RM) can thiệp trực tiếp trước khi phát sinh yêu cầu tất toán tài khoản.

---

## 📁 7. Cấu trúc Thư mục Repository

```plaintext
bank-customer-retention-analytics/
├── data/
│   └── raw_bank_churn.csv          # Dữ liệu nguồn
├── images/
│   ├── erd_model.png               # Sơ đồ Star Schema
│   └── dashboard_overview.png      # Ảnh chụp Dashboard Power BI
├── sql/
│   ├── 01_schema_modeling.sql      # Khởi tạo bảng Fact & Dimension
│   ├── 02_diagnostic_analysis.sql  # Bộ truy vấn chẩn đoán nguyên nhân
│   └── 03_risk_scoring_matrix.sql  # Logic CTE tính điểm & phân luồng hành động
├── powerbi/
│   └── bank_retention_bi.pbix      # File Power BI hoàn chỉnh
└── README.md
```