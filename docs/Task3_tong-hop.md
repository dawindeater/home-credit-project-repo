# Home Credit Default Risk (Task 3): Phân tích dữ liệu bằng SQL (SQL Server)

> Dữ liệu học tập công khai trên Kaggle (Home Credit Default Risk), không phải dữ liệu của ngân hàng thật.
> Truy vấn: thư mục `sql/`. Đối chiếu Python: `notebooks/Home_Credit_DA_Project.ipynb` (phần TASK 3).
> `TARGET = 1` là "default" theo định nghĩa của dataset, không đồng nhất với nợ xấu (NPL). Kết quả chỉ mô tả mối liên hệ, chưa kết luận về nguyên nhân.

# 1. Tóm tắt

- Nạp bảng sạch `customer_analytic` (307.511 hồ sơ), `bureau_agg`, `prev_agg` vào SQL Server và viết truy vấn trả lời 8/9 câu hỏi của Task 1. Riêng Q6 chuyển sang làm trên Power BI.
- Default rate toàn danh mục là 8,07% (24.825 / 307.511). Kết quả SQL khớp 100% với Python ở cả 3 nhóm chỉ số đối chiếu.
- Các nhóm rủi ro cao rõ nhất: khách đang quá hạn ở bureau (15,90%, lift 1,97, nhưng chỉ có 3.397 khách), khách ≤ 25 tuổi (12,30%, lift 1,52), khách từng bị từ chối (10,32%, lift 1,28, chiếm 32,6% hồ sơ) và khách không có lịch sử bureau (10,12%, lift 1,25, chiếm 14,3%).
- Default rate giảm đều theo tuổi, từ 12,30% (≤ 25) xuống 5,22% (> 55). Giả thuyết về tuổi ở Task 1 vẫn đúng trên bảng sạch.
- Gánh nặng nợ không làm default rate tăng đều. Theo khoản vay / thu nhập, đường default rate có dạng chữ U ngược: cao nhất ở Q3 (8,93%), thấp nhất ở hai đầu. Theo trả góp / thu nhập, default rate tăng dần từ 7,20% lên 8,70% rồi giảm nhẹ ở Q5.
- Khi nạp dữ liệu, wizard Import Flat File làm mất 222 ô. Lỗi này được phát hiện nhờ đếm NULL và đã sửa (mục 2.2).

# 2. Công cụ và nạp dữ liệu

## 2.1 Công cụ

| Việc | Công cụ |
|---|---|
| Lưu dữ liệu, chạy truy vấn | SQL Server + SSMS, database `HomeCredit` |
| Nạp CSV | SSMS: Tasks > Import Flat File |
| Đối chiếu | Python (pandas) trên Google Colab, cùng file CSV |

Chọn SQL Server vì công cụ này phổ biến trong môi trường ngân hàng và Power BI kết nối thẳng được ở Task 4–5.

## 2.2 Kiểm tra sau khi nạp (`sql/pre_task3.sql`)

| Kiểm tra | Kết quả |
|---|---|
| Số dòng `customer_analytic` / `bureau_agg` / `prev_agg` | 307.511 / 263.491 / 291.057 |
| Khóa `SK_ID_CURR` duy nhất ở cả 3 bảng | Đạt |
| Default rate tổng | 0,0807 |
| `LEFT JOIN` với `bureau_agg` / `prev_agg`: số khách ghép được = số cờ `FLAG_HAS_*` = 1 | 263.491 / 291.057, đạt |
| NULL ở `DAYS_EMPLOYED` = số cờ 365243 | 55.374 = 55.374, đạt (sau khi sửa) |

**Sự cố khi import và cách xử lý:**

| Vấn đề | Nguyên nhân | Phát hiện | Xử lý |
|---|---|---|---|
| 220 ô `BUR_OVERDUE_COUNT` thành NULL | Wizard tự đặt kiểu `bit` (chỉ nhận 0/1), các giá trị ≥ 2 bị bỏ | Cảnh báo "cells may have been dropped" và đếm NULL (220, đúng ra phải là 0) | Xóa bảng, nạp lại với kiểu `float` |
| 2 ô `DAYS_EMPLOYED` thành NULL | Giá trị gốc bằng 0 (`0.0` trong CSV) không được wizard đọc | NULL = 55.376, lớn hơn số cờ 55.374; lọc ra 2 hồ sơ 127568, 241013 rồi đối chiếu giá trị gốc bằng Python | `UPDATE ... SET DAYS_EMPLOYED = 0` cho đúng 2 hồ sơ này |
| `FLAG_DAYS_EMPLOYED_ANOM` kiểu `bit`, không dùng được `SUM` | Wizard tự đoán kiểu | Lỗi Msg 8117 | Đổi kiểu sang `int` / `float` |

