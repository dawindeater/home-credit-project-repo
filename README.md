# Home Credit Default Risk: Customer Segment Analysis

A learning project on the public Kaggle dataset *Home Credit Default Risk* (not data from a real bank). It is a descriptive and diagnostic analysis, not a prediction model.

## Business question

Which customer segments and application characteristics are associated with a higher or lower default rate, so that underwriting can be stricter in some segments and lending can be expanded in others, including applicants with no credit-bureau history?

`TARGET = 1` is used as defined by the dataset ("default"). It is **not** treated as equal to NPL (non-performing loan) as reported by a bank. Overall default rate in `application_train`: **8.07%**.

## Data

| Table | Rows × columns | Key |
|---|---|---|
| `application_train` | 307,511 × 122 | `SK_ID_CURR` |
| `bureau` | 1,716,428 × 17 | `SK_ID_BUREAU` (FK `SK_ID_CURR`) |
| `previous_application` | 1,670,214 × 37 | `SK_ID_PREV` (FK `SK_ID_CURR`) |

Relationships are one-to-many from `application_train` to the other two tables through `SK_ID_CURR`. Data is not included in the repo; see [data/README.md](data/README.md).

## Project structure

The project is built as a sequence of tasks, each with its own deliverable. Tasks are done in this order.

| Task | Content                                                   | Status                                                                                                       |
| ---- | --------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| 1    | Business problem, KPIs and analysis approach, data check  | Done: [docs/Task1_tong-hop.md](docs/Task1_tong-hop.md)                                                       |
| 2    | Data cleaning in Python and Power Query                   | Done: [docs/Task2_tong-hop.md](docs/Task2_tong-hop.md)                                                       |
| 3    | SQL analysis (SQL Server)                                 | Done: [docs/Task3_tong-hop.md](docs/Task3_tong-hop.md), queries in [sql/](sql/)                              |
| 4–5  | Power BI data model and dashboard                         | Done: [docs/Task4_tong-hop.md](docs/Task4_tong-hop.md), Power BI project in [powerbi/Task4/](powerbi/Task4/) |
| 6    | Data visualization                                        | Not started                                                                                                  |
| 7    | Diagnostic analysis (answers to the 9 analysis questions) | Not started                                                                                                  |

Insights and results will be added to this README only after they are computed from the data.

## Task 1 summary

- Started from the business problem, not the data: an overall default rate of 8.07% is not enough to act on, because it does not show where risk is concentrated, and tightening for everyone would turn away good customers.
- Translated the needs of three (assumed) teams (Risk, Sales/Product, Underwriting) into 9 analysis questions and 6 KPIs; each KPI is tied to the decision it supports.
- Documented the measurement choices and the alternatives considered: lift together with segment share, debt-to-income ratios instead of absolute amounts, quantile bands because of income outliers, and a size × risk matrix (with a neutral zone and a minimum segment size) to turn results into actions.
- Checked whether the data can answer the questions before analysing: one-to-many table structure, 9 data issues, each with its impact on the results. Clarified that `TARGET` is not the same as NPL.
- Initial exploration was used only to form hypotheses (age, education, occupation, debt burden), to be tested in later tasks.
- Full details (in Vietnamese): [docs/Task1_tong-hop.md](docs/Task1_tong-hop.md)

## Task 2 summary

- Cleaned `application_train`, `bureau` and `previous_application` in Python (pandas). No application was dropped: problem rows are flagged instead (e.g. `FLAG_DAYS_EMPLOYED_ANOM` for the 55,374 rows with `DAYS_EMPLOYED = 365243`), and missing values are not imputed with means.
- Aggregated `bureau` and `previous_application` to one row per customer before joining, so the analysis table `customer_analytic` keeps 307,511 rows × 43 columns and the default rate stays at 8.07%.
- Added derived columns: age band, credit/income and annuity/income ratios with quintile bands, flags for bureau history, bureau overdue and previously refused applications.
- New finding: the sentinel `365243` also appears in five `DAYS_*` columns of `previous_application`.
- Repeated the main steps in Power Query; all 6 reconciliation figures match Python. 9/9 automated data-quality checks pass.
- Full details (in Vietnamese): [docs/Task2_tong-hop.md](docs/Task2_tong-hop.md)

