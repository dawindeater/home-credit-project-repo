# Home Credit Default Risk – Task 4: Data model và dashboard Power BI

> Dữ liệu học tập công khai (Kaggle – Home Credit Default Risk), không phải dữ liệu của ngân hàng thật.
> File Power BI: `powerbi/Task4/` (dạng Power BI Project `.pbip`, đọc được trên GitHub). Measure: `powerbi/Task4/Task4_measures.dax`.
> `TARGET = 1` là "default" theo định nghĩa dataset, không đồng nhất với nợ xấu (NPL). Dashboard chỉ mô tả mối liên hệ và gắn nhãn theo ngưỡng, chưa kết luận nguyên nhân.
> File PBIP được dựng với hỗ trợ của công cụ AI; toàn bộ measure và số liệu đã kiểm tra lại bằng số đích sau khi nạp, đối chiếu SQL (Task 3) và tính tay (mục 6, 7).

---

# 1. Tóm tắt

- Nối Power BI thẳng vào SQL Server, database `HomeCredit`, chế độ **Import**: một nguồn sự thật cho SQL và dashboard.
- Model **star schema nhỏ**: fact `customer_analytic` (1 dòng / hồ sơ) + 3 dimension (`dim_age_band`, `dim_occupation`, `dim_bureau`) + 1 bảng rời cho phễu (`dim_step`) + bảng `_Measures`.
- 16 measure DAX, trong đó 7 measure lõi tái sử dụng cho mọi chiều phân khúc (số hồ sơ, default rate, tỷ trọng, lift, nhãn ma trận). Không gõ cứng 307.511 hay 8,07%.
- Dashboard 3 trang theo 3 nhóm người dùng của Task 1: Quản trị rủi ro, Thẩm định, Kinh doanh / Sản phẩm.
- 4 kiểm tra sau khi nạp đều đạt; số trên dashboard khớp SQL Task 3 ở mọi chỉ số đã đối chiếu.
- Hoàn thành **Q6 – ma trận quy mô × rủi ro**: theo tuổi, 25–35 là nhóm "Siết thẩm định", 45–55 và > 55 là "Mở rộng"; theo nghề, Laborers và Sales staff là "Siết thẩm định".

---

# 2. Nạp dữ liệu

| Việc | Quyết định |
|---|---|
| Nguồn | SQL Server, database `HomeCredit`, bảng `dbo.customer_analytic`. Tên server và database để ở 2 tham số Power Query (`SqlServer`, `SqlDatabase`), đổi máy chỉ cần sửa tham số |
| Chế độ | Import. DirectQuery không cần cho 307 nghìn dòng, chậm hơn và hạn chế một số hàm |
| Cột nạp | Chỉ giữ cột dùng trên 3 trang: model còn 17 cột (14 cột gốc + 3 cột thêm). `AGE`, `FLAG_HAS_PREV` chỉ dùng để tạo cột dẫn xuất rồi bỏ. Không nạp cột tiền, tỷ lệ gốc, `DAYS_*`, các cột đếm bureau / prev chi tiết, cờ làm sạch của Task 2, vì dashboard dùng band và cờ thay cho giá trị gốc |
| Kiểu cột | `FLAG_*`, `TARGET` → Whole Number (trong SQL đang là `float` do sự cố import ở Task 3) |
| Cột thêm trong Power Query | `BUREAU_OVERDUE_GROUP` (Không có bureau / Không quá hạn / Có quá hạn), `REFUSED_GROUP` (Không có hồ sơ cũ / Chưa / Từng bị từ chối), `AGE_YEAR` (tuổi làm tròn xuống, cho biểu đồ đường theo tuổi) |
| `bureau_agg`, `prev_agg` | **Không nạp**: các cột cần đã nằm trong fact (`BUR_*`, `PREV_*`, `FLAG_HAS_*`); nạp thêm tạo quan hệ 1–1 thừa và hai nguồn cho cùng một chỉ số |