Bài học rút ra: sau khi nạp, luôn kiểm tra kiểu cột (`INFORMATION_SCHEMA.COLUMNS`) và đếm NULL để so với số đã biết từ bước làm sạch, không tin hoàn toàn vào công cụ import.

# 3. Kết quả theo câu hỏi

Cách tính chung: tỷ trọng = `COUNT(*) / SUM(COUNT(*)) OVER ()`; default rate = `AVG(TARGET * 1.0)`; lift = default rate nhóm / default rate toàn danh mục (lấy bằng subquery, không gõ cứng).

## Q1. Default rate toàn danh mục

| Số hồ sơ | Số default | Default rate |
|---|---|---|
| 307.511 | 24.825 | 8,07% |

## Q2, Q3. Default rate và tỷ trọng theo phân khúc (`sql/task3.sql`)

**Theo loại hợp đồng**

| Loại hợp đồng | Số hồ sơ | Tỷ trọng | Default rate | Lift |
|---|---|---|---|---|
| Cash loans | 278.232 | 90,48% | 8,35% | 1,03 |
| Revolving loans | 29.279 | 9,52% | 5,48% | 0,68 |

Cash loans chiếm hơn 90% hồ sơ và có default rate cao hơn Revolving loans khoảng 2,9 điểm %. Vì vậy default rate toàn danh mục gần như do Cash loans quyết định.

**Theo nhóm tuổi**

| Nhóm tuổi | Số hồ sơ | Tỷ trọng | Default rate | Lift |
|---|---|---|---|---|
| ≤ 25 | 12.159 | 3,95% | 12,30% | 1,52 |
| 25–35 | 72.302 | 23,51% | 10,67% | 1,32 |
| 35–45 | 84.274 | 27,41% | 8,40% | 1,04 |
| 45–55 | 70.077 | 22,79% | 7,06% | 0,87 |
| > 55 | 68.699 | 22,34% | 5,22% | 0,65 |

Default rate giảm đều qua từng nhóm tuổi; nhóm ≤ 25 cao gấp khoảng 2,4 lần nhóm > 55. Nhóm lớn nhất là 35–45 (27,4%), có default rate sát mức chung (lift 1,04). Trong các chiều đã xét, tuổi là chiều tách rủi ro rõ nhất.

**Theo nghề nghiệp** (8 nghề có default rate cao nhất, xếp hạng bằng `RANK()`)

| Hạng | Nghề | Số hồ sơ | Tỷ trọng | Default rate | Lift |
|---|---|---|---|---|---|
| 1 | Low-skill Laborers | 2.093 | 0,68% | 17,15% | 2,12 |
| 2 | Drivers | 18.603 | 6,05% | 11,33% | 1,40 |
| 3 | Waiters/barmen staff | 1.348 | 0,44% | 11,28% | 1,40 |
| 4 | Security staff | 6.721 | 2,19% | 10,74% | 1,33 |
| 5 | Laborers | 55.186 | 17,95% | 10,58% | 1,31 |
| 6 | Cooking staff | 5.946 | 1,93% | 10,44% | 1,29 |
| 7 | Sales staff | 32.102 | 10,44% | 9,63% | 1,19 |
| 8 | Cleaning staff | 4.653 | 1,51% | 9,61% | 1,19 |

Các nghề lao động phổ thông và dịch vụ đứng đầu về default rate. Low-skill Laborers cao nhất (17,15%) nhưng là nhóm nhỏ (2.093 hồ sơ). Laborers (17,95% hồ sơ) và Sales staff (10,44%) vừa lớn vừa có lift > 1,1, nên đây là hai nghề ảnh hưởng nhiều hồ sơ nhất trong nhóm rủi ro cao. Khi dựng ma trận trên Power BI, hai nghề này là ứng viên cho ô "siết thẩm định".

**Nhóm lớn nhất (Q3):** theo loại hợp đồng là Cash loans (90,48%); theo tuổi là 35–45 (27,41%); theo nghề là `Not stated` (96.391 hồ sơ, 31,35%, số từ Task 2), tiếp theo là Laborers (17,95%). `Not stated` không phải một nghề thật, phần lớn nhóm này là người đã nghỉ hưu.

## Q4. Gánh nặng nợ (`sql/task3.sql`)

**Khoản vay / thu nhập** (5 band theo phân vị)

