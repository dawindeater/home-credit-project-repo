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

| Task | Content | Status |
|---|---|---|
| 1 | Data understanding, business context, data dictionary, analysis questions | Done: [docs/Task1_tong-hop.md](docs/Task1_tong-hop.md) |
| 2 | Data cleaning in Python and Power Query | Done: [docs/Task2_tong-hop.md](docs/Task2_tong-hop.md) |
| 3 | SQL analysis | Not started |
| 4–5 | Power BI data model and dashboard | Not started |
| 6 | Data visualization | Not started |
| 8 | Diagnostic analysis (answers to the 9 analysis questions) | Not started |

Insights and results will be added to this README only after they are computed from the data.

## Task 1 summary

- Data issues found (not yet fixed): sentinel value `DAYS_EMPLOYED = 365243` (18.0% of applications, coinciding with `ORGANIZATION_TYPE = XNA`), structural missing values in `OWN_CAR_AGE`, extreme values in `AMT_INCOME_TOTAL`, `XNA` categories, many columns with more than 50% missing.
- 6 core KPIs based on default rate, lift, share and a size × risk matrix.
- 21 columns selected and documented in a data dictionary; 9 analysis questions.
- Full details (in Vietnamese): [docs/Task1_tong-hop.md](docs/Task1_tong-hop.md)

## Task 2 summary

- Cleaned `application_train`, `bureau` and `previous_application` in Python (pandas). No application was dropped: problem rows are flagged instead (e.g. `FLAG_DAYS_EMPLOYED_ANOM` for the 55,374 rows with `DAYS_EMPLOYED = 365243`), and missing values are not imputed with means.
- Aggregated `bureau` and `previous_application` to one row per customer before joining, so the analysis table `customer_analytic` keeps 307,511 rows × 43 columns and the default rate stays at 8.07%.
- Added derived columns: age band, credit/income and annuity/income ratios with quintile bands, flags for bureau history, bureau overdue and previously refused applications.
- New finding: the sentinel `365243` also appears in five `DAYS_*` columns of `previous_application`.
- Repeated the main steps in Power Query; all 6 reconciliation figures match Python. 9/9 automated data-quality checks pass.
- Full details (in Vietnamese): [docs/Task2_tong-hop.md](docs/Task2_tong-hop.md)

## Limitations

- No profit, LGD or loss data, so risk is measured by default rate only.
- No calendar time axis (dates are relative `DAYS_*`), so no trend analysis.
- Rejected applications are not in `application_train`, so approval or rejection rates of the current application cannot be analysed.
- Results show association, not causation.

## Repository layout

```
docs/          Task documents and images
notebooks/     Google Colab / Jupyter notebook (Task 1 exploration, Task 2 cleaning)
powerbi/       Power Query (M) code for Task 2 (.pbix not committed: it embeds the data)
data/          Place Kaggle CSVs here (ignored by git)
```

## How to reproduce

1. Download the data (see `data/README.md`).
2. Install dependencies: `pip install -r requirements.txt`.
3. Open `notebooks/Home_Credit_DA_Project.ipynb`. It reads data from Google Drive (`/content/drive/MyDrive/home-credit/`); change the path if running locally. Task 2 writes the cleaned tables to `processed/` in the same folder (not committed).