**Kiểm tra sau khi nạp** (đọc trên trang 1, không bật slicer):

| Kiểm tra | Đọc ở đâu | Đích | Power BI | Đạt? |
|---|---|---|---|---|
| Số dòng | Card "Số hồ sơ" | 307.511 | 307.511 | Đạt |
| Khóa `SK_ID_CURR` duy nhất | `DISTINCTCOUNT(SK_ID_CURR)` kiểm tra tạm lúc nạp | = số dòng | 307.511 | Đạt |
| Số default | Card "Số default" | 24.825 | 24.825 | Đạt |
| Số hồ sơ có bureau | Phễu, bước "Có lịch sử bureau" | 263.491 | 263.491 | Đạt |

---

# 3. Data model

![Model view](images/Task4_PBI_ModelView.png)

```mermaid
erDiagram
    dim_age_band ||--o{ customer_analytic : "AGE_BAND"
    dim_occupation ||--o{ customer_analytic : "OCCUPATION_TYPE"
    dim_bureau ||--o{ customer_analytic : "FLAG_HAS_BUREAU"
    dim_age_band {
        string AGE_BAND
        int SortOrder
    }
    dim_occupation {
        string OCCUPATION_TYPE
        string OCC_GROUP
    }
    dim_bureau {
        int FLAG_HAS_BUREAU
        string BUREAU_LABEL
    }
    customer_analytic {
        int SK_ID_CURR
        int TARGET
        string AGE_BAND
        string OCCUPATION_TYPE
        int FLAG_HAS_BUREAU
    }
```

| Bảng | Loại | Nội dung | Lý do |
|---|---|---|---|
| `customer_analytic` | Fact | 307.511 dòng, grain 1 hồ sơ | Mọi measure đếm trên fact bằng `COUNTROWS` |
| `dim_age_band` | Dimension | 5 band tuổi + `SortOrder` | Band hiện đúng thứ tự `<=25 → >55` (Sort by column), dùng ở cả 3 trang |
| `dim_occupation` | Dimension | Nghề + `OCC_GROUP` (Not stated / Nghề thật) | Tách riêng `Not stated` (31,35%, không phải nghề thật) |
| `dim_bureau` | Dimension | 0 / 1 → "Không có bureau" / "Có bureau" | Nhãn chữ thay cho 0 / 1 trên visual |
| `dim_step` | Bảng rời (không quan hệ) | 4 bước của phễu rủi ro | Trục cho phễu; measure `So ho so theo buoc` tính từng bước |
| `_Measures` | Bảng rỗng | 16 measure | Gom measure một chỗ |

- Quan hệ: dimension (1) → fact (*), **một chiều lọc**.
- **Chọn star schema nhỏ thay vì bảng phẳng:** bảng phẳng đủ cho số liệu, nhưng không giải quyết gọn thứ tự band và nhãn 0 / 1, và không thể hiện được phần mô hình hóa. Chỉ tách dimension cho chiều dùng ở nhiều trang; các chiều chỉ dùng một lần (`CREDIT_INCOME_BAND`, `EDUCATION_GROUP`, ...) giữ trong fact, vì nhãn `Q1`–`Q5` đã tự đúng thứ tự.
- Cột kỹ thuật (`SortOrder`, `SK_ID_CURR`, cột tỷ lệ gốc) ẩn khỏi Report view; `SK_ID_CURR`, `TARGET`, `REGION_RATING_CLIENT`, `FLAG_*` đặt Don't summarize.

**Hạng mục không áp dụng:**