## Task 3 summary

- Loaded the cleaned tables into SQL Server and answered 8 of the 9 analysis questions with SQL (aggregations, `CASE WHEN`, `LEFT JOIN`, window functions for share and ranking, subqueries for lift). The size × risk matrix (Q6) moves to Power BI.
- Overall default rate: 8.07% (24,825 of 307,511 applications). Default rate falls steadily with age, from 12.30% (25 and under) to 5.22% (over 55).
- Higher-risk groups: applicants with an overdue loan at another lender (15.90%, lift 1.97, only 3,397 customers), previously refused applicants (10.32%, lift 1.28, 32.6% of applications) and applicants with no credit-bureau history (10.12%, lift 1.25, 14.3% of applications).
- Credit-to-income does not increase risk steadily: the default rate peaks in the middle quintile (8.93%) and is lowest in the top quintile (7.25%).
- SQL results match pandas on all reconciliation checks. The SQL Server import wizard silently dropped 222 cells (wrong `bit` type, zero values); this was caught by comparing NULL counts with known figures and fixed.
- Full details (in Vietnamese): [docs/Task3_tong-hop.md](docs/Task3_tong-hop.md)

## Task 4 summary

![Dashboard overview](docs/images/Task4_PBI_Dashboard1.png)

- Connected Power BI directly to the SQL Server database from Task 3 (Import mode), so SQL and the dashboard share one source of truth.
- Built a small star schema: one fact table (one row per application) and three dimensions (age band with sort order, occupation, bureau flag); `bureau_agg` and `prev_agg` were deliberately not loaded because their columns are already in the fact table.
- Wrote reusable DAX measures (count, default rate, share, lift, matrix label, threshold colours); overall rate and share use `REMOVEFILTERS` so the 8.07% baseline and the 10% size threshold stay fixed when slicers change.
- Delivered a 3-page dashboard, one page per user group: portfolio overview (Risk), underwriting criteria (Underwriting), growth opportunities with the size × risk matrix (Sales/Product).
- Size × risk matrix (Q6): ages 45–55 and over 55 are large, low-risk segments ("expand"); age 25–35, Laborers (lift 1.31) and Sales staff (lift 1.19) are large, high-risk segments ("tighten underwriting"). All checked figures match SQL and Python.
- Full details (in Vietnamese): [docs/Task4_tong-hop.md](docs/Task4_tong-hop.md)

## Limitations

- No profit, LGD or loss data, so risk is measured by default rate only.
- No calendar time axis (dates are relative `DAYS_*`), so no trend analysis.
- Rejected applications are not in `application_train`, so approval or rejection rates of the current application cannot be analysed.
- Results show association, not causation.

## Repository layout

```
docs/          Task documents and images
notebooks/     Google Colab / Jupyter notebook (Task 1 exploration, Task 2 cleaning, Task 3 reconciliation)
powerbi/       Power Query (M) code for Task 2; Task 4 Power BI project (.pbip, text-based, no data) and DAX measures (.pbix not committed: it embeds the data)
sql/           SQL Server queries for Task 3
data/          Place Kaggle CSVs here (ignored by git)
```

## How to reproduce

1. Download the data (see `data/README.md`).
2. Install dependencies: `pip install -r requirements.txt`.
3. Open `notebooks/Home_Credit_DA_Project.ipynb`. It reads data from Google Drive (`/content/drive/MyDrive/home-credit/`); change the path if running locally. Task 2 writes the cleaned tables to `processed/` in the same folder (not committed).
4. Task 3: load `processed/*.csv` into SQL Server (database `HomeCredit`) and run `sql/pre_task3.sql` (post-load checks and fixes) first, then `sql/task3.sql`.
5. Task 4: open `powerbi/Task4/HomeCredit_Task4.pbip` in Power BI Desktop, set the `SqlServer` parameter if your server is not `localhost`, then Refresh.
