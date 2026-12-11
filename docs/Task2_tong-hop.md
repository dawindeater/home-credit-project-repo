# Home Credit Default Risk – Task 2: Xử lý và làm sạch dữ liệu (Python & Power Query)

> Dữ liệu học tập công khai (Kaggle – Home Credit Default Risk), không phải dữ liệu của ngân hàng thật.
> Notebook: `notebooks/Home_Credit_DA_Project.ipynb` (phần **TASK 2**). Power Query: `powerbi/Task2_power-query.m`.

---

# 1. Tóm tắt

- Làm sạch 3 bảng `application_train`, `bureau`, `previous_application` bằng Python (pandas), làm lại phần chính bằng Power Query và đối chiếu: **6/6 chỉ số khớp**.
- Nguyên tắc: **không xóa hồ sơ** của app (giữ đủ 307.511 dòng), dòng có vấn đề thì **gắn cờ**, không điền giá trị thiếu bằng trung bình.
- Gộp `bureau` và `previous_application` về **1 dòng / khách** trước khi nối, để không nhân bản dòng.
- Kết quả: bảng phân tích `customer_analytic` (307.511 × 43), default rate giữ nguyên **8,07%**, 9/9 kiểm tra chất lượng đạt.
- Phát hiện mới so với Task 1: mã đặc biệt `365243` cũng có ở 5 cột `DAYS_*` của `previous_application`.

---

# 2. Các việc đã làm

## 2.1 application_train