| Hạng mục | Lý do |
|---|---|
| Bảng Date / Calendar, xu hướng theo thời gian | Dataset chỉ có `DAYS_*` tương đối, không có ngày lịch; tạo ngày giả sẽ sinh xu hướng không có thật |
| Bảng khách hàng / địa chỉ riêng | Không có thông tin định danh, địa chỉ; grain là hồ sơ |
| Bản đồ theo vùng | Không có cột địa lý; `REGION_RATING_CLIENT` chỉ là hạng 1–3 |
| Giải ngân, dư nợ, trạng thái khoản vay | `application_train` chỉ có số tiền đăng ký vay; bài toán đo rủi ro theo tỷ lệ |
| Credit score | Không có trong 3 bảng đã dùng (`EXT_SOURCE_*` đã loại ở Task 2) |

---

# 4. Measure DAX

Toàn bộ code: [`powerbi/Task4/Task4_measures.dax`](../powerbi/Task4/Task4_measures.dax).

| # | Measure | Công thức (rút gọn) | Ý nghĩa |
|---|---|---|---|
| 1 | `So ho so` | `COUNTROWS(customer_analytic)` | KPI 2: số hồ sơ |
| 2 | `So default` | `SUM(customer_analytic[TARGET])` | KPI 1: số hồ sơ `TARGET = 1` |
| 3 | `Default rate` | `DIVIDE([So default], [So ho so])` | KPI 1, 2 |
| 4 | `Default rate tong` | `CALCULATE([Default rate], REMOVEFILTERS())` | Mức chung toàn danh mục (8,07%) |
| 5 | `Ty trong` | `DIVIDE([So ho so], CALCULATE([So ho so], REMOVEFILTERS()))` | KPI 2: tỷ trọng trên toàn danh mục |
| 6 | `Lift` | `DIVIDE([Default rate], [Default rate tong])` | KPI 2 |
| 7 | `Nhan ma tran` | `SWITCH(TRUE(), n < 500, "Loại", s >= 0.1 && l < 0.9, "Mở rộng", ...)` | Q6: nhãn ma trận, xét < 500 hồ sơ trước |
| 8 | `Mau lift` | lift > 1,1 → cam; < 0,9 → xanh; còn lại → be | Cảnh báo vượt ngưỡng (conditional formatting) |
| 9 | `Default rate khong bureau` | `CALCULATE([Default rate], dim_bureau[FLAG_HAS_BUREAU] = 0)` | Q9 |
| 10 | `Ty le co bureau` | hồ sơ `FLAG_HAS_BUREAU = 1` / số hồ sơ | KPI 5 |
| 11 | `Ty le tung bi tu choi` | hồ sơ `FLAG_EVER_REFUSED = 1` / số hồ sơ | KPI 6 |
| 12 | `Default rate qua han` | default rate khi `FLAG_BUR_OVERDUE = 1` | Q7 |
| 13 | `Default rate tung tu choi` | default rate khi `FLAG_EVER_REFUSED = 1` | KPI 6 |
| 14 | `So ho so theo buoc` | `SWITCH(SELECTEDVALUE(dim_step[BUOC]), ...)` | Phễu: tổng → có bureau → có quá hạn → default |
| 15–16 | `Mau nen heat`, `Mau chu heat` | màu theo khoảng default rate | Màu heatmap tuổi × band khoản vay / thu nhập |

**`REMOVEFILTERS` (toàn danh mục) thay vì `ALLSELECTED` (trong phạm vi slicer):**

- Mức chung cố định 8,07% làm mốc so sánh ổn định cho Risk: khi bật slicer (ví dụ chỉ Cash loans), người xem vẫn thấy nhóm đang chọn cao hay thấp hơn **toàn danh mục**.
- Ngưỡng "lớn = ≥ 10% hồ sơ" của ma trận Q6 được chốt trên toàn danh mục; dùng `ALLSELECTED` thì cùng một nhóm sẽ đổi nhãn theo slicer.
- Đánh đổi: khi bật slicer, lift trên dashboard là lift so với toàn danh mục, không phải so với phần đang lọc.

---

# 5. Dashboard

