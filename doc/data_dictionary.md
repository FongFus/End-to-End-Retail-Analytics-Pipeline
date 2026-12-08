# Data Dictionary — Gold Layer (`RETAIL_DW.GOLD`)

Tài liệu này mô tả cấu trúc mô hình dữ liệu hình sao (**Star Schema**) và bảng kiểm toán đối soát phục vụ trực tiếp cho hệ thống báo cáo Power BI.

---

## 1. `GOLD.FACT_SALES`
* **Mô tả:** Bảng sự kiện trung tâm lưu trữ chi tiết từng dòng sản phẩm trong đơn hàng.
* **Grain (Độ chi tiết):** 1 dòng = 1 sản phẩm (`order_item_id`) thuộc một đơn hàng (`order_id`).

| Tên cột | Kiểu dữ liệu | Khóa | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `sales_key` | VARCHAR / NUMBER | PK | Khóa chính định danh duy nhất cho từng dòng bán hàng. |
| `order_id` | VARCHAR | Degenerate Dim | Mã đơn hàng gốc dùng để đếm tổng số đơn (`DISTINCTCOUNT`). |
| `customer_key` | VARCHAR | FK | Khóa ngoại liên kết tới `DIM_CUSTOMERS`. |
| `product_key` | VARCHAR | FK | Khóa ngoại liên kết tới `DIM_PRODUCTS`. |
| `date_key` | DATE / NUMBER | FK | Khóa ngoại liên kết tới `DIM_DATE` (theo ngày đặt hàng). |
| `sales_amount` | NUMBER(10,2) | Metric | Giá trị bán của sản phẩm (chưa bao gồm phí vận chuyển). |
| `freight_amount` | NUMBER(10,2) | Metric | Phí vận chuyển phân bổ cho sản phẩm trong đơn hàng. |
| `total_order_item_value` | NUMBER(10,2) | Metric | Tổng tiền khách hàng thanh toán (`sales_amount + freight_amount`). |
| `delivery_days` | NUMBER(10,2) | Metric | Số ngày thực tế từ lúc đặt hàng đến khi giao thành công. |

---

## 2. `GOLD.DIM_CUSTOMERS`
* **Mô tả:** Bảng chiều lưu trữ thông tin định danh và vị trí địa lý của khách hàng.
* **Grain:** 1 dòng = 1 khách hàng duy nhất (`customer_unique_id` hoặc `customer_id`).

| Tên cột | Kiểu dữ liệu | Khóa | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `customer_key` | VARCHAR | PK | Khóa chính của bảng chiều khách hàng. |
| `customer_unique_id` | VARCHAR | Attribute | Mã định danh duy nhất của khách hàng trên toàn hệ thống. |
| `customer_city` | VARCHAR | Attribute | Tên thành phố của khách hàng. |
| `customer_state` | VARCHAR | Attribute | Mã bang viết tắt tại Brazil (VD: `SP`, `RJ`, `MG`). |

---

## 3. `GOLD.DIM_PRODUCTS`
* **Mô tả:** Bảng chiều lưu trữ thuộc tính vật lý và phân loại ngành hàng của sản phẩm.
* **Grain:** 1 dòng = 1 mã sản phẩm (`product_id`).

| Tên cột | Kiểu dữ liệu | Khóa | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `product_key` | VARCHAR | PK | Khóa chính của bảng chiều sản phẩm. |
| `product_category_name_english` | VARCHAR | Attribute | Tên danh mục sản phẩm đã chuẩn hóa sang tiếng Anh. |
| `product_weight_g` | NUMBER | Attribute | Trọng lượng sản phẩm tính bằng gram. |

---

## 4. `GOLD.DIM_DATE`
* **Mô tả:** Bảng chiều thời gian chuẩn hóa phục vụ phân tích chuỗi thời gian và các hàm DAX Time Intelligence (`DATEADD`).
* **Grain:** 1 dòng = 1 ngày dương lịch.

| Tên cột | Kiểu dữ liệu | Khóa | Mô tả nghiệp vụ |
| :--- | :--- | :--- | :--- |
| `date_key` | DATE / NUMBER | PK | Khóa chính định dạng ngày (`YYYY-MM-DD` hoặc `YYYYMMDD`). |
| `full_date` | DATE | Attribute | Giá trị ngày tháng năm đầy đủ. |
| `year` | NUMBER | Attribute | Năm dương lịch (VD: `2017`, `2018`). |
| `quarter` | NUMBER | Attribute | Quý trong năm (`1` đến `4`). |
| `month` | NUMBER | Attribute | Tháng trong năm (`1` đến `12`). |
| `year_month` | VARCHAR | Attribute | Chuỗi năm-tháng (`YYYY-MM`) dùng để sắp xếp đúng thứ tự trục X. |

---

## 5. `GOLD.AUDIT_RECONCILIATION`
* **Mô tả:** Bảng đối soát tự động kiểm tra tính toàn vẹn dữ liệu giữa tầng `SILVER` và tầng `GOLD` sau mỗi lần chạy pipeline.

| Tên cột | Kiểu dữ liệu | Mô tả nghiệp vụ |
| :--- | :--- | :--- |
| `check_name` | VARCHAR | Tên tiêu chí kiểm thử (Row Count, Total Revenue, Total Freight). |
| `source_table` | VARCHAR | Bảng nguồn đối chiếu (`SILVER.ORDER_ITEMS`). |
| `target_table` | VARCHAR | Bảng đích đối chiếu (`GOLD.FACT_SALES`). |
| `source_value` | NUMBER | Giá trị tổng hợp đo được tại tầng Silver. |
| `target_value` | NUMBER | Giá trị tổng hợp đo được tại tầng Gold. |
| `variance` | NUMBER | Độ lệch (`source_value - target_value`). Kỳ vọng bằng `0`. |
| `status` | VARCHAR | Trạng thái kiểm thử (`PASS` nếu `variance = 0`, ngược lại `FAIL`). |
| `checked_at` | TIMESTAMP | Thời điểm hệ thống thực hiện đối soát. |