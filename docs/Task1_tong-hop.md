# Home Credit Default Risk – Task 1: Nhận dữ liệu, nghiệp vụ, ý nghĩa dữ liệu và câu hỏi phân tích

> Dữ liệu học tập công khai (Kaggle – Home Credit Default Risk), không phải dữ liệu của ngân hàng thật. Bộ phận và nhu cầu ở mục 2 là **giả định (assumed)**, không phải phỏng vấn thật.
> Nguồn: https://www.kaggle.com/competitions/home-credit-default-risk

---

# 1. Nhận dữ liệu

## 1.1 Kiểm tra dữ liệu (chỉ phát hiện, chưa sửa)

Đọc 3 bảng bằng pandas (`application_train` 307.511 × 122, `bureau` 1.716.428 × 17, `previous_application` 1.670.214 × 37) và thực hiện các kiểm tra:

| Kiểm tra                    | Kết quả                                                                                                                                      |
| --------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| Lỗi định dạng               | Không có ngày dạng dd/mm/yyyy; thời gian ghi bằng số ngày âm so với ngày nộp hồ sơ (`DAYS_*`). Các cột số được đọc đúng kiểu số              |
| Dữ liệu thiếu               | `application_train`: 67/122 cột có giá trị thiếu, 41 cột thiếu trên 50%; `bureau`: 7/17 cột; `previous_application`: 16/37 cột               |
| Trùng lặp                   | Khóa chính duy nhất ở cả 3 bảng (xem 3.1). Dòng trùng hoàn toàn: 0, kết quả `df.duplicated().sum()` của từng bảng                            |
| Chuẩn hóa văn bản và đơn vị | Có giá trị `XNA` (CODE_GENDER, ORGANIZATION_TYPE, NAME_CONTRACT_TYPE ở prev); `bureau` có 4 loại tiền tệ đã mã hóa, dataset không nêu đơn vị |
| Giá trị bất thường          | `DAYS_EMPLOYED = 365.243` và thu nhập cực đoan (bảng dưới)                                                                                   |

### Danh sách vấn đề dữ liệu

| #   | Bảng   | Vấn đề                                                                                             | Số liệu                                                                                       |
| --- | ------ | -------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| 1   | app    | `DAYS_EMPLOYED = 365.243` (mã đặc biệt), trùng nhóm `ORGANIZATION_TYPE = XNA`                      | 55.374 dòng (Pensioner 55.352 + Unemployed 22); default rate 5,4% so với 8,66% ở nhóm còn lại |
| 2   | app    | 39 cột nhóm nhà ở thiếu 66–70%; `EXT_SOURCE_1` thiếu trên 50%                                      | 41 cột thiếu trên 50%                                                                         |
| 3   | app    | `OWN_CAR_AGE` thiếu 100% khi không có xe                                                           | Thiếu có cấu trúc                                                                             |
| 4   | app    | `AMT_INCOME_TOTAL` có giá trị cực đoan                                                             | 1 khách 117 triệu; 5 khách trên 5 triệu                                                       |
| 5   | app    | `CODE_GENDER = XNA`                                                                                | 4 dòng                                                                                        |
| 6   | app    | `NAME_INCOME_TYPE` có nhóm quá nhỏ                                                                 | 55 dòng (như Unemployed 22)                                                                   |
| 7   | app    | `AMT_ANNUITY`, `AMT_GOODS_PRICE` thiếu ít                                                          | 12 và 278 dòng                                                                                |
| 8   | bureau | 4 loại tiền; `AMT_ANNUITY`, `AMT_CREDIT_MAX_OVERDUE` thiếu nhiều                                   | 1.408 dòng ngoài loại tiền chính (currency 1); thiếu 71,5% và 65,5%                           |
| 9   | prev   | `DAYS_*` thiếu do hồ sơ chưa giải ngân; `RATE_INTEREST_*` gần như rỗng; `NAME_CONTRACT_TYPE = XNA` | 40,3%; 99,6%; 346 dòng                                                                        |

Chưa kiểm tra giá trị bất thường của các cột số trong `bureau` và `previous_application`

## 1.2 Chuẩn bị dữ liệu: đối chiếu Python và Power BI

Nạp cùng file `application_train.csv` vào Python (pandas) và Power BI Desktop

