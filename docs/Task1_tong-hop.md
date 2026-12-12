# Home Credit Default Risk (Task 1): Hiểu bài toán, KPI và hướng phân tích

> Dữ liệu học tập công khai trên Kaggle (Home Credit Default Risk), không phải dữ liệu của ngân hàng thật. Các bộ phận và nhu cầu ở mục 2 là giả định.
> Nguồn: https://www.kaggle.com/competitions/home-credit-default-risk

# 1. Tóm tắt

- Dự án bắt đầu từ vấn đề kinh doanh, sau đó mới đến dữ liệu. Default rate chung 8,07% chưa đủ để ra quyết định: con số này không cho biết rủi ro tập trung ở đâu, và nếu siết thẩm định đồng loạt thì sẽ mất cả khách tốt.
- Từ nhu cầu của 3 bộ phận, rút ra 1 câu hỏi kinh doanh, tách thành 9 câu hỏi phân tích và 6 KPI. Mỗi KPI gắn với một quyết định cụ thể.
- Cách đo (lift, tỷ trọng, band theo phân vị, ma trận quy mô × rủi ro) được chọn sau khi so với phương án khác, lý do ghi ở mục 3.2.
- Trước khi phân tích, kiểm tra xem dữ liệu có trả lời được câu hỏi không. Kết quả là 9 vấn đề dữ liệu, mỗi vấn đề ghi rõ ảnh hưởng đến kết quả.
- Phần khám phá sơ bộ chỉ dùng để đặt giả thuyết, chưa rút ra kết luận.

# 2. Hiểu bài toán

## 2.1 Bối cảnh

- Home Credit cho vay tiêu dùng, nhắm tới những người chưa vay được ngân hàng, thường vì thiếu lịch sử tín dụng.
- Chân dung khách trong `application_train`: 74% ở độ tuổi 30–60, 66% là nữ, 52% thuộc nhóm thu nhập Working, 71% có trình độ trung học.
- Với hồ sơ cũ tại Home Credit, 62% được duyệt, 19% bị hủy và 17% bị từ chối. Về sản phẩm, Cash loans chiếm 45%, Consumer loans 44%, Revolving loans 12%.
- Một khoản vay đi qua các bước: nộp hồ sơ, thẩm định, duyệt hoặc từ chối, giải ngân, trả góp, và có thể quá hạn. Bảng chính chỉ chứa hồ sơ đã được duyệt, nên không phân tích được tỷ lệ duyệt của hồ sơ hiện tại.

**Xác minh định nghĩa trước khi đo:** `TARGET = 1` là khách trễ hạn quá X ngày ở ít nhất một trong Y kỳ trả góp đầu tiên, và dataset không nêu X, Y là bao nhiêu. Vì vậy dự án không đồng nhất `TARGET` với nợ xấu (NPL) theo quy định mà chỉ gọi là default rate (theo định nghĩa của dataset). Nếu coi hai khái niệm là một, mọi kết luận về "nợ xấu" đều có thể sai.

**Bài toán (giả định):** tìm các phân khúc khách hàng và đặc điểm hồ sơ gắn với default rate cao hoặc thấp, từ đó đề xuất nhóm cần thẩm định kỹ hơn và nhóm có thể mở rộng cho vay, kể cả nhóm chưa có lịch sử tín dụng.

## 2.2 Mỗi bộ phận cần gì (giả định)

| Bộ phận | Câu hỏi họ đặt ra | Vấn đề đang gặp | Quyết định sẽ đưa ra |
|---|---|---|---|
| Quản trị rủi ro | Rủi ro tập trung ở nhóm khách nào? | Chỉ biết default rate chung 8,07% | Ưu tiên nhóm cần giám sát |
| Kinh doanh / Sản phẩm | Nhóm nào lớn mà rủi ro thấp để mở rộng? Khách không có bureau có thật sự rủi ro hơn? | 17% hồ sơ cũ bị từ chối, lo bỏ lỡ khách tốt | Mở rộng hoặc thử nghiệm sản phẩm cho nhóm nào |
| Thẩm định | Hồ sơ nào cần xem kỹ? | Thẩm định thủ công tốn thời gian | Ngưỡng tham khảo (ví dụ trả góp / thu nhập) |

# 3. Từ vấn đề đến KPI và hướng phân tích

## 3.1 Từ vấn đề đến câu hỏi, KPI và hành động