| #   | Việc                                                   | Cách xử lý                                                                                                                                                             | Số dòng ảnh hưởng | Lý do                                                                                                                   |
| --- | ------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------- | ----------------------------------------------------------------------------------------------------------------------- |
| A   | Chọn cột                                               | Giữ 18/122 cột phục vụ 9 câu hỏi; bỏ 39 cột nhà ở, `OWN_CAR_AGE`, `EXT_SOURCE_1`                                                                                       | –                 | Không phục vụ câu hỏi nào, thiếu > 50%; file gốc giữ nguyên                                                             |
| B1  | `DAYS_EMPLOYED = 365243` (#1 Task 1)                   | Tạo `FLAG_DAYS_EMPLOYED_ANOM = 1`, thay giá trị bằng NaN                                                                                                               | 55.374            | Không phải số ngày thật; nhóm có default rate khác (5,4%) nên không xóa                                                 |
| B2  | `ORGANIZATION_TYPE = XNA`                              | Đổi thành `Not applicable`                                                                                                                                             | 55.374            | Trùng 100% nhóm B1 (pensioner/unemployed) → nghĩa là không đi làm, không phải lỗi                                       |
| B3  | Thu nhập cực đoan (#4)                                 | Gắn `FLAG_INCOME_OUTLIER` khi > p99,9 (900.000)                                                                                                                        | 278               | Không xóa; band thu nhập chia theo phân vị nên không bị outlier kéo lệch                                                |
| B4  | `CODE_GENDER = XNA` (#5)                               | Thay NaN                                                                                                                                                               | 4                 | Loại khi phân tích theo giới tính                                                                                       |
| C1  | `OCCUPATION_TYPE` thiếu 31,3%                          | Đổi NaN thành `Not stated`                                                                                                                                             | 96.391            | Thiếu không ngẫu nhiên: 55.372 dòng thuộc nhóm B1 (gần như toàn bộ pensioner không khai nghề, đúng giả thuyết 4 Task 1) |
| C2  | `AMT_ANNUITY` (12), `AMT_GOODS_PRICE` (278) thiếu (#7) | Giữ NaN                                                                                                                                                                | 290               | Ít dòng, điền sẽ tạo số giả                                                                                             |
| D   | Chuẩn hóa                                              | `str.strip()` cột chữ; `FLAG_OWN_CAR`, `FLAG_OWN_REALTY` Y/N → 1/0                                                                                                     | –                 | Đồng nhất kiểu dữ liệu                                                                                                  |
| E4  | Nhóm quá nhỏ (#6)                                      | `INCOME_TYPE_GROUP`: gộp Unemployed, Student, Businessman, Maternity leave (55 hồ sơ) thành `Other`; `EDUCATION_GROUP`: gộp Academic degree (164) vào Higher education | 219               | Nhóm < 500 hồ sơ làm default rate dao động mạnh; cột gốc giữ nguyên                                                     |

Không dùng `to_datetime`: dataset không có ngày lịch, chỉ có số ngày tương đối (`DAYS_*`).

## 2.2 Cột dẫn xuất 

| Cột                                                        | Công thức / quy tắc                                                   | Phục vụ           |
| ---------------------------------------------------------- | --------------------------------------------------------------------- | ----------------- |
| `AGE`                                                      | `-DAYS_BIRTH / 365`                                                   | Q2                |
| `AGE_BAND`                                                 | ≤25, 25–35, 35–45, 45–55, >55 (giữ mốc Task 1)                        | KPI 2, Q2, Q3, Q6 |
| `YEARS_EMPLOYED`                                           | `-DAYS_EMPLOYED / 365` (NaN ở nhóm cờ B1)                             | Phân tích phụ     |
| `CREDIT_INCOME_RATIO`                                      | `AMT_CREDIT / AMT_INCOME_TOTAL`; trung vị 3,3 lần, max 84,7           | KPI 3, Q4         |
| `ANNUITY_INCOME_RATIO`                                     | `AMT_ANNUITY / AMT_INCOME_TOTAL`; trung vị 16%, max 188%; 12 dòng NaN | KPI 4, Q4         |
| `INCOME_BAND`, `CREDIT_INCOME_BAND`, `ANNUITY_INCOME_BAND` | 5 nhóm Q1–Q5 theo phân vị (`qcut`)                                    | Q2, Q4            |
| `FLAG_HAS_BUREAU`                                          | 1 nếu khách có trong bureau                                           | KPI 5, Q9         |
| `FLAG_EVER_REFUSED`                                        | 1 nếu khách từng có hồ sơ cũ bị Refused                               | KPI 6, Q5         |
| `FLAG_BUR_OVERDUE`                                         | 1 nếu có ít nhất 1 khoản ở bureau quá hạn > 0 ngày                    | Q7                |
| `PREV_LAST_CONTRACT_TYPE`, `PREV_LAST_CHANNEL`             | Loại hợp đồng, kênh của hồ sơ cũ gần nhất                             | Q8                |

**Lưu ý band thu nhập:** 5 band không đều nhau (Q1 63.671 · Q2 85.756 · Q3 35.453 · Q4 75.513 · Q5 47.118) vì thu nhập hay khai số tròn (135.000, 225.000...), nhiều hồ sơ trùng một mốc phân vị. Chấp nhận, nhưng khi so sánh default rate phải ghi kèm số hồ sơ mỗi band.

| Band | Khoảng thu nhập |
|---|---|
| Q1 | 25.650 – 99.000 |
| Q2 | 99.031,5 – 135.000 |
| Q3 | 135.256,5 – 162.000 |
| Q4 | 162.279 – 225.000 |
| Q5 | 225.112,5 – 117.000.000 |

## 2.3 bureau

| # | Việc | Kết quả / xử lý |
|---|---|---|
| 1 | Lọc theo app | Loại 251.103 dòng của khách không thuộc app; còn 1.465.325 dòng của 263.491 khách (trung vị 4 khoản/khách, tối đa 116) |
| 2 | Tiền tệ (#8) | currency 1 chiếm 99,9%; 3 loại còn lại 1.231 dòng. Bảng gộp không cộng cột tiền nên không bị ảnh hưởng |
| 3 | Giá trị bất thường (Task 1 chưa kiểm tra) | `DAYS_CREDIT_ENDDATE` từ -42.060 đến 31.199 ngày (khoảng ±100 năm); dư nợ âm 8.418 dòng; `AMT_CREDIT_SUM` max 396 triệu. **Chỉ ghi nhận**, vì các cột này chưa dùng trong bảng gộp |
| 4 | Phân bố quá hạn | Chỉ 3.706 khoản (0,25%) quá hạn > 0 ngày; 1.991 khoản > 30 ngày. `CREDIT_ACTIVE`: Closed 917.733, Active 541.919, Sold 5.653, Bad debt 20 |
| 5 | Chốt định nghĩa cờ quá hạn | `FLAG_BUR_OVERDUE = 1` khi có ít nhất 1 khoản quá hạn > 0 ngày (đúng như Q7 ở Task 1) |
| 6 | Gộp về 1 dòng / khách → `bur_agg` | `BUR_LOAN_COUNT`, `BUR_ACTIVE_COUNT`, `BUR_MAX_DAY_OVERDUE`, `BUR_OVERDUE_COUNT`, `FLAG_BUR_OVERDUE`; 263.491 dòng, khóa duy nhất |
| 7 | `AMT_ANNUITY` (thiếu 71,5%), `AMT_CREDIT_MAX_OVERDUE` (65,5%) | Không đưa vào bảng gộp |

## 2.4 previous_application

| # | Việc | Kết quả / xử lý |
|---|---|---|
| 1 | Lọc theo app | Loại 256.513 dòng; còn 1.413.701 hồ sơ cũ của 291.057 khách (trung vị 4 hồ sơ/khách, tối đa 73) |
| 2 | **Mã 365243 ở `DAYS_*` (phát hiện mới)** | `DAYS_FIRST_DRAWING` 799.094 · `DAYS_TERMINATION` 194.000 · `DAYS_LAST_DUE` 180.792 · `DAYS_LAST_DUE_1ST_VERSION` 79.099 · `DAYS_FIRST_DUE` 33.962 dòng → thay tất cả bằng NaN |
| 3 | `DAYS_*` thiếu do hồ sơ chưa giải ngân (#9) | Giữ NaN, thiếu có cấu trúc |
| 4 | `RATE_INTEREST_*` thiếu 99,6% (#9) | Không dùng |
| 5 | XNA / XAP | `CODE_REJECT_REASON = XAP` 1.145.533 dòng (hồ sơ không bị từ chối nên "không áp dụng"); `NAME_CASH_LOAN_PURPOSE`: XAP 786.937, XNA 567.351 → gần như không có thông tin, không dùng; `NAME_CONTRACT_TYPE = XNA` 313 dòng |
| 6 | Cột số bất thường | `AMT_CREDIT`, `AMT_APPLICATION` có giá trị 0; `AMT_DOWN_PAYMENT` min -0,9. Ghi nhận, không dùng trong bảng gộp |
| 7 | Chốt cách gộp loại hợp đồng / kênh (Q8) | Lấy **hồ sơ gần nhất** (`DAYS_DECISION` lớn nhất): Cash 130.804, Consumer 129.050, Revolving 31.131, XNA 72. Lý do: mỗi khách thuộc đúng 1 nhóm, không bị đếm trùng |
| 8 | Gộp về 1 dòng / khách → `prev_agg` | `PREV_APP_COUNT`, `PREV_APPROVED_COUNT`, `PREV_REFUSED_COUNT`, `FLAG_EVER_REFUSED`, `PREV_LAST_CONTRACT_TYPE`, `PREV_LAST_CHANNEL`; 291.057 dòng, khóa duy nhất |

## 2.5 Nối bảng

`app (đã làm sạch)` LEFT JOIN `bur_agg` LEFT JOIN `prev_agg` theo `SK_ID_CURR` → `customer_analytic` (307.511 × 43).

Khách không có bureau / prev: các cột đếm và cờ điền 0; `BUR_MAX_DAY_OVERDUE` và cột loại hợp đồng / kênh để NaN, vì "không có lịch sử" khác "có lịch sử nhưng bằng 0".

---

# 3. Kiểm tra chất lượng sau làm sạch

| #   | Kiểm tra                                       | Kết quả                  |
| --- | ---------------------------------------------- | ------------------------ |
| 1   | Số dòng = 307.511                              | Đạt                      |
| 2   | `SK_ID_CURR` duy nhất                          | Đạt                      |
| 3   | Default rate không đổi                         | Đạt (0,0807)             |
| 4   | Không còn 365243 trong app                     | Đạt (0)                  |
| 5   | Không có `inf` ở cột tỷ lệ                     | Đạt (0)                  |
| 6   | % có bureau                                    | Đạt (85,7%, khớp Task 1) |
| 7   | % có prev                                      | Đạt (94,6%, khớp Task 1) |
| 8   | Tổng `BUR_LOAN_COUNT` = số dòng bureau sau lọc | Đạt                      |
| 9   | Tổng `PREV_APP_COUNT` = số dòng prev sau lọc   | Đạt                      |

---

# 4. Power Query và đối chiếu với Python

Làm lại các bước chính trên Power BI Desktop (Power Query): chọn 18 cột → cột điều kiện `FLAG_DAYS_EMPLOYED_ANOM` → Replace 365243 thành null → Replace XNA, ô trống `OCCUPATION_TYPE` → Trim → Y/N thành 1/0 → cột `AGE`, `AGE_BAND`, 2 cột tỷ lệ → Group By bureau theo `SK_ID_CURR` → Merge (Left Outer) vào app.

Code M đầy đủ: `powerbi/Task2_power-query.m`. 
Ảnh trong: docs/images/

| Chỉ số                                                       | Python                                     | Power BI                                   |
| ------------------------------------------------------------ | ------------------------------------------ | ------------------------------------------ |
| Số dòng app sau làm sạch                                     | 307.511                                    | 307.511                                    |
| `FLAG_DAYS_EMPLOYED_ANOM = 1`                                | 55.374                                     | 55.374                                     |
| `OCCUPATION_TYPE = Not stated`                               | 96.391                                     | 96.391                                     |
| Khách có bureau                                              | 263.491                                    | 263.491                                    |
| Default rate                                                 | 0,0807                                     | 0,0807                                     |
| Số hồ sơ theo `AGE_BAND` (≤25 / 25–35 / 35–45 / 45–55 / >55) | 12.159 / 72.302 / 84.274 / 70.077 / 68.699 | 12.159 / 72.302 / 84.274 / 70.077 / 68.699 |


---

# 5. Output

| File                                     | Nội dung                                                                                      | Vị trí                                               |
| ---------------------------------------- | --------------------------------------------------------------------------------------------- | ---------------------------------------------------- |
| `customer_analytic.csv`                  | Bảng phân tích 1 dòng / hồ sơ, 307.511 × 43 (app sạch + cột dẫn xuất + bureau và prev đã gộp) | Google Drive `home-credit/processed/` (không commit) |
| `bureau_agg.csv`                         | bureau gộp theo khách, 263.491 × 6                                                            | như trên                                             |
| `prev_agg.csv`                           | previous_application gộp theo khách, 291.057 × 7                                              | như trên                                             |
| `notebooks/Home_Credit_DA_Project.ipynb` | Code Task 2 kèm nhận xét từng bước                                                            | Repo                                                 |
| `powerbi/Task2_power-query.m`            | Code M của Power Query và 5 measure DAX đối chiếu                                             | Repo                                                 |
| `docs/images/task2_*.png`                | Applied Steps và ảnh đối chiếu                                                                | Repo                                                 |