| Công cụ | Số dòng | Số cột | Lỗi / lưu ý |
|---|---|---|---|
| Python (pandas) | 307.511 | 122 | `OWN_CAR_AGE` đọc thành float64 |
| Power BI | 307.511 | 122 | `OWN_CAR_AGE` hiển thị Whole Number (số nguyên) |

**Kết quả:** số dòng và số cột khớp ở cả hai công cụ.

**`OWN_CAR_AGE`.** Đây không phải lỗi. Cột này có giá trị thiếu (khi khách không có xe), mà pandas không lưu được ô trống trong kiểu int64 nên tự chuyển sang float64. Power BI cho phép ô trống trong kiểu Whole Number nên hiển thị số nguyên. Không cần sửa

---

# 2. Tìm hiểu nghiệp vụ

## 2.1 Bối cảnh kinh doanh

1. Home Credit là công ty cho vay tiêu dùng, hướng tới nhóm khách hàng chưa tiếp cận được vay ngân hàng, thường do thiếu lịch sử tín dụng.
2. Trong `application_train`, khách chủ yếu ở độ tuổi 30–60 (74%), nữ chiếm 66%, nhóm thu nhập Working chiếm 52%, trình độ trung học chiếm 71%. 86% khách có dữ liệu ở bureau, 14% không có; nhóm 14% này có thể là nhóm ít lịch sử tín dụng. 
3. Ở hồ sơ cũ (`previous_application`), Home Credit cho vay Cash loans 45%, Consumer loans 44%, Revolving loans 12%; hồ sơ nhận chủ yếu qua Credit and cash offices (43%) và Country-wide (30%).
4. Vòng đời khoản vay: nộp hồ sơ → thẩm định → duyệt hoặc từ chối → giải ngân → trả góp → quá hạn. Chuỗi bước này là mô tả chung của quy trình cho vay; trong hồ sơ cũ có 62% được duyệt, 19% bị hủy, 17% bị từ chối, kỳ hạn trung vị 12 kỳ 
5. `TARGET = 1` nghĩa là khách có khoản thanh toán trễ quá X ngày ở ít nhất một trong Y kỳ trả góp đầu tiên; mô tả cuộc thi không nêu cụ thể X và Y. Vì vậy không thể khẳng định `TARGET` trùng với định nghĩa nợ xấu (NPL) theo quy định. Project giữ nguyên `TARGET` như dataset định nghĩa và gọi tỷ lệ này là **default rate (vỡ nợ theo định nghĩa của dataset)**.

**Mục tiêu phân tích (bài toán giả định):** xác định các phân khúc khách hàng và đặc điểm hồ sơ gắn với tỷ lệ vỡ nợ (`TARGET = 1`) cao hoặc thấp trong danh mục vay tiêu dùng, để đề xuất nhóm cần thẩm định kỹ hơn và nhóm có thể mở rộng cho vay, kể cả nhóm chưa có lịch sử tín dụng.

## 2.2 Yêu cầu từ các bộ phận (assumed)

| Bộ phận                  | Cần gì từ dữ liệu                                                                                                                                                                     | Vấn đề đang gặp (giả định)                                                                 |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| Quản trị rủi ro tín dụng | Default rate theo phân khúc; các yếu tố gắn với default rate cao (thu nhập, tuổi, hạn mức, tỷ lệ khoản vay / thu nhập, lịch sử quá hạn)                                               | Default rate toàn danh mục là 8,07% nhưng chưa biết rủi ro tập trung ở nhóm nào để ưu tiên |
| Kinh doanh / Sản phẩm    | Nhóm khách lớn mà default rate thấp để mở rộng, nhóm lớn mà default rate cao để siết; xem khách không có dữ liệu bureau (14%) có thật sự rủi ro hơn không; so sánh sản phẩm, kênh bán | 17% hồ sơ trước đây bị từ chối và 19% bị hủy; lo bỏ lỡ khách tốt                           |
| Thẩm định                | Ngưỡng tham khảo đơn giản (ví dụ tỷ lệ khoản trả góp / thu nhập) để biết hồ sơ nào cần xem kỹ                                                                                         | Thẩm định thủ công tốn thời gian, cần tiêu chí ưu tiên hồ sơ                               |

### Ma trận quy mô × rủi ro và hành động đề xuất

| | Default rate thấp (lift < 1) | Default rate cao (lift ≥ 1) |
|---|---|---|
| **Phân khúc lớn** | Giữ và **mở rộng** | **Siết thẩm định** (ưu tiên vì ảnh hưởng nhiều hồ sơ) |
| **Phân khúc nhỏ** | **Thử nghiệm** mở rộng nhỏ | **Theo dõi** hoặc hạn chế |