| Vấn đề của bộ phận | Câu hỏi phân tích | KPI | Nếu kết quả cho thấy… thì hành động |
|---|---|---|---|
| Risk: không biết rủi ro tập trung ở đâu | Q1, Q2, Q3 | 1. Default rate tổng (mốc so sánh); 2. Số hồ sơ, tỷ trọng, default rate, lift theo nhóm khách | Nhóm lớn có lift cao: ưu tiên giám sát, siết thẩm định |
| Thẩm định: cần ngưỡng để ưu tiên hồ sơ | Q4 | 3. Default rate theo band khoản vay / thu nhập; 4. theo band trả góp / thu nhập (gần với DTI) | Default rate tăng rõ theo band: dùng band làm ngưỡng xem kỹ hồ sơ |
| Kinh doanh: khách không có bureau có thật sự rủi ro? | Q9 | 5. Tỷ trọng và default rate nhóm có / không có bureau | Nhóm không bureau có rủi ro gần mức chung: cơ hội mở rộng |
| Kinh doanh: có bỏ lỡ khách tốt không? | Q5 | 6. Default rate nhóm từng / chưa từng bị từ chối | Nhóm từng bị từ chối có rủi ro không cao: xem lại tiêu chí từ chối |
| Kinh doanh: mở rộng nhóm nào? | Q6 | Ma trận quy mô × rủi ro (từ KPI 2) | Ô "lớn, lift thấp": mở rộng |
| Risk, Sản phẩm: tín hiệu lịch sử | Q7, Q8 | Default rate theo cờ quá hạn bureau, loại hợp đồng cũ | Tín hiệu mạnh: đặt quy tắc cảnh báo khi thẩm định |

Mỗi KPI phải trả lời được câu "số này dùng để quyết định gì". KPI nào không gắn với quyết định nào thì không đưa vào.

## 3.2 Quyết định về cách đo và lý do

| Quyết định | Phương án khác đã cân nhắc | Lý do chọn |
|---|---|---|
| Dùng lift (default rate nhóm / 8,07%) | Chỉ dùng default rate | Lift so sánh được giữa các chiều phân khúc, nhìn vào là biết nhóm cao hay thấp hơn mức chung bao nhiêu |
| Luôn đi kèm tỷ trọng | Chỉ xếp hạng theo rủi ro | Nhóm 2.000 hồ sơ có lift 2 ảnh hưởng ít hơn nhóm 55.000 hồ sơ có lift 1,3, nên khi ưu tiên phải tính cả quy mô |
| Dùng tỷ lệ khoản vay / thu nhập, trả góp / thu nhập | Số tiền tuyệt đối | Cùng một khoản vay, người thu nhập cao và người thu nhập thấp chịu gánh nặng khác nhau; số tiền tuyệt đối có tương quan rất nhỏ với TARGET |
| Chia band theo phân vị | Chia khoảng đều | Thu nhập có outlier (117 triệu), chia khoảng đều thì gần hết hồ sơ dồn vào 1 band |
| Phân tích theo nhóm | Hệ số tương quan | TARGET chỉ có 0/1, còn tương quan chỉ đo quan hệ tuyến tính nên đánh giá thấp mối liên hệ (mục 4.3) |
| Coi "không có bureau" là một phân khúc | Coi là dữ liệu thiếu | Đây chính là nhóm khách mục tiêu trong mô hình kinh doanh của Home Credit |
| Ma trận có vùng trung tính lift 0,9–1,1 và loại nhóm < 500 hồ sơ | Chia đôi tại lift = 1 | Tránh đề xuất hành động cho nhóm sát mức chung, hoặc nhóm quá nhỏ có default rate không ổn định |

## 3.3 Ma trận quy mô × rủi ro: chuyển số liệu thành hành động

| | Default rate thấp (lift < 0,9) | Default rate cao (lift > 1,1) |
|---|---|---|
| **Phân khúc lớn** (≥ 10% hồ sơ) | Giữ và mở rộng | Siết thẩm định (ưu tiên vì ảnh hưởng nhiều hồ sơ) |
| **Phân khúc nhỏ** | Thử nghiệm mở rộng ở quy mô nhỏ | Theo dõi hoặc hạn chế |

Mỗi ma trận chỉ dùng một chiều phân khúc (chỉ nghề, hoặc chỉ tuổi) để các hành động không chồng chéo lên nhau.

# 4. Xác minh: dữ liệu có trả lời được câu hỏi không

## 4.1 Cấu trúc

| Bảng | 1 dòng là | Khóa | Số dòng | % khách app có dữ liệu |
|---|---|---|---|---|
| application_train | 1 hồ sơ vay | SK_ID_CURR | 307.511 | – |
| bureau | 1 khoản vay ở tổ chức khác | SK_ID_BUREAU, FK SK_ID_CURR | 1.716.428 | 85,7% |
| previous_application | 1 hồ sơ cũ tại Home Credit | SK_ID_PREV, FK SK_ID_CURR | 1.670.214 | 94,6% |

