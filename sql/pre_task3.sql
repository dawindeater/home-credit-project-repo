USE HomeCredit;

-- Sửa 2 ô DAYS_EMPLOYED bị wizard làm mất khi import (giá trị gốc = 0, đã đối chiếu Colab)
UPDATE customer_analytic
SET DAYS_EMPLOYED = 0
WHERE SK_ID_CURR IN (127568, 241013);

-- hiện table, column, data type với điều kiện data type là bit, tinyint, smallint
SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE DATA_TYPE IN ('bit', 'tinyint', 'smallint');

-- đặt 3 tên cho cột bảng, hiện số dòng và số khoá cho 2 cột còn lại
SELECT 'customer_analytic' AS bang, COUNT(*) AS so_dong, COUNT(DISTINCT SK_ID_CURR) AS so_khoa 
FROM customer_analytic
UNION ALL
SELECT 'bureau_agg', COUNT(*), COUNT(DISTINCT SK_ID_CURR) 
FROM bureau_agg
UNION ALL
SELECT 'prev_agg', COUNT(*), COUNT(DISTINCT SK_ID_CURR) 
FROM prev_agg;

-- Default rate tổng (phải bằng 0.0807)
-- Ép kiểu số TARGET về float, lấy trung bình, làm tròn 4 số
SELECT round(avg(cast(target as float)), 4) AS default_rate
FROM customer_analytic

-- Số Null trong DAYS_EMPLOYED, YEARS_EMPLOYED, BUR_OVERDUE_COUNT
-- Số 365243 trong FLAG_DAYS_EMPLOYED_ANOM
SELECT
sum(case when DAYS_EMPLOYED is null then 1 else 0 end) as null_day_employed,
sum(case when YEARS_EMPLOYED is null then 1 else 0 end) as null_years_employed,
sum(case when BUR_OVERDUE_COUNT is null then 1 else 0 end) as null_bur_overdue_count,
sum(FLAG_DAYS_EMPLOYED_ANOM)  as so_co_365243
FROM customer_analytic;

-- Kiểm tra cờ bằng JOIN: số FLAG_HAS_BUREAU = 1 phải khớp với số khách ở bureau_agg
SELECT 
    sum(a.FLAG_HAS_BUREAU) as co_bureau_cus,
    sum(case when b.SK_ID_CURR is not null then 1 else 0 end) as so_bureau
FROM customer_analytic as a
LEFT JOIN bureau_agg as b 
    On a.SK_ID_CURR = b.SK_ID_CURR;

-- Tương tự với prev
SELECT 
    sum(a.FLAG_HAS_PREV) as co_prev_cus,
    sum(case when c.SK_ID_CURR is not null then 1 else 0 end) as so_prev
FROM customer_analytic as a
LEFT JOIN prev_agg as c 
    On a.SK_ID_CURR = c.SK_ID_CURR;

-- các cột CODE_GENDER, CODE_GENDER, PREV_LAST_CONTRACT_TYPE ô trống phải là Null, không phải rỗng
SELECT
    SUM(CASE WHEN CODE_GENDER IS NULL THEN 1 ELSE 0 END)             AS null_gender,
    SUM(CASE WHEN CODE_GENDER = '' THEN 1 ELSE 0 END)                AS rong_gender,
    SUM(CASE WHEN PREV_LAST_CONTRACT_TYPE IS NULL THEN 1 ELSE 0 END) AS null_prev_last,
    SUM(CASE WHEN PREV_LAST_CONTRACT_TYPE = '' THEN 1 ELSE 0 END)    AS rong_prev_last
FROM customer_analytic;