Bốn điều cần chốt để ma trận đáng tin (chốt khi làm Q6 ở Task sau):
1. **Ngưỡng "lớn / nhỏ":** ví dụ nhóm chiếm từ 10% hồ sơ trở lên là lớn. Đây là số tác giả tự chọn, cần ghi lý do khi chốt.
2. **Ngưỡng "cao / thấp":** so với 8,07% (lift ≥ 1 là cao), có thêm vùng trung tính (lift 0,9–1,1) để không phân loại nhóm sát ranh giới.
3. **Nhóm quá ít hồ sơ** (như Unemployed 22) loại ra trước, vì default rate nhảy mạnh, không xếp vào ô nào.
4. **Mỗi ma trận chỉ dùng một chiều phân khúc** (ví dụ chỉ theo nghề nghiệp, hoặc chỉ theo nhóm tuổi), không trộn nhiều chiều.

## 2.3 KPI

| #   | Phòng ban            | Cần gì                                                        | KPI                                                           | Công thức                                                                                                                         | Grain                             | Cột                                                                                             |
| --- | -------------------- | ------------------------------------------------------------- | ------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- | --------------------------------- | ----------------------------------------------------------------------------------------------- |
| 1   | Risk                 | Mốc so sánh toàn danh mục                                     | Default rate tổng                                             | SUM(TARGET) / COUNT(hồ sơ)                                                                                                        | 1 dòng = 1 hồ sơ vay (SK_ID_CURR) | TARGET                                                                                          |
| 2   | Kinh doanh, Risk     | Biết nhóm khách nào rủi ro cao hay thấp và nhóm đó lớn cỡ nào | Số hồ sơ, tỷ trọng, default rate và lift theo nhóm khách hàng | Tỷ trọng = số hồ sơ nhóm / tổng. Default rate nhóm = SUM(TARGET) / COUNT trong nhóm. Lift = default rate nhóm / default rate tổng | Nhóm khách hàng                   | TARGET, NAME_INCOME_TYPE, NAME_EDUCATION_TYPE, OCCUPATION_TYPE, DAYS_BIRTH (đổi sang band tuổi) |
| 3   | Risk, Thẩm định      | Kiểm tra gánh nặng khoản vay so với thu nhập                  | Default rate theo band khoản vay / thu nhập                   | SUM(TARGET) / COUNT trong từng band của AMT_CREDIT / AMT_INCOME_TOTAL                                                             | Band tỷ lệ                        | TARGET, AMT_CREDIT, AMT_INCOME_TOTAL                                                            |
| 4   | Thẩm định            | Kiểm tra khả năng trả nợ định kỳ                              | Default rate theo band khoản trả góp / thu nhập               | SUM(TARGET) / COUNT trong từng band của AMT_ANNUITY / AMT_INCOME_TOTAL                                                            | Band tỷ lệ                        | TARGET, AMT_ANNUITY, AMT_INCOME_TOTAL                                                           |
| 5   | Kinh doanh           | Đánh giá nhóm chưa có lịch sử ở bureau để mở rộng             | Tỷ trọng và default rate của nhóm có / không có bureau        | Tỷ trọng nhóm = số hồ sơ nhóm / tổng. Default rate nhóm = SUM(TARGET) / COUNT. Nhóm có bureau = SK_ID_CURR xuất hiện trong bureau | Nhóm có / không có bureau         | TARGET, SK_ID_CURR (app và bureau)                                                              |
| 6   | Kinh doanh, Sản phẩm | Biết có bỏ lỡ khách tốt không                                 | Default rate của nhóm từng bị / chưa từng bị từ chối          | SUM(TARGET) / COUNT theo cờ "từng có hồ sơ cũ bị Refused"                                                                         | Nhóm theo cờ từ chối              | TARGET, SK_ID_CURR, NAME_CONTRACT_STATUS (prev)                                                 |

## 2.4 Yêu cầu báo cáo (giả định)