Bố cục chung: thanh slicer màu xanh đậm bên trái (loại hợp đồng, giới tính, nhóm tuổi, band thu nhập; đồng bộ cả 3 trang), hàng KPI card phía trên, biểu đồ bên dưới. Màu theo tỷ lệ 60–30–10: be (nền) – xanh (dữ liệu chính) – cam (mức chung, ngưỡng, nhóm vượt ngưỡng).

## Trang 1. Tổng quan danh mục (Quản trị rủi ro, hàng tháng)

![Trang 1](images/Task4_PBI_Dashboard1.png)

Nội dung: card số hồ sơ, số default, default rate, tỷ lệ có bureau, tỷ lệ từng bị từ chối · đường default rate theo từng năm tuổi kèm đường mức chung · donut cơ cấu nguồn thu nhập · cột default rate theo học vấn · thanh 100% có / không bureau theo nhóm tuổi · phễu rủi ro lịch sử tín dụng · bảng theo loại hợp đồng.

+ Default rate toàn danh mục 8,07% (24.825 / 307.511).
+ Cash loans chiếm 278.232 hồ sơ, default rate 8,35% (lift 1,03); Revolving loans 29.279 hồ sơ, 5,48% (lift 0,68).
+ Default rate giảm đều theo tuổi: 12,30% (≤ 25) → 10,67% → 8,40% → 7,06% → 5,22% (> 55).
-> Tuổi tách rủi ro rõ nhất; mức chung gần như do Cash loans quyết định.

## Trang 2. Rà soát tiêu chí thẩm định (Thẩm định, hàng quý)

![Trang 2](images/Task4_PBI_Dashboard2.png)

Nội dung: card default rate nhóm có quá hạn bureau, nhóm từng bị từ chối, mức chung · combo số hồ sơ + default rate theo band khoản vay / thu nhập và band trả góp / thu nhập · heatmap tuổi × band khoản vay / thu nhập · donut lịch sử quá hạn (Q7) · thanh default rate theo lịch sử bị từ chối.

+ Theo band khoản vay / thu nhập, default rate Q1–Q5: 7,34% / 8,57% / 8,93% / 8,28% / 7,25%, dạng chữ U ngược.
+ Default rate nhóm từng bị từ chối 10,32%, chưa bị từ chối 7,07%, không có hồ sơ cũ 5,96%; nhóm có quá hạn bureau 15,90%.
+ Heatmap: trong mọi band khoản vay / thu nhập, nhóm ≤ 25 và 25–35 luôn cao hơn mức chung (ô cao nhất 14,32% ở ≤ 25 × Q3); nhóm > 55 luôn thấp hơn (4,23%–5,77%).
-> Tuổi giải thích rủi ro mạnh hơn band khoản vay / thu nhập; tiêu chí thẩm định theo tỷ lệ khoản vay / thu nhập nên xét cùng tuổi, không dùng riêng.

## Trang 3. Cơ hội mở rộng (Kinh doanh / Sản phẩm, hàng quý)

![Trang 3](images/Task4_PBI_Dashboard3.png)

Nội dung: scatter quy mô × rủi ro theo nghề (X = tỷ trọng, Y = lift, kích thước = số hồ sơ, màu = `Mau lift`, đường cam X = 10%, Y = 0,9 / 1,1) · bảng ma trận Q6 theo nghề và theo nhóm tuổi · treemap số hồ sơ theo nghề · default rate nhóm không có bureau theo tuổi.

+ Hai bong bóng cam lớn bên phải đường 10%: Laborers và Sales staff (vùng "Siết thẩm định").
+ Low-skill Laborers có lift cao nhất (2,12) nhưng chỉ 0,68% hồ sơ (vùng "Theo dõi").
+ `Not stated` là bong bóng lớn nhất nhưng không phải nghề thật; trình bày tách riêng, không dùng để đề xuất mở rộng.
-> Ma trận chuyển kết quả thành hành động cho từng bộ phận (mục 7).