| Band | Tỷ lệ | Số hồ sơ | Default rate | Lift |
|---|---|---|---|---|
| Q1 | 0,00–1,82 | 61.539 | 7,34% | 0,91 |
| Q2 | 1,82–2,76 | 61.502 | 8,57% | 1,06 |
| Q3 | 2,76–3,91 | 61.466 | 8,93% | 1,11 |
| Q4 | 3,91–5,77 | 61.505 | 8,28% | 1,03 |
| Q5 | 5,77–84,74 | 61.499 | 7,25% | 0,90 |

Default rate tăng từ Q1 lên Q3 rồi giảm lại; Q5 (khoản vay lớn nhất so với thu nhập) thấp ngang Q1. Như vậy tỷ lệ khoản vay / thu nhập cao chưa đi kèm rủi ro cao. Ở Task 8 cần xem nhóm Q5 là những ai (ví dụ khoản vay mua hàng giá trị lớn, hoặc hồ sơ được thẩm định kỹ hơn); hiện chưa kết luận.

**Trả góp / thu nhập**

| Band | Tỷ lệ | Số hồ sơ | Default rate | Lift |
|---|---|---|---|---|
| Q1 | 0,0002–0,104 | 61.500 | 7,20% | 0,89 |
| Q2 | 0,104–0,144 | 61.507 | 7,83% | 0,97 |
| Q3 | 0,144–0,186 | 61.494 | 8,13% | 1,01 |
| Q4 | 0,186–0,247 | 61.522 | 8,70% | 1,08 |
| Q5 | 0,247–1,876 | 61.476 | 8,52% | 1,05 |

Bảng này bỏ 12 hồ sơ thiếu số tiền trả góp. Default rate tăng dần từ Q1 đến Q4, sang Q5 thì giảm nhẹ. Tỷ lệ trả góp / thu nhập (gần với DTI) có liên hệ cùng chiều với default rate rõ hơn tỷ lệ khoản vay / thu nhập, nhưng chênh lệch giữa band thấp nhất và cao nhất chỉ khoảng 1,5 điểm %.

## Q5. Từng bị từ chối

| Từng bị từ chối | Số hồ sơ | Tỷ trọng | Default rate | Lift |
|---|---|---|---|---|
| 0 (chưa) | 207.217 | 67,39% | 6,98% | 0,87 |
| 1 (có) | 100.294 | 32,61% | 10,32% | 1,28 |

Khoảng 1/3 khách từng có ít nhất một hồ sơ bị từ chối, và nhóm này có default rate cao hơn nhóm chưa bị từ chối khoảng 3,3 điểm %. Nhóm vừa lớn vừa rủi ro cao nên đáng để bộ phận thẩm định chú ý.

## Q9. Có / không có lịch sử bureau

| Có bureau | Số hồ sơ | Tỷ trọng | Default rate | Lift |
|---|---|---|---|---|
| 0 (không) | 44.020 | 14,31% | 10,12% | 1,25 |
| 1 (có) | 263.491 | 85,69% | 7,73% | 0,96 |

Khách không có lịch sử tín dụng ở tổ chức khác chiếm 14,3% hồ sơ, default rate cao hơn nhóm có bureau khoảng 2,4 điểm %. Nếu muốn mở rộng cho nhóm này thì cần thêm tiêu chí khác (tuổi, thu nhập, lịch sử tại Home Credit), không nên mở rộng đồng loạt.

## Q7. Quá hạn ở bureau (chỉ khách có bureau)

| Đang quá hạn | Số hồ sơ | Tỷ trọng (trong nhóm có bureau) | Default rate | Lift |
|---|---|---|---|---|
| 0 (không) | 260.094 | 98,71% | 7,62% | 0,94 |
| 1 (có) | 3.397 | 1,29% | 15,90% | 1,97 |

Khách đang có khoản quá hạn ở tổ chức khác có default rate gấp khoảng 2 lần mức chung, cao nhất trong các cờ đã xét. Tuy vậy nhóm này rất nhỏ (3.397 khách, khoảng 1,1% toàn danh mục). Đây là tín hiệu rủi ro mạnh nhưng ảnh hưởng ít hồ sơ, nên phù hợp làm quy tắc cảnh báo khi thẩm định hơn là làm chiều phân khúc chính.

## Q8. Loại hợp đồng của hồ sơ cũ gần nhất

| Loại hợp đồng gần nhất | Số hồ sơ | Tỷ trọng (trong nhóm có hồ sơ cũ) | Default rate | Lift |
|---|---|---|---|---|
| Cash loans | 130.804 | 44,95% | 8,32% | 1,03 |
| Consumer loans | 129.050 | 44,35% | 7,66% | 0,95 |
| Revolving loans | 31.131 | 10,70% | 9,86% | 1,22 |