| Loại báo cáo | Người dùng | Tần suất giả định | Nội dung chính | KPI dùng |
|---|---|---|---|---|
| Báo cáo định kỳ: Tổng quan danh mục | Quản lý Risk | Hàng tháng | Default rate tổng, số hồ sơ, phân bố theo nhóm khách | 1, 2 |
| Báo cáo định kỳ: Rà soát tiêu chí thẩm định | Thẩm định | Hàng quý, hoặc khi đổi chính sách | Default rate theo band khoản vay / thu nhập và khoản trả góp / thu nhập | 3, 4 |
| Báo cáo chiến lược: Cơ hội mở rộng | Kinh doanh, Sản phẩm | Hàng quý | Nhóm chưa có lịch sử bureau, nhóm từng bị từ chối, nhóm quy mô lớn mà rủi ro thấp | 5, 6, 2 |

---

# 3. Tìm hiểu ý nghĩa dữ liệu

## 3.1 Cấu trúc dữ liệu

| Bảng | Grain (1 dòng là gì) | Khóa chính | Khóa ngoại | Số dòng | Số khách riêng biệt | % khách app có dữ liệu |
|---|---|---|---|---|---|---|
| application_train | 1 hồ sơ vay | SK_ID_CURR | không | 307.511 | 307.511 | không áp dụng |
| bureau | 1 khoản vay ở tổ chức tín dụng khác | SK_ID_BUREAU | SK_ID_CURR | 1.716.428 | 305.811 | 85,7% |
| previous_application | 1 hồ sơ cũ tại Home Credit | SK_ID_PREV | SK_ID_CURR | 1.670.214 | 338.857 | 94,6% |

- Cả ba khóa chính đều duy nhất (số giá trị khác nhau bằng số dòng).
- `application_train` nối với `bureau` và `previous_application` theo `SK_ID_CURR`, quan hệ **một–nhiều**. Hai bảng bureau và previous_application không nối trực tiếp với nhau. Power BI Model view cho cùng kết quả: hai quan hệ 1–* hướng lọc Single từ application_train.
- Ví dụ khách `100002`: 1 dòng ở app, 8 dòng ở bureau, 1 dòng ở previous_application.
- 85,7% khách trong app có dữ liệu ở bureau (14,3% không có); 94,6% có dữ liệu ở previous_application (5,4% không có).
- Số dòng/khách (tính cả khách ngoài app): bureau trung vị 4, tối đa 116; previous_application trung vị 4, tối đa 77. Cần tính lại sau khi lọc theo app trước khi trích dẫn.
- `bureau` có 251.103 dòng và `previous_application` có 256.513 dòng mang `SK_ID_CURR` không thuộc `application_train`. Nguồn gốc chưa xác định (có thể là khách thuộc application_test, cần kiểm tra). Phần này ghi vào Limitations.
- Hệ quả khi nối: phải gộp bureau và previous_application về một dòng cho mỗi khách trước khi nối với app (các câu hỏi 5, 7, 8, 9).


## 3.2 Phân loại định tính / định lượng (21 cột)

Quy ước: định tính gồm danh nghĩa (không thứ tự), thứ bậc (có thứ tự), nhị phân; định lượng gồm tiền, số ngày, điểm số; khóa là mã dùng để nối bảng.

| Bảng | Cột | Loại | Lý do phân loại |
|---|---|---|---|
| application_train | SK_ID_CURR | Khóa | Mã nối bảng, không dùng để tính |
| application_train | TARGET | Nhị phân (biến kết quả) | Hai giá trị 0 và 1 |
| application_train | DAYS_BIRTH | Định lượng (ngày) | Số ngày, ghi bằng số âm (-25.229 đến -7.489); đổi sang tuổi = -DAYS_BIRTH / 365 |
| application_train | AMT_INCOME_TOTAL | Định lượng (tiền) | Số tiền thu nhập |
| application_train | OCCUPATION_TYPE | Danh nghĩa | 18 nhóm nghề, không có thứ tự |
| application_train | NAME_EDUCATION_TYPE | Thứ bậc | 5 mức học vấn, có thứ tự từ thấp đến cao |
| application_train | NAME_CONTRACT_TYPE | Danh nghĩa | 2 loại khoản vay (Cash loans, Revolving loans), không có thứ tự |
| application_train | AMT_CREDIT | Định lượng (tiền) | Số tiền vay |
| application_train | AMT_ANNUITY | Định lượng (tiền) | Số tiền trả định kỳ |
| application_train | NAME_INCOME_TYPE | Danh nghĩa | 8 nguồn thu nhập, không có thứ tự |
| application_train | DAYS_EMPLOYED | Định lượng (ngày) | Số ngày làm việc, giá trị thật là số âm; có mã đặc biệt 365.243 |
| application_train | ORGANIZATION_TYPE | Danh nghĩa | 58 loại tổ chức |
| application_train | REGION_RATING_CLIENT | Thứ bậc | Lưu dạng số (int64) nhưng chỉ có 3 giá trị và là hạng khu vực: có thứ tự nhưng khoảng cách giữa các hạng không có nghĩa số học, nên xếp định tính, không tính trung bình |
| bureau | SK_ID_BUREAU | Khóa | Mã từng khoản vay ở tổ chức khác |
| bureau | SK_ID_CURR | Khóa | Mã khách, nối về app |
| bureau | CREDIT_DAY_OVERDUE | Định lượng (ngày) | Số ngày quá hạn |
| previous_application | SK_ID_PREV | Khóa | Mã từng hồ sơ cũ |
| previous_application | SK_ID_CURR | Khóa | Mã khách, nối về app |
| previous_application | NAME_CONTRACT_STATUS | Danh nghĩa | 4 trạng thái xử lý hồ sơ, không có thứ tự |
| previous_application | NAME_CONTRACT_TYPE | Danh nghĩa | 4 giá trị (Cash loans, Consumer loans, Revolving loans, XNA) |
| previous_application | CHANNEL_TYPE | Danh nghĩa | 8 kênh tiếp nhận |

