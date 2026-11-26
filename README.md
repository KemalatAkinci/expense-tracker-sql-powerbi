# 💸 Personal Expense Tracker — SQL Server + Power BI

An end-to-end expense tracking system built with **T-SQL** and **Power BI**.
Bank and credit card statements are loaded from CSV files, cleaned, automatically categorized with rule-based matching, and turned into an interactive 3-page dashboard that answers two simple questions: **"How much did I spend?"** and **"Where did it go?"**

> All data in this repository is synthetic and generated with SQL. No real bank data is included.

![Overview page](images/01_genel_bakis.png)

---

## ✨ Highlights

- **Layered data architecture** — raw staging → cleaned core tables → reporting views (`stg` → `core` → `rpt`)
- **Robust CSV import** — bad dates, non-numeric amounts and empty rows are skipped instead of crashing the load; every load is logged
- **Idempotent loading** — loading the same file twice inserts **0** new rows
- **Automatic categorization** — 40 priority-based keyword rules map bank descriptions (e.g. `MIGROS KADIKOY ISTANBUL TR`) to 25 hierarchical categories
- **Audit trail** — a trigger records the old value of every changed or deleted transaction
- **Budget tracking** — monthly budgets per category with traffic-light status (on track / at risk / over budget)
- **15 analytical SQL reports** covering window functions, recursive CTEs, PIVOT and more
- **Interactive Power BI report** with synced year/month filters across 3 pages

---

## 🏗️ Architecture

```
 Bank / Card CSV           Manual cash entry
        │                          │
        ▼                          │
 ┌──────────────────┐              │
 │ stg               │  raw text, no constraints
 │ BankTransactions_ │  (a broken file never stops the load)
 │ Raw               │              │
 └────────┬─────────┘              │
          │ usp_LoadBankFile        │ usp_AddTransaction
          │ (clean, convert,        │
          │  de-duplicate, log)     │
          ▼                         ▼
 ┌─────────────────────────────────────────┐
 │ core                                    │
 │ Accounts · Categories · CategoryRules   │
 │ Transactions · Budgets · LoadLog        │
 │ TransactionAudit                        │
 └────────────────────┬────────────────────┘
                      │ usp_CategorizeTransactions
                      ▼
 ┌─────────────────────────────────────────┐
 │ rpt (views — the only layer Power BI    │
 │ reads)                                  │
 │ vw_Transactions · vw_Date ·             │
 │ vw_BudgetVsActual                       │
 └────────────────────┬────────────────────┘
                      ▼
               Power BI report
```

**Why three schemas?** Raw files are unpredictable, so `stg` accepts everything as text. All validation happens on the way into `core`, where strict types and constraints protect data quality. Power BI only sees the `rpt` views, so the core tables can change without breaking the report.

---

## 🧰 Tech Stack

| Area | Tools |
|---|---|
| Database | SQL Server 2025, T-SQL |
| IDE | SQL Server Management Studio 22 |
| Reporting | Power BI Desktop (DAX) |
| Version control | Git & GitHub |

---

## 📚 T-SQL Concepts Used

| Topic | Where |
|---|---|
| Schemas, PK / FK / CHECK / UNIQUE / DEFAULT constraints | Table design |
| Stored procedures, parameters with defaults | `usp_LoadBankFile`, `usp_AddTransaction`, `usp_CategorizeTransactions` |
| Transactions & `TRY…CATCH` with `THROW` | All loading procedures |
| Dynamic SQL & `BULK INSERT` | CSV import |
| `TRY_CONVERT`, `NULLIF`, `TRIM`, `TRANSLATE` | Data cleaning |
| Scalar & inline table-valued functions | `fn_CleanDescription`, `fn_CategoryTree` |
| Recursive CTEs | Category hierarchy, top-level category totals |
| `AFTER UPDATE, DELETE` trigger with `inserted` / `deleted` | `trg_Transactions_Audit` |
| `IS DISTINCT FROM` (NULL-safe comparison) | Audit trigger |
| `CROSS APPLY` / `OUTER APPLY` + `TOP 1` | Rule matching by priority |
| Window functions: `LAG`, `SUM() OVER`, `ROW_NUMBER`, `AVG`/`STDEV OVER`, `WINDOW` clause | Reports |
| `PIVOT` (static and dynamic with `STRING_AGG`) | Category × month report |
| `FULL OUTER JOIN` | Budget vs. actual (keeps unbudgeted spend and unused budgets) |
| `GENERATE_SERIES`, `DATETRUNC` | Date dimension view |
| Clustered / nonclustered / unique indexes, `INCLUDE` columns | Performance |

---

## 🗄️ Data Model

| Table | Purpose |
|---|---|
| `stg.BankTransactions_Raw` | Raw CSV rows, all columns as text |
| `core.Accounts` | Bank account, credit card, cash wallet |
| `core.Categories` | Two-level category hierarchy (self-referencing FK) |
| `core.CategoryRules` | Keyword → category rules with priority |
| `core.Transactions` | Clean transactions (expenses negative, income positive) |
| `core.Budgets` | Monthly budget per category |
| `core.LoadLog` | One row per file load: rows loaded / skipped, status |
| `core.TransactionAudit` | Old values of updated or deleted transactions |

**Design rules:** money is always stored as `DECIMAL` (never `FLOAT`), expenses are stored as negative amounts, and the key constraints have readable names such as `PK_Transactions`, `UQ_Transactions_Unique` and `CK_Transactions_Amount`.