## Tồn đọng Task 3 lấy trên dashboard

Đọc bằng visual hoặc slicer trên dashboard, không cần SQL:

| Chiều | Kết quả |
|---|---|
| `EDUCATION_GROUP` | Lower secondary 10,93% · Secondary 8,94% · Incomplete higher 8,48% · Higher education 5,35% (trang 1) |
| Nghề từ hạng 9 trở xuống | Realty agents 7,86% (lift 0,97, Trung tính) · Secretaries 7,05% (lift 0,87, Thử nghiệm) · các nghề còn lại xem bảng ma trận trang 3 |
| `INCOME_BAND` | Dùng làm slicer; default rate từng band đọc bằng cách chọn từng band trên slicer (chưa ghi) |
| `PREV_LAST_CHANNEL` | Không đưa lên dashboard (không thuộc câu hỏi của 3 trang); để Task 8 nếu cần |

---

# 6. Đối chiếu Power BI vs SQL vs Python

| Chỉ số kiểm tra | Power BI | SQL (Task 3) | Python (Task 2–3) | Khớp? |
|---|---|---|---|---|
| Default rate tổng | 8,07% | 8,07% | 8,07% | Có |
| Default rate theo `AGE_BAND` (≤ 25 / 25–35 / 35–45 / 45–55 / > 55) | 12,30 / 10,67 / 8,40 / 7,06 / 5,22% | 12,30 / 10,67 / 8,40 / 7,06 / 5,22% | 12,30 / 10,67 / 8,40 / 7,06 / 5,22% | Có |
| Số hồ sơ có bureau / tỷ trọng không bureau | 263.491 / 14,31% | 263.491 / 14,31% | 263.491 / 14,31% | Có |
| Default rate không bureau | | 10,12% | 10,12% | |
| Default rate theo loại hợp đồng (Cash / Revolving) | 8,35 / 5,48% | 8,35 / 5,48% | – | Có |
| Default rate theo band khoản vay / thu nhập (Q1–Q5) | 7,34 / 8,57 / 8,93 / 8,28 / 7,25% | 7,34 / 8,57 / 8,93 / 8,28 / 7,25% | – | Có |
| Lift Laborers / Sales staff | 1,31 / 1,19 | 1,31 / 1,19 (10,58% / 8,07%; 9,63% / 8,07%) | – | Có |

- Số Power BI đọc khi **không bật slicer**. Bật slicer thì card và biểu đồ đổi theo, nhưng mức chung và tỷ trọng vẫn tính trên toàn danh mục (mục 4).
- Ô trống: chưa đọc trên dashboard, điền trước khi commit.

---

# 7. Ma trận quy mô × rủi ro (Q6)

Ngưỡng (chốt ở Task 1): lớn = ≥ 10% hồ sơ; trung tính khi lift 0,9–1,1; loại nhóm < 500 hồ sơ; mỗi ma trận một chiều phân khúc.

**Theo nhóm tuổi**

| Nhóm tuổi | Số hồ sơ | Tỷ trọng | Default rate | Lift | Nhãn |
|---|---|---|---|---|---|
| ≤ 25 | 12.159 | 3,95% | 12,30% | 1,52 | Theo dõi |
| 25–35 | 72.302 | 23,51% | 10,67% | 1,32 | Siết thẩm định |
| 35–45 | 84.274 | 27,41% | 8,40% | 1,04 | Trung tính |
| 45–55 | 70.077 | 22,79% | 7,06% | 0,87 | Mở rộng |
| > 55 | 68.699 | 22,34% | 5,22% | 0,65 | Mở rộng |

**Theo nghề** (các nghề có lift > 1,1 và `Not stated`)