Bảng này bỏ khách chưa có hồ sơ cũ và 72 khách có loại hợp đồng `XNA`. Khách có hồ sơ gần nhất là Revolving loans có default rate cao nhất (9,86%), trong khi với hợp đồng hiện tại thì Revolving lại thấp nhất (Q2). Hai chỉ số này đo hai thứ khác nhau (sản phẩm đang vay và lịch sử sản phẩm), nên cần xem riêng, không gộp lại.

## Q6. Ma trận quy mô × rủi ro

Chưa làm bằng SQL. Phần này chuyển sang dựng trên Power BI ở Task 4–5 (DAX), với các ngưỡng đã chốt: nhóm lớn khi ≥ 10% hồ sơ; vùng trung tính lift 0,9–1,1; loại nhóm < 500 hồ sơ; mỗi ma trận chỉ dùng một chiều phân khúc.

# 4. So sánh với giả thuyết Task 1

| Giả thuyết Task 1 (trên dữ liệu thô) | Kết quả Task 3 (bảng sạch) | Kết luận |
|---|---|---|
| Default rate giảm theo tuổi (≤ 25: 12,30%, > 55: 5,22%) | 12,30% → 5,22% | Giữ nguyên |
| Low-skill Laborers 17,15%, Waiters 11,28% cao; Accountants 4,83% thấp | Low-skill Laborers 17,15%, Waiters/barmen staff 11,28% | Giữ nguyên (Accountants chưa có trong kết quả đã chạy) |
| Cash loans 8,35% vs Revolving 5,48% | 8,35% vs 5,48% | Giữ nguyên |
| Học vấn thấp default cao hơn | Chưa chạy truy vấn theo học vấn | Bổ sung sau |

Các số không đổi vì bước làm sạch ở Task 2 không xóa hồ sơ và không sửa `TARGET`, tuổi, nghề hay loại hợp đồng.

# 5. Đối chiếu SQL vs Python

| Chỉ số | SQL Server | Python | Khớp? |
|---|---|---|---|
| Default rate tổng | 0,0807 | 0,0807 | Có |
| Số hồ sơ theo `AGE_BAND` (≤ 25 / 25–35 / 35–45 / 45–55 / > 55) | 12.159 / 72.302 / 84.274 / 70.077 / 68.699 | 12.159 / 72.302 / 84.274 / 70.077 / 68.699 | Có |
| Default rate theo `AGE_BAND` | 0,12304 / 0,10673 / 0,08405 / 0,07058 / 0,05216 | 0,1230 / 0,1067 / 0,0840 / 0,0706 / 0,0522 | Có (chỉ khác số chữ số làm tròn) |
| Số hồ sơ theo `FLAG_HAS_BUREAU` (0 / 1) | 44.020 / 263.491 | 44.020 / 263.491 | Có |
| Tỷ trọng theo `FLAG_HAS_BUREAU` | 0,1431 / 0,8569 | 0,1431 / 0,8569 | Có |
| Default rate theo `FLAG_HAS_BUREAU` | 0,1012 / 0,0773 | 0,1012 / 0,0773 | Có |

Kết quả truy vấn trên SSMS:

![Kết quả truy vấn Task 3 trên SSMS](images/task3_sql.png)

Kết quả đối chiếu bằng pandas:

![Đối chiếu Task 3 bằng Python](images/task3_python_check.png)

# 6. Bảng 9 câu hỏi (cập nhật cột Answer)