---

## 📂 Repository Structure

```
├── sql/
│   ├── 01_kurulum.sql      # database, schemas, tables, constraints, indexes,
│   │                       # functions, views, stored procedures, trigger
│   └── 02_veri.sql         # synthetic data: accounts, categories, rules,
│                           # 24 months of transactions, budgets + initial load
├── Raporlar/
│   ├── R01_aylik_gelir_gider_birikim.sql
│   ├── ...
│   └── R15_csv_yukleme_gecmisi.sql
├── images/                 # report screenshots
├── HarcamaTakip.pbix       # Power BI report
└── README.md
```

> File and object names are in Turkish (e.g. *veri* = data, *kurulum* = setup, *Raporlar* = reports).

---

## 🚀 How to Run

1. **Create the database** — open `sql/01_kurulum.sql` in SSMS and run it. It creates the `harcama_takibi` database (Turkish collation) and every object in it.
2. **Generate the synthetic data** — run `sql/02_veri.sql`. It fills the staging table in bank-CSV format, then loads and categorizes everything:
   ```sql
   EXEC core.usp_LoadBankFile N'banka_hesap.csv', 1, @DosyaOku = 0;
   EXEC core.usp_LoadBankFile N'kredi_karti.csv', 2, @DosyaOku = 0;
   EXEC core.usp_CategorizeTransactions;
   ```
   `@DosyaOku = 0` processes rows already in the staging table. To load a real CSV file (semicolon-separated, UTF-8) instead:
   ```sql
   EXEC core.usp_LoadBankFile N'C:\Data\statement.csv', 1;
   ```
3. **Add a cash expense manually:**
   ```sql
   EXEC core.usp_AddTransaction @AccountID = 3, @Description = N'Bakery', @Amount = -25;
   ```
4. **Run any report** from the `Raporlar/` folder.
5. **Open `HarcamaTakip.pbix`** in Power BI Desktop, update the server name under *Transform data → Data source settings*, and click **Refresh**.

---

## 📊 SQL Reports

| # | Report | Key technique |
|---|---|---|
| 1 | Monthly income, expenses and savings | Conditional aggregation |
| 2 | Month-over-month spending change | `LAG` |
| 3 | Daily running account balance | `SUM() OVER` |
| 4 | Spending share by category | `SUM(SUM()) OVER()` |
| 5 | Top-level category totals | Recursive CTE |
| 6 | Over-budget categories | `HAVING` |
| 7 | Top 10 merchants | `OUTER APPLY` |
| 8 | Top 3 expenses per category | `ROW_NUMBER` |
| 9 | Subscriptions and yearly cost | `COUNT(DISTINCT)` pattern detection |
| 10 | Unusually large expenses | Z-score with `STDEV OVER` |
| 11 | Weekday vs. weekend spending | Date dimension, daily averages |
| 12 | Category × month matrix | `PIVOT` (static + dynamic) |
| 13 | Uncategorized transactions & rule suggestions | String functions, `EXISTS` |
| 14 | Cash vs. card spending | Conditional aggregation |
| 15 | CSV load history | `LoadLog`, `OUTER APPLY` |

---

## 📈 Power BI Report

| Page | Question it answers |
|---|---|
| **Overview** | How much did I earn, spend and save this month? How does it trend? |
| **Categories** | Where does my money go? (treemap + drill-down table) |
| **Budget Control** | Which categories are over budget? (budget vs. actual + traffic-light table) |

Built with DAX measures such as `CALCULATE`, `DIVIDE`, `DATEADD` (month-over-month %), `ALLSELECTED` (share of total) and `TOPN`.

| Overview | Categories | Budget Control |
|---|---|---|
| ![](images/01_genel_bakis.png) | ![](images/02_kategoriler.png) | ![](images/03_butce.png) |

---

## 🧠 Challenges & Lessons Learned

- **Empty string ≠ NULL for dates.** `TRY_CONVERT(DATE, '')` returns `1900-01-01`, not `NULL`. A broken row silently got a 1900 date until I wrapped inputs with `NULLIF(TRIM(x), '')`.
- **`NEWID()` inside `CHOOSE`/`CASE` is re-evaluated for every branch**, which occasionally produced `NULL` descriptions in the synthetic data. Fixed by evaluating the random value once.
- **A wrong `CHECK` constraint (`Amount >= 0`) blocked every expense.** The error only showed an auto-generated name like `CK__Transacti__Amoun__6754599E`, so I learned to name constraints explicitly (`CK_Transactions_Amount`) — the error message then points straight to the broken rule.
- **Initial categorization should not flood the audit log.** The trigger ignores updates where the old category was `NULL`, so only real changes are recorded.
- **Clustered index placement:** the primary key was moved to a nonclustered index so the clustered index could sit on `TxnDate`, the column almost every report filters by.

---

## 🔭 Possible Improvements

- Model transfers between accounts (e.g. credit card payments) as a separate type so they are excluded from income/expense totals
- Bank-specific import profiles for different CSV layouts
- Multi-user / multi-company support with a `CompanyID` column
- Scheduled refresh through the Power BI Service

---

## 👤 Author

**Kemalata Akıncı**
[LinkedIn](https://www.linkedin.com/in/kemalata-ak%C4%B1nc%C4%B1-66571936b/) · [GitHub](https://github.com/KemalatAkinci)