**Cột dẫn xuất sẽ tạo ở Task 2 (chưa có trong dữ liệu gốc):** band tuổi (từ DAYS_BIRTH); tỷ lệ khoản vay / thu nhập; tỷ lệ khoản trả góp / thu nhập; cờ có bureau; cờ từng bị từ chối; cờ có quá hạn ở bureau.

## 3.3 Khám phá sơ bộ: quan hệ với TARGET

Mức default rate chung của toàn bộ dữ liệu: **8,07%**. Lift = default rate nhóm / 8,07%.

### Default rate theo nhóm tuổi

| Nhóm tuổi | Số hồ sơ | Default rate | Tỷ trọng | Lift |
|---|---|---|---|---|
| ≤ 25 tuổi | 12.159 | 12,30% | 3,95% | 1,52 |
| trên 25 đến 35 | 72.302 | 10,67% | 23,51% | 1,32 |
| trên 35 đến 45 | 84.274 | 8,40% | 27,41% | 1,04 |
| trên 45 đến 55 | 70.077 | 7,06% | 22,79% | 0,87 |
| trên 55 | 68.699 | 5,22% | 22,34% | 0,65 |

### Default rate theo học vấn

| Học vấn | Số hồ sơ | Default rate | Tỷ trọng | Lift |
|---|---|---|---|---|
| Academic degree | 164 | 1,83% | 0,05% | 0,23 |
| Higher education | 74.863 | 5,36% | 24,34% | 0,66 |
| Incomplete higher | 10.277 | 8,48% | 3,34% | 1,05 |
| Secondary / secondary special | 218.391 | 8,94% | 71,02% | 1,11 |
| Lower secondary | 3.816 | 10,93% | 1,24% | 1,35 |

Academic degree chỉ 164 hồ sơ, quá nhỏ để kết luận.

### Default rate theo loại hợp đồng (app)

| Loại hợp đồng | Số hồ sơ | Default rate | Tỷ trọng | Lift |
|---|---|---|---|---|
| Cash loans | 278.232 | 8,35% | 90,48% | 1,03 |
| Revolving loans | 29.279 | 5,48% | 9,52% | 0,68 |

`application_train` không có Consumer loans; loại này chỉ có ở `previous_application`.

### Default rate theo nghề nghiệp (nhóm tiêu biểu)

| Nghề | Số hồ sơ | Default rate | Tỷ trọng | Lift |
|---|---|---|---|---|
| Drivers | 18.603 | 11,33% | 6,05% | 1,40 |
| Security staff | 6.721 | 10,74% | 2,19% | 1,33 |
| Laborers | 55.186 | 10,58% | 17,95% | 1,31 |
| Sales staff | 32.102 | 9,63% | 10,44% | 1,19 |
| Core staff | 27.570 | 6,30% | 8,97% | 0,78 |
| Managers | 21.371 | 6,21% | 6,95% | 0,77 |
| Accountants | 9.813 | 4,83% | 3,19% | 0,60 |
| Không khai nghề (thiếu) | 96.391 | 6,51% | 31,35% | 0,81 |