| # | Câu hỏi | Answer (mức số liệu) | Cập nhật |
|---|---|---|---|
| 1 | Default rate toàn danh mục? | 8,07% (24.825 / 307.511 hồ sơ) | |
| 2 | Default rate theo tuổi, thu nhập, nghề, học vấn, loại hợp đồng? | Tuổi: giảm từ 12,30% (≤ 25) xuống 5,22% (> 55). Nghề: cao nhất là Low-skill Laborers 17,15%, Drivers 11,33%, Laborers 10,58%. Hợp đồng: Cash 8,35%, Revolving 5,48%. Thu nhập, học vấn: chưa chạy | Thu nhập, học vấn bổ sung sau |
| 3 | Nhóm nào chiếm tỷ trọng lớn nhất? | Cash loans 90,48%; tuổi 35–45 27,41%; nghề `Not stated` 31,35%, sau đó Laborers 17,95% | |
| 4 | Default rate theo band khoản vay / thu nhập và trả góp / thu nhập? | Khoản vay / thu nhập: dạng U ngược, cao nhất Q3 8,93%, thấp nhất Q5 7,25%. Trả góp / thu nhập: tăng từ 7,20% (Q1) lên 8,70% (Q4), Q5 8,52% | |
| 5 | Từng bị từ chối có default rate khác không? | Có: 10,32% (lift 1,28) so với 6,98%; nhóm từng bị từ chối chiếm 32,61% | |
| 6 | Nhóm nào vừa lớn vừa có default rate thấp? | Chưa làm | Chuyển sang Power BI (Task 4–5) |
| 7 | Quá hạn ở bureau gắn với default rate cao hơn? | Có: 15,90% (lift 1,97) so với 7,62%; nhóm quá hạn chỉ có 3.397 khách | |
| 8 | Default rate theo loại hợp đồng của hồ sơ cũ? | Revolving 9,86%, Cash 8,32%, Consumer 7,66% (theo hồ sơ gần nhất, bỏ XNA) | Chưa làm theo kênh bán |
| 9 | Nhóm không có bureau cao hay thấp hơn, lớn cỡ nào? | Cao hơn: 10,12% (lift 1,25) so với 7,73%; chiếm 14,31% (44.020 hồ sơ) | |

# 7. Kỹ thuật SQL đã dùng

| Kỹ thuật | Dùng ở đâu |
|---|---|
| `GROUP BY`, `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` | Mọi truy vấn phân khúc |
| `CASE WHEN` | Đếm NULL có điều kiện khi kiểm tra dữ liệu |
| `LEFT JOIN` | Kiểm tra cờ `FLAG_HAS_BUREAU`, `FLAG_HAS_PREV` và kiểm tra JOIN không nhân bản dòng |
| Window function `SUM(COUNT(*)) OVER ()` | Tính tỷ trọng mà không gõ cứng tổng |
| Window function `RANK() OVER (ORDER BY ...)` | Xếp hạng nghề theo default rate |
| Subquery | Lấy default rate toàn danh mục làm mẫu số cho lift |
| `WHERE` lọc trước khi gộp | Q4 (bỏ NULL), Q7 (chỉ khách có bureau), Q8 (bỏ NULL, XNA) |
| `UNION ALL` | Gộp kết quả kiểm tra số dòng của 3 bảng |
| `INFORMATION_SCHEMA.COLUMNS`, `ALTER TABLE`, `UPDATE` | Kiểm tra và sửa kiểu cột, vá dữ liệu sau khi import |

# 8. Output

| File | Nội dung |
|---|---|
| `sql/pre_task3.sql` | Kiểm tra sau khi nạp (kiểu cột, số dòng, khóa, default rate, NULL, JOIN) và vá 2 ô `DAYS_EMPLOYED` |
| `sql/task3.sql` | Q1, Q2, Q3, Q4, Q5, Q7, Q8, Q9 |
| `docs/images/task3_sql.png` | Kết quả các truy vấn trong `task3.sql` trên SSMS |
| `docs/images/task3_python_check.png` | Kết quả cell pandas đối chiếu |
| `notebooks/Home_Credit_DA_Project.ipynb` (phần TASK 3) | Cell pandas đối chiếu với SQL |

# 9. Tồn đọng chuyển sang Task 4–5

- Q6 (ma trận quy mô × rủi ro): dựng bằng DAX trên Power BI với các ngưỡng ở mục 3.
- Chưa chạy: default rate theo `INCOME_BAND`, `EDUCATION_GROUP` (chưa có truy vấn trong `sql/task3.sql`), nghề từ hạng 9 trở xuống, kênh bán của hồ sơ cũ (`PREV_LAST_CHANNEL`).
- Số liệu để dashboard đối chiếu: default rate tổng 8,07%; các số theo tuổi, loại hợp đồng, bureau, từng bị từ chối như ở mục 3.
- Chiều nên đưa lên dashboard: tuổi (tách rủi ro rõ nhất), nghề, từng bị từ chối, có bureau. Khoản vay / thu nhập không tăng đều nên khi trình bày cần kèm giải thích.
- Câu hỏi "vì sao" để trả lời ở Task 8: vì sao band khoản vay / thu nhập cao nhất lại có default rate thấp; vì sao khách có hồ sơ cũ Revolving có default rate cao trong khi hợp đồng Revolving hiện tại lại thấp; nhóm không có bureau tập trung ở độ tuổi, nghề nào.
- Kết nối Power BI: có thể nối thẳng vào database `HomeCredit` trên SQL Server thay vì đọc lại CSV.