- App có quan hệ 1–nhiều với 2 bảng còn lại (ví dụ khách `100002` có 1 dòng app và 8 dòng bureau). Vì vậy phải gộp về 1 dòng / khách trước khi nối, nếu không default rate sẽ bị đếm lặp.
- Khóa chính ở cả 3 bảng đều duy nhất, không có dòng trùng. Python và Power BI đọc ra cùng số dòng, số cột.
- Có 251.103 dòng bureau và 256.513 dòng prev mang `SK_ID_CURR` không thuộc app. Nguồn gốc của các dòng này chưa rõ nên được ghi vào Limitations.

## 4.2 Vấn đề dữ liệu cần xử lý ở Task 2

| # | Bảng | Vấn đề | Số liệu | Ảnh hưởng đến phân tích |
|---|---|---|---|---|
| 1 | app | `DAYS_EMPLOYED = 365.243` (mã đặc biệt), trùng `ORGANIZATION_TYPE = XNA` | 55.374 dòng, default rate 5,4% vs 8,66% | Không xóa: nhóm này có rủi ro khác biệt, xóa đi sẽ làm lệch danh mục |
| 2 | app | 39 cột nhà ở, `EXT_SOURCE_1` thiếu > 50% | 41 cột | Không dùng cho câu hỏi nào |
| 3 | app | `OWN_CAR_AGE` thiếu khi không có xe | Thiếu có cấu trúc | Không phải lỗi |
| 4 | app | Thu nhập cực đoan | 1 khách 117 triệu, 5 khách > 5 triệu | Chia band theo phân vị, không dùng trung bình |
| 5 | app | `CODE_GENDER = XNA` | 4 dòng | Loại khi phân tích giới tính |
| 6 | app | `NAME_INCOME_TYPE` có nhóm quá nhỏ | 55 dòng | Gộp nhóm |
| 7 | app | `AMT_ANNUITY`, `AMT_GOODS_PRICE` thiếu | 12 và 278 dòng | Loại khỏi phép tính liên quan |
| 8 | bureau | 4 loại tiền; 2 cột thiếu nhiều | 1.408 dòng ngoài currency chính | Không cộng tiền khác loại |
| 9 | prev | `DAYS_*` thiếu do chưa giải ngân; `NAME_CONTRACT_TYPE = XNA` | 40,3%; 346 dòng | Bỏ XNA khi phân tích loại hợp đồng |

Các cột cần tạo ở Task 2: band tuổi, tỷ lệ khoản vay / thu nhập, tỷ lệ trả góp / thu nhập, cờ có bureau, cờ từng bị từ chối, cờ quá hạn ở bureau.

## 4.3 Khám phá sơ bộ và giả thuyết

Default rate chung là 8,07%.

| Chiều | Nhóm cao nhất | Nhóm thấp nhất | Ghi chú |
|---|---|---|---|
| Tuổi | ≤ 25: 12,30% (lift 1,52) | > 55: 5,22% (lift 0,65) | Giảm đều qua 5 nhóm |
| Học vấn | Lower secondary: 10,93% | Higher education: 5,36% | Academic degree chỉ có 164 hồ sơ, không kết luận |
| Nghề | Low-skill Laborers 17,15%, Waiters 11,28% | Accountants 4,83% | Không khai nghề: 31,35% hồ sơ, 6,51% |
| Loại hợp đồng | Cash loans: 8,35% (90,5% hồ sơ) | Revolving: 5,48% | |

Tuổi, số tiền vay, trả góp và thu nhập đều có tương quan nhỏ với TARGET (|r| < 0,08). Hệ số nhỏ chưa chắc là không liên quan: TARGET chỉ có 2 giá trị, còn tương quan chỉ đo quan hệ tuyến tính. Vì vậy phần phân tích đi theo nhóm thay vì dựa vào hệ số.

Giả thuyết (chưa kết luận, sẽ kiểm chứng ở Task 3 và Task 8):
1. Khách trẻ default cao hơn. Điều này còn đúng khi tách theo thu nhập, nghề không?
2. Học vấn thấp default cao hơn. Điều này còn đúng khi tách theo tuổi không?
3. Nghề lao động tay chân, dịch vụ default cao hơn nghề văn phòng.
4. Nhóm không khai nghề không phải ngẫu nhiên. Có trùng với nhóm pensioner (365.243) không?
5. Tỷ lệ khoản vay / thu nhập phân biệt rủi ro tốt hơn số tiền tuyệt đối.

# 5. Câu hỏi phân tích và kế hoạch

Câu 1–5 và câu 9 gắn trực tiếp với KPI nên làm trước; câu 6–8 là phần mở rộng.