| Nghề | Số hồ sơ | Tỷ trọng | Default rate | Lift | Nhãn |
|---|---|---|---|---|---|
| Laborers | 55.186 | 17,95% | 10,58% | 1,31 | Siết thẩm định |
| Sales staff | 32.102 | 10,44% | 9,63% | 1,19 | Siết thẩm định |
| Low-skill Laborers | 2.093 | 0,68% | 17,15% | 2,12 | Theo dõi |
| Drivers | 18.603 | 6,05% | 11,33% | 1,40 | Theo dõi |
| Waiters/barmen staff | 1.348 | 0,44% | 11,28% | 1,40 | Theo dõi |
| Security staff | 6.721 | 2,19% | 10,74% | 1,33 | Theo dõi |
| Cooking staff | 5.946 | 1,93% | 10,44% | 1,29 | Theo dõi |
| Cleaning staff | 4.653 | 1,51% | 9,61% | 1,19 | Theo dõi |
| `Not stated` (không phải nghề) | 96.391 | 31,35% | | | Trình bày riêng |

Các nghề "Thử nghiệm" (nhỏ, lift < 0,9) đọc trên bảng ma trận theo nghề ở trang 3: (điền từ dashboard).

**Kiểm tra tay nhãn DAX:**

| Nhóm | Tính tay | Lift tay | Tỷ trọng | Nhãn tay | Nhãn DAX | Khớp? |
|---|---|---|---|---|---|---|
| Laborers | 10,58% / 8,07% | 1,31 | 17,95% ≥ 10% | Siết thẩm định | Siết thẩm định | Có |
| Sales staff | 9,63% / 8,07% | 1,19 | 10,44% ≥ 10% | Siết thẩm định | Siết thẩm định | Có |

**Answer Q6 (mức số liệu):**

- **Vừa lớn vừa rủi ro thấp (Mở rộng):** nhóm tuổi 45–55 (22,79% hồ sơ, lift 0,87) và > 55 (22,34%, lift 0,65). Theo nghề, không có nghề thật nào đủ lớn (≥ 10%) mà lift < 0,9.
- **Vừa lớn vừa rủi ro cao (Siết thẩm định):** nhóm tuổi 25–35 (23,51%, lift 1,32); nghề Laborers (17,95%, lift 1,31) và Sales staff (10,44%, lift 1,19).
- **Nhỏ nhưng rủi ro rất cao (Theo dõi):** ≤ 25 tuổi (lift 1,52), Low-skill Laborers (lift 2,12), Drivers (lift 1,40).
-> Nhãn là gắn theo ngưỡng để ưu tiên xem xét, không phải kết luận nguyên nhân; phần "vì sao" để Task 8.

---

# 8. Output

| File | Nội dung |
|---|---|
| `powerbi/Task4/HomeCredit_Task4.pbip` + `.Report/` + `.SemanticModel/` | Power BI Project: model, measure, 3 trang dashboard (không chứa dữ liệu; `cache.abf` bị `.gitignore` chặn) |
| `powerbi/Task4/Task4_measures.dax` | Toàn bộ 16 measure, mỗi measure một dòng comment ghi KPI / câu hỏi |
| `docs/images/Task4_PBI_ModelView.png`, `Task4_PBI_Dashboard1.png` … `Task4_PBI_Dashboard3.png` | Model view và 3 trang dashboard |

Mở lại: cần SQL Server có database `HomeCredit` (Task 3); mở `HomeCredit_Task4.pbip`, sửa tham số `SqlServer` nếu khác `localhost`, rồi Refresh.

---

# 9. Tồn đọng chuyển sang Task 6, 8

- **Task 6 (trực quan hóa):** chọn lại biểu đồ cho thông điệp chính, rút gọn số visual mỗi trang, viết tiêu đề dạng kết luận.
- **Task 8 (vì sao):** vì sao band khoản vay / thu nhập cao nhất có default rate thấp; nhóm 25–35 "Siết thẩm định" tập trung ở nghề, loại hợp đồng nào; nhóm không có bureau tập trung ở tuổi, nghề nào.
