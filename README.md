# Home Credit Default Risk: Customer Segment Analysis

A learning project on the public Kaggle dataset *Home Credit Default Risk* (not data from a real bank). The analysis is descriptive and diagnostic; I did not build a prediction model.

## Business question

Which customer segments and application characteristics are associated with a higher or lower default rate? The goal is to find where underwriting should be stricter and where lending could be expanded, including to applicants with no credit-bureau history.

`TARGET = 1` is used as defined by the dataset ("default"). It is **not** treated as equal to NPL (non-performing loan) as reported by a bank. The overall default rate in `application_train` is **8.07%**.

## Data

| Table | Rows × columns | Key |
|---|---|---|
| `application_train` | 307,511 × 122 | `SK_ID_CURR` |
| `bureau` | 1,716,428 × 17 | `SK_ID_BUREAU` (FK `SK_ID_CURR`) |
| `previous_application` | 1,670,214 × 37 | `SK_ID_PREV` (FK `SK_ID_CURR`) |

`application_train` has a one-to-many relationship with each of the other two tables through `SK_ID_CURR`. The data is not included in the repo; see [data/README.md](data/README.md).

## Project structure

The project is split into tasks, done in order, each with its own deliverable.

| Task | Content | Status |
|---|---|---|
| 1 | Business problem, KPIs and analysis approach, data check | Done: [docs/Task1_tong-hop.md](docs/Task1_tong-hop.md) |
| 2 | Data cleaning in Python and Power Query | Done: [docs/Task2_tong-hop.md](docs/Task2_tong-hop.md) |
| 3 | SQL analysis (SQL Server) | Done: [docs/Task3_tong-hop.md](docs/Task3_tong-hop.md), queries in [sql/](sql/) |
| 4–5 | Power BI data model and dashboard | Not started |
| 6 | Data visualization | Not started |
| 8 | Diagnostic analysis (answers to the 9 analysis questions) | Not started |

Insights and results go into this README only after they have been computed from the data.

## Task 1 summary

- Started from the business problem before looking at the data. An overall default rate of 8.07% is not enough to act on: it does not show where risk is concentrated, and tightening for everyone would turn away good customers.
- Translated the needs of three (assumed) teams (Risk, Sales/Product, Underwriting) into 9 analysis questions and 6 KPIs, and tied each KPI to the decision it supports.
- Documented the measurement choices and the alternatives I considered: lift together with segment share, debt-to-income ratios instead of absolute amounts, quantile bands because of income outliers, and a size × risk matrix (with a neutral zone and a minimum segment size) to turn results into actions.
- Checked whether the data can answer the questions before analysing it: one-to-many table structure and 9 data issues, each with its impact on the results. Clarified that `TARGET` is not the same as NPL.
- Used the initial exploration only to form hypotheses (age, education, occupation, debt burden), which later tasks test.
- Full details (in Vietnamese): [docs/Task1_tong-hop.md](docs/Task1_tong-hop.md)

## Task 2 summary

- Cleaned `application_train`, `bureau` and `previous_application` in Python (pandas). No application was dropped. Problem rows are flagged instead (e.g. `FLAG_DAYS_EMPLOYED_ANOM` for the 55,374 rows with `DAYS_EMPLOYED = 365243`), and missing values are not imputed with means.
- Aggregated `bureau` and `previous_application` to one row per customer before joining, so the analysis table `customer_analytic` keeps 307,511 rows × 43 columns and the default rate stays at 8.07%.
- Added derived columns: age band, credit/income and annuity/income ratios with quintile bands, and flags for bureau history, bureau overdue and previously refused applications.
- Found that the sentinel value `365243` also appears in five `DAYS_*` columns of `previous_application` (not found in Task 1).
- Repeated the main steps in Power Query; all 6 reconciliation figures match Python. 9/9 automated data-quality checks pass.
- Full details (in Vietnamese): [docs/Task2_tong-hop.md](docs/Task2_tong-hop.md)

## Task 3 summary

- Loaded the cleaned tables into SQL Server and answered 8 of the 9 analysis questions with SQL (aggregations, `CASE WHEN`, `LEFT JOIN`, window functions for share and ranking, subqueries for lift). The size × risk matrix (Q6) moves to Power BI.
- Overall default rate: 8.07% (24,825 of 307,511 applications). The default rate falls steadily with age, from 12.30% (25 and under) to 5.22% (over 55).
- Higher-risk groups: applicants with an overdue loan at another lender (15.90%, lift 1.97, but only 3,397 customers), previously refused applicants (10.32%, lift 1.28, 32.6% of applications) and applicants with no credit-bureau history (10.12%, lift 1.25, 14.3% of applications).
- Credit-to-income does not raise risk steadily: the default rate peaks in the middle quintile (8.93%) and is lowest in the top quintile (7.25%).
- SQL results match pandas on all reconciliation checks. The SQL Server import wizard silently dropped 222 cells (wrong `bit` type, zero values). I caught this by comparing NULL counts with figures known from cleaning, and fixed it.
- Full details (in Vietnamese): [docs/Task3_tong-hop.md](docs/Task3_tong-hop.md)

## Limitations

- No profit, LGD or loss data, so risk is measured by default rate only.
- No calendar time axis (dates are relative `DAYS_*` values), so there is no trend analysis.
- Rejected applications are not in `application_train`, so approval or rejection rates of the current application cannot be analysed.
- Results show association, not causation.

## Repository layout

```
docs/          Task documents and images
notebooks/     Google Colab / Jupyter notebook (Task 1 exploration, Task 2 cleaning, Task 3 reconciliation)
powerbi/       Power Query (M) code for Task 2 (.pbix not committed: it embeds the data)
sql/           SQL Server queries for Task 3
data/          Place Kaggle CSVs here (ignored by git)
```

## How to reproduce

1. Download the data (see `data/README.md`).
2. Install dependencies: `pip install -r requirements.txt`.
3. Open `notebooks/Home_Credit_DA_Project.ipynb`. It reads data from Google Drive (`/content/drive/MyDrive/home-credit/`); change the path if running locally. Task 2 writes the cleaned tables to `processed/` in the same folder (not committed).
4. Task 3: load `processed/*.csv` into SQL Server (database `HomeCredit`) and run `sql/pre_task3.sql` (load checks and the fix for 2 `DAYS_EMPLOYED` cells), then `sql/task3.sql` (analysis queries).