| # | Câu hỏi | Bộ phận | KPI | Cách chia nhóm | Trả lời ở | Cập nhật |
|---|---|---|---|---|---|---|
| 1 | Default rate toàn danh mục là bao nhiêu? | Risk | 1 | Không chia | Task 3 | |
| 2 | Default rate khác nhau thế nào theo tuổi, thu nhập, nghề, học vấn, loại hợp đồng? | Risk, Kinh doanh | 2 | Band tuổi, band thu nhập (phân vị), nghề, học vấn, loại hợp đồng | Task 3 | Gộp nhóm < 500 hồ sơ (Task 2) |
| 3 | Nhóm khách nào chiếm tỷ trọng lớn nhất? | Kinh doanh | 2 | Như câu 2 | Task 3 | |
| 4 | Default rate thay đổi thế nào theo khoản vay / thu nhập và trả góp / thu nhập? | Thẩm định, Risk | 3, 4 | Band theo phân vị | Task 3 | |
| 5 | Khách từng bị từ chối có default rate khác không? | Kinh doanh, Sản phẩm | 6 | Cờ từng có hồ sơ Refused | Task 3 | |
| 6 | Nhóm nào vừa lớn vừa có default rate thấp? | Kinh doanh | Ma trận | Tỷ trọng × lift, một chiều phân khúc | Task 4–5 | Chuyển từ SQL sang Power BI |
| 7 | Quá hạn ở bureau có gắn với default rate cao hơn? | Risk | Theo cờ quá hạn | Cờ CREDIT_DAY_OVERDUE > 0 | Task 3 | |
| 8 | Default rate theo loại hợp đồng và kênh bán của hồ sơ cũ? | Sản phẩm | Theo loại, kênh | Hồ sơ cũ gần nhất, bỏ XNA | Task 3 | Gộp theo hồ sơ gần nhất (Task 2) |
| 9 | Nhóm không có bureau rủi ro cao hay thấp hơn, lớn cỡ nào? | Kinh doanh | 5 | Cờ có trong bureau | Task 3 | |

## Báo cáo dự kiến (giả định)

| Báo cáo | Người dùng | Tần suất | KPI |
|---|---|---|---|
| Tổng quan danh mục | Quản lý Risk | Hàng tháng | 1, 2 |
| Rà soát tiêu chí thẩm định | Thẩm định | Hàng quý / khi đổi chính sách | 3, 4 |
| Cơ hội mở rộng | Kinh doanh, Sản phẩm | Hàng quý | 2, 5, 6 |

# Phụ lục: Từ điển các cột chính

| Bảng | Cột | Nghĩa | Loại | Ghi chú |
|---|---|---|---|---|
| app | SK_ID_CURR | Mã hồ sơ / khách | Khóa | Duy nhất |
| app | TARGET | 1 = trễ hạn theo định nghĩa dataset | Nhị phân | 8,07%; không đồng nhất với NPL |
| app | DAYS_BIRTH | Số ngày từ ngày sinh (âm) | Số ngày | Tuổi = −DAYS_BIRTH / 365 (20,5–69,1 tuổi) |
| app | DAYS_EMPLOYED | Số ngày làm việc (âm) | Số ngày | Mã 365.243 ở 18,0% dòng |
| app | AMT_INCOME_TOTAL, AMT_CREDIT, AMT_ANNUITY | Thu nhập, số tiền vay, trả góp định kỳ | Tiền | Dataset không nêu đơn vị tiền |
| app | NAME_CONTRACT_TYPE | Loại khoản vay hiện tại | Danh nghĩa | Cash loans, Revolving loans |
| app | OCCUPATION_TYPE | Nghề nghiệp (18 nhóm) | Danh nghĩa | Thiếu 31,3% |
| app | NAME_EDUCATION_TYPE | Học vấn (5 mức) | Thứ bậc | |
| app | NAME_INCOME_TYPE | Nguồn thu nhập (8 nhóm) | Danh nghĩa | Có nhóm quá nhỏ |
| app | ORGANIZATION_TYPE | Loại tổ chức (58 giá trị) | Danh nghĩa | XNA trùng nhóm 365.243 |
| app | REGION_RATING_CLIENT | Hạng khu vực (1–3) | Thứ bậc | Lưu dạng số nhưng không tính trung bình |
| bureau | CREDIT_DAY_OVERDUE | Số ngày quá hạn ở tổ chức khác | Số ngày | 942 giá trị khác nhau |
| prev | NAME_CONTRACT_STATUS | Trạng thái hồ sơ cũ (có Refused) | Danh nghĩa | |
| prev | NAME_CONTRACT_TYPE, CHANNEL_TYPE | Loại hợp đồng, kênh tiếp nhận hồ sơ cũ | Danh nghĩa | XNA 346 dòng |

**Limitations:** không có dữ liệu lợi nhuận hay tổn thất nên rủi ro chỉ đo bằng default rate; không có trục thời gian lịch (các cột `DAYS_*` là số ngày tương đối); hồ sơ bị từ chối không có trong bảng chính; kết quả chỉ cho thấy mối liên hệ, không phải quan hệ nhân quả.