Nhóm nhỏ không đưa vào kết luận: Low-skill Laborers (2.093 hồ sơ, 17,15%), HR staff (563), IT staff (526), Realty agents (751).

### Tương quan với TARGET

| Cột | Hệ số tương quan |
|---|---|
| AGE (tuổi) | -0,0782 |
| AMT_CREDIT | -0,0304 |
| AMT_ANNUITY | -0,0128 |
| AMT_INCOME_TOTAL | -0,0040 |

Cách đọc: tuổi cao hơn đi cùng TARGET thấp hơn, khớp với bảng theo nhóm tuổi; cả bốn hệ số đều nhỏ. Hệ số nhỏ không có nghĩa là "không liên quan": TARGET chỉ có hai giá trị, tương quan chỉ đo quan hệ theo đường thẳng, và thu nhập có outlier (5 khách thu nhập rất lớn ở mục 1.1). Tương quan không phải nhân quả. `DAYS_EMPLOYED` không đưa vào vì có mã 365.243 làm méo kết quả (sửa ở Task 2).

### Giả thuyết ban đầu (chưa kết luận)

1. Khách trẻ có default rate cao hơn khách lớn tuổi (12,30% ở nhóm ≤ 25 so với 5,22% ở nhóm > 55). → Kiểm chứng: default rate theo nhóm tuổi sau khi tách theo thu nhập hoặc nghề nghiệp, để xem chênh lệch còn không.
2. Học vấn thấp hơn gắn với default rate cao hơn (Lower secondary 10,93% so với Higher education 5,36%). → Kiểm chứng: theo học vấn, tách theo nhóm tuổi.
3. Nhóm nghề lao động tay chân và dịch vụ (Drivers, Laborers, Security) có default rate cao hơn nhóm văn phòng, chuyên môn (Accountants, Managers, Core staff). → Kiểm chứng: theo nghề, loại bỏ nhóm nhỏ.
4. Nhóm không khai nghề (31,35% hồ sơ, default rate 6,51%) không phải nhóm ngẫu nhiên. → Kiểm chứng: xem nhóm này có trùng với nhóm `DAYS_EMPLOYED = 365.243` (Pensioner 55.352 và Unemployed 22) không.
5. Tỷ lệ khoản vay / thu nhập phân biệt nhóm rủi ro tốt hơn số tiền tuyệt đối (vì tương quan của AMT_CREDIT, AMT_INCOME_TOTAL với TARGET đều nhỏ). → Kiểm chứng: default rate theo band tỷ lệ (KPI 3, 4).

### Ghi chú để sửa ở Task 2
- Giá trị 365.243 ở `DAYS_EMPLOYED` (55.374 dòng, 18,0%): không xóa dòng; tạo cờ `FLAG_DAYS_EMPLOYED_ANOM = 1` để giữ thông tin nhóm, đồng thời thay 365.243 bằng NaN để không đưa vào tính trung bình.
- Nhóm thiếu `OCCUPATION_TYPE` (31,3%): tách thành nhóm "không khai".
- Nhóm quá nhỏ (Academic degree, XNA ở prev...): gộp hoặc bỏ qua khi tính KPI.

## 3.4 Từ điển dữ liệu (21 cột)

Ghi chú: % thiếu làm tròn 1 chữ số, "0" nghĩa là dưới 0,05%.

Phạm vi: các cột dùng cho 9 câu hỏi phân tích (xem mục 4). Kiểu dữ liệu và tỷ lệ thiếu lấy từ Colab (pandas).

