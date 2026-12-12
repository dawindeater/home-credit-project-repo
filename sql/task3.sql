USE HomeCredit

-- Q1. số hồ sơ, số default, default rate
SELECT 
count(*) as so_ho_so,
sum(TARGET) as so_default,
round(sum(TARGET)*1.0 /count(*), 5) as default_rate
FROM customer_analytic;

--Q2, Q3. Mẫu phân khúc theo NAME_CONTRACT_TYPE
SELECT NAME_CONTRACT_TYPE,
count(*) as so_ho_so,
round(count(*)*1.0 / sum(count(*)) over(), 5) as ty_trong, -- tỷ trọng nhóm hồ sơ / tổng
round(sum(TARGET)*1.0 /count(*), 5) as default_rate, -- default rate theo nhóm
round(sum(TARGET)*1.0 /count(*), 5) / (SELECT sum(TARGET)*1.0 /count(*) FROM customer_analytic) as lift -- default rate theo nhóm / tổng default rate
FROM customer_analytic
GROUP BY NAME_CONTRACT_TYPE;

-- Q2, Q3 phân khúc theo AGE_BAND
SELECT AGE_BAND,
count(*) as so_ho_so,
round(count(*)*1.0 / sum(count(*)) over(), 5) as ty_trong, -- tỷ trọng nhóm / tổng
round(sum(TARGET)*1.0 /count(*), 5) as default_rate, -- default rate theo nhóm
round(sum(TARGET)*1.0 /count(*), 5) / (SELECT sum(TARGET)*1.0 /count(*) FROM customer_analytic) as lift -- default rate theo nhóm / tổng default rate
FROM customer_analytic
GROUP BY AGE_BAND
ORDER BY min(AGE);

-- Q2, Q3. phân khúc theo OCCUPATION_TYPE
SELECT OCCUPATION_TYPE,
count(*) as so_ho_so,
round(count(*)*1.0 / sum(count(*)) over(), 5) as ty_trong, -- tỷ trọng nhóm / tổng
round(sum(TARGET)*1.0 /count(*), 5) as default_rate, -- default rate theo nhóm
round(sum(TARGET)*1.0 /count(*), 5) / (SELECT sum(TARGET)*1.0 /count(*) FROM customer_analytic) as lift, -- default rate theo nhóm / tổng default rate
RANK() OVER (ORDER BY AVG(TARGET * 1.0) DESC) AS hang_rui_ro
FROM customer_analytic
GROUP BY OCCUPATION_TYPE
ORDER BY hang_rui_ro;

-- Q4. default rate theo band khoản vay / thu nhập
SELECT
    CREDIT_INCOME_BAND,
    MIN(CREDIT_INCOME_RATIO) AS ty_le_min,
    MAX(CREDIT_INCOME_RATIO) AS ty_le_max,
    COUNT(*) AS so_ho_so,
    ROUND(COUNT(*) * 1.0 / SUM(COUNT(*)) OVER (), 4) AS ty_trong,
    ROUND(AVG(TARGET * 1.0), 4) AS default_rate,
    ROUND(AVG(TARGET * 1.0) / (SELECT AVG(TARGET * 1.0) FROM customer_analytic), 2) AS lift
FROM customer_analytic
GROUP BY CREDIT_INCOME_BAND
ORDER BY CREDIT_INCOME_BAND;

-- Q4. default rate ANNUITY_INCOME_BAND
SELECT
    ANNUITY_INCOME_BAND,
    MIN(ANNUITY_INCOME_RATIO) AS ty_le_min,
    MAX(ANNUITY_INCOME_RATIO) AS ty_le_max,
    COUNT(*) AS so_ho_so,
    ROUND(COUNT(*) * 1.0 / SUM(COUNT(*)) OVER (), 4) AS ty_trong,
    ROUND(AVG(TARGET * 1.0), 4) AS default_rate,
    ROUND(AVG(TARGET * 1.0) / (SELECT AVG(TARGET * 1.0) FROM customer_analytic), 2) AS lift
FROM customer_analytic
WHERE ANNUITY_INCOME_BAND IS NOT NULL
GROUP BY ANNUITY_INCOME_BAND
ORDER BY ANNUITY_INCOME_BAND;

-- Q5. default rate theo cờ từng bị từ chối
select
    FLAG_EVER_REFUSED,
    count(*)                                          as so_ho_so,
    round(count(*) * 1.0 / sum(count(*)) over (), 4)  as ty_trong,
    round(avg(TARGET * 1.0), 4)                       as default_rate,
    round(avg(TARGET * 1.0)
          / (select avg(TARGET * 1.0) from customer_analytic), 2) as lift
from customer_analytic
group by FLAG_EVER_REFUSED
order by FLAG_EVER_REFUSED;

-- Q7. default rate theo cờ quá hạn bureau (chỉ khách có bureau)
select
    FLAG_BUR_OVERDUE,
    count(*)                                          as so_ho_so,
    round(count(*) * 1.0 / sum(count(*)) over (), 4)  as ty_trong,
    round(avg(TARGET * 1.0), 4)                       as default_rate,
    round(avg(TARGET * 1.0)
          / (select avg(TARGET * 1.0) from customer_analytic), 2) as lift
from customer_analytic
where FLAG_HAS_BUREAU = 1 -- chỉ lấy khách có lịch sử bureau
group by FLAG_BUR_OVERDUE
order by FLAG_BUR_OVERDUE;

-- Q8. default rate theo loại hợp đồng của hồ sơ cũ gần nhất
select
    PREV_LAST_CONTRACT_TYPE,
    count(*)                                          as so_ho_so,
    round(count(*) * 1.0 / sum(count(*)) over (), 4)  as ty_trong,
    round(avg(TARGET * 1.0), 4)                       as default_rate,
    round(avg(TARGET * 1.0)
          / (select avg(TARGET * 1.0) from customer_analytic), 2) as lift
from customer_analytic
where PREV_LAST_CONTRACT_TYPE is not null -- bỏ khách chưa có hồ sơ cũ
  and PREV_LAST_CONTRACT_TYPE <> 'XNA' -- bỏ loại hợp đồng không xác định
group by PREV_LAST_CONTRACT_TYPE
order by so_ho_so desc; -- nhóm đông nhất lên đầu

-- Q9. default rate và tỷ trọng theo có / không có bureau
select
    FLAG_HAS_BUREAU,
    count(*)                                          as so_ho_so,
    round(count(*) * 1.0 / sum(count(*)) over (), 4)  as ty_trong,
    round(avg(TARGET * 1.0), 4)                       as default_rate,
    round(avg(TARGET * 1.0)
          / (select avg(TARGET * 1.0) from customer_analytic), 2) as lift
from customer_analytic
group by FLAG_HAS_BUREAU
order by FLAG_HAS_BUREAU;