| Bảng | Cột | Nghĩa | Loại | Kiểu | % thiếu | Vấn đề phát hiện (mục 1.1, 3.3) |
|---|---|---|---|---|---|---|
| application_train | SK_ID_CURR | Mã hồ sơ vay hiện tại của khách, dùng để nối bảng | Khóa (PK) | int64 | 0 | Duy nhất, 307.511 giá trị |
| application_train | TARGET | 1 = khách có khoản thanh toán trễ quá một số ngày nhất định ở ít nhất một trong các kỳ trả góp đầu tiên (theo định nghĩa của dataset), 0 = còn lại | Nhị phân (biến kết quả) | int64 | 0 | Tỷ lệ TARGET = 1 là 8,07%; ngưỡng ngày trễ hạn dataset không nêu cụ thể nên không đồng nhất với nợ xấu (NPL) |
| application_train | DAYS_BIRTH | Số ngày từ ngày sinh đến ngày nộp hồ sơ, ghi bằng số âm; tuổi = -DAYS_BIRTH / 365 | Định lượng (ngày) | int64 | 0 | Toàn số âm (-25.229 đến -7.489), tương ứng khoảng 20,5–69,1 tuổi |
| application_train | AMT_INCOME_TOTAL | Thu nhập khai báo của khách | Định lượng (tiền) | float64 | 0 | Có giá trị cực đoan: 1 khách 117 triệu, 5 khách trên 5 triệu; đơn vị tiền tệ không được nêu |
| application_train | OCCUPATION_TYPE | Nghề nghiệp của khách (18 nhóm) | Danh nghĩa | object | 31,3 | Thiếu nhiều; tách thành nhóm "không khai" ở Task 2 |
| application_train | NAME_EDUCATION_TYPE | Trình độ học vấn cao nhất (5 nhóm) | Thứ bậc | object | 0 | Academic degree chỉ 164 hồ sơ, nhóm quá nhỏ |
| application_train | NAME_CONTRACT_TYPE | Loại khoản vay của hồ sơ hiện tại | Danh nghĩa | object | 0 | Chỉ 2 giá trị: Cash loans (90,48%) và Revolving loans (9,52%) |
| application_train | AMT_CREDIT | Số tiền vay của hồ sơ hiện tại | Định lượng (tiền) | float64 | 0 | Không phát hiện vấn đề |
| application_train | AMT_ANNUITY | Số tiền phải trả định kỳ của khoản vay | Định lượng (tiền) | float64 | 0,004 | Thiếu 12 dòng |
| application_train | NAME_INCOME_TYPE | Nguồn thu nhập của khách (8 nhóm) | Danh nghĩa | object | 0 | Nhóm giá trị 365.243 ở DAYS_EMPLOYED gồm Pensioner (55.352) và Unemployed (22); có nhóm quá nhỏ (đã ghi ở 1.1) |
| application_train | DAYS_EMPLOYED | Số ngày đã làm việc ở công việc hiện tại tính đến ngày nộp hồ sơ, ghi bằng số âm | Định lượng (ngày) | int64 | 0 | 55.374 dòng (18,0%) = 365.243, là mã đặc biệt, default rate nhóm này 5,4% so với 8,66% nhóm còn lại; ở Task 2: gắn cờ và thay bằng NaN, không xóa dòng |
| application_train | ORGANIZATION_TYPE | Loại tổ chức nơi khách làm việc (58 giá trị) | Danh nghĩa | object | 0 | Giá trị XNA trùng với nhóm DAYS_EMPLOYED = 365.243 |
| application_train | REGION_RATING_CLIENT | Xếp hạng khu vực khách sinh sống do Home Credit đánh giá (mức 1, 2, 3) | Thứ bậc | int64 | 0 | Lưu dạng số nhưng là xếp hạng, không dùng để tính trung bình |
| bureau | SK_ID_BUREAU | Mã từng khoản vay của khách ở tổ chức tín dụng khác | Khóa (PK) | int64 | 0 | Duy nhất, 1.716.428 giá trị |
| bureau | SK_ID_CURR | Mã khách, nối về application_train | Khóa (FK) | int64 | 0 | 305.811 khách riêng biệt; 251.103 dòng mang mã không thuộc app |
| bureau | CREDIT_DAY_OVERDUE | Số ngày quá hạn của khoản vay ở tổ chức tín dụng khác (credit bureau) tại thời điểm nộp hồ sơ vay liên quan trong mẫu dữ liệu | Định lượng (ngày) | int64 | 0 | 942 giá trị khác nhau, cần xem phân bố trước khi tạo cờ quá hạn |
| previous_application | SK_ID_PREV | Mã từng hồ sơ vay trước đây của khách tại Home Credit | Khóa (PK) | int64 | 0 | Duy nhất, 1.670.214 giá trị |
| previous_application | SK_ID_CURR | Mã khách, nối về application_train | Khóa (FK) | int64 | 0 | 338.857 khách riêng biệt; 256.513 dòng mang mã không thuộc app |
| previous_application | NAME_CONTRACT_STATUS | Trạng thái xử lý của hồ sơ trước (4 giá trị, trong đó có Refused) | Danh nghĩa | object | 0 | Không phát hiện vấn đề |
| previous_application | NAME_CONTRACT_TYPE | Loại khoản vay của hồ sơ trước (Cash loans, Consumer loans, Revolving loans, XNA) | Danh nghĩa | object | 0 | XNA chỉ 346 dòng (~0,02%), nhóm quá nhỏ |
| previous_application | CHANNEL_TYPE | Kênh tiếp nhận hồ sơ trước (8 kênh) | Danh nghĩa | object | 0 | Không phát hiện vấn đề |

---

# 4. Câu hỏi phân tích

Cột **Answer** để trống đến khi có kết quả thật. Cột **Cập nhật** ghi lại câu hỏi được thêm, bỏ hay sửa sau mỗi task và lý do.
Thứ tự làm: câu 1–5 và 9 làm trước (gắn với các KPI ở mục 2.3); câu 6, 7, 8 là phần mở rộng, làm nếu còn thời gian.

| #   | Câu hỏi                                                                                           | Bộ phận                    | KPI          | Cách chia nhóm                                                                                          | Trình bày                                         | Công cụ                    | Answer | Cập nhật |
| --- | ------------------------------------------------------------------------------------------------- | -------------------------- | ------------ | ------------------------------------------------------------------------------------------------------- | ------------------------------------------------- | -------------------------- | ------ | -------- |
| 1   | Default rate của toàn danh mục là bao nhiêu?                                                      | Risk                       | 1            | Không chia                                                                                              | Card                                              | Python, đối chiếu Power BI |        |          |
| 2   | Default rate khác nhau thế nào giữa các nhóm tuổi, thu nhập, nghề nghiệp, học vấn, loại hợp đồng? | Risk, Kinh doanh, Sản phẩm | 2            | Band tuổi, band thu nhập (theo phân vị), OCCUPATION_TYPE, NAME_EDUCATION_TYPE, NAME_CONTRACT_TYPE (app) | Biểu đồ cột kèm đường mức chung                   | Python, Power BI           |        |          |
| 3   | Nhóm khách nào chiếm tỷ trọng lớn nhất?                                                           | Kinh doanh                 | 2 (tỷ trọng) | Như câu 2                                                                                               | Biểu đồ cột hoặc bảng                             | Python, Power BI           |        |          |
| 4   | Default rate thay đổi thế nào theo band khoản vay / thu nhập và khoản trả góp / thu nhập?         | Thẩm định, Risk            | 3, 4         | Band theo phân vị của AMT_CREDIT / AMT_INCOME_TOTAL và AMT_ANNUITY / AMT_INCOME_TOTAL                   | Biểu đồ cột hoặc đường theo band                  | Python, SQL                |        |          |
| 5   | Khách từng bị từ chối hồ sơ trước đây có default rate khác khách chưa từng bị từ chối không?      | Kinh doanh, Sản phẩm       | 6            | Cờ từng có hồ sơ Refused ở prev (gộp về 1 dòng/khách)                                                   | Bảng 2 nhóm, card                                 | Python                     |        |          |
| 6   | Nhóm nào vừa lớn vừa có default rate thấp?                                                        | Kinh doanh                 | Ma trận quy mô × rủi ro (từ câu 2)  | Từ kết quả câu 2; ngưỡng quy mô theo tỷ trọng, ngưỡng rủi ro theo lift                                  | Ma trận 2×2 hoặc biểu đồ tỷ trọng và default rate | Python, Power BI           |        |          |
| 7   | Có quá hạn ở bureau có gắn với default rate cao hơn không?                                        | Risk                       | Default rate theo cờ quá hạn bureau  | Cờ có CREDIT_DAY_OVERDUE > 0 (gộp 1 dòng/khách)                                                         | Bảng 2 nhóm                                       | Python                     |        |          |
| 8   | Default rate khác nhau thế nào theo loại hợp đồng và kênh bán của hồ sơ cũ?                       | Sản phẩm                   | Default rate theo loại hợp đồng, kênh bán  | NAME_CONTRACT_TYPE, CHANNEL_TYPE ở prev, gộp về khách (cách gộp chốt ở Task 2), bỏ XNA                  | Biểu đồ cột                                       | Python                     |        |          |
| 9   | Nhóm không có bureau có default rate cao hơn hay thấp hơn nhóm có bureau, và nhóm này lớn cỡ nào? | Kinh doanh                 | 5            | Cờ SK_ID_CURR có trong bureau hay không                                                                 | Bảng 2 nhóm, card                                 | Python                     |        |          |


