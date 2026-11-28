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
- **Ready-to-load sample files** — two bank-format CSVs in [`sample_data/`](sample_data/) to try the real `BULK INSERT` import
- **Automatic categorization** — 40 priority-based keyword rules map bank descriptions (e.g. `MIGROS KADIKOY ISTANBUL TR`) to 25 hierarchical categories
- **Audit trail** — a trigger records the old value of every changed or deleted transaction
- **Budget tracking** — monthly budgets per category with traffic-light status (on track / at risk / over budget)
- **15 analytical SQL reports** covering window functions, recursive CTEs, PIVOT and more
- **Interactive Power BI report** — 3 pages with year/month filters, drill-down and conditional formatting

---

## 🏗️ Architecture

```
 Bank / Card CSV                 Manual cash entry
         │                        │
         ▼                        │
 ┌──────────────────────────┐     │
 │ stg                      │     │
 │ BankTransactions_Raw     │     │
 │ raw text, no constraints │     │
 └───────┬──────────────────┘     │
         │ usp_LoadBankFile       │ usp_AddTransaction
         │ clean · convert ·      │
         │ de-duplicate · log     │
         ▼                        ▼
 ┌───────────────────────────────────────────────┐
 │ core                                          │
 │ Accounts · Categories · CategoryRules         │
 │ Transactions · Budgets · LoadLog              │
 │ TransactionAudit                              │
 └───────────────────────┬───────────────────────┘
                         │ usp_CategorizeTransactions
                         ▼
 ┌───────────────────────────────────────────────┐
 │ rpt  (the only layer Power BI reads)          │
 │ vw_Transactions · vw_Date · vw_BudgetVsActual │
 └───────────────────────┬───────────────────────┘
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
├── sample_data/            # example bank & card CSVs (Nov 2026) to test the file import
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
   `@DosyaOku = 0` processes rows already in the staging table.
3. **Load a real CSV file** — try the two sample statements in [`sample_data/`](sample_data/) (semicolon-separated, UTF-8):
   ```sql
   EXEC core.usp_LoadBankFile 'C:\path\to\repo\sample_data\banka_hesap_2026_11.csv', 1;
   EXEC core.usp_LoadBankFile 'C:\path\to\repo\sample_data\kredi_karti_2026_11.csv', 2;
   EXEC core.usp_CategorizeTransactions;
   ```
   Expected: 8 + 29 rows loaded, 1 deliberately invalid row skipped, and 0 rows if you load a file again. See [`sample_data/README.md`](sample_data/README.md) for the format.
4. **Add a cash expense manually:**
   ```sql
   EXEC core.usp_AddTransaction @AccountID = 3, @Description = N'Bakery', @Amount = -25;
   ```
5. **Run any report** from the `Raporlar/` folder.
6. **Open `HarcamaTakip.pbix`** in Power BI Desktop, update the server name under *Transform data → Data source settings*, and click **Refresh**.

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
- **Testing with my own bank exports exposed problems synthetic data never did.** One bank wrote amounts as `-1500.0` (decimal point) while the parser expected `-1.500,00`, which would have made every amount 10× too large. Transfers between my own accounts and credit-card payments counted the same money twice, so they are filtered out before loading. (My real data is kept outside this repository.)
- **A column that was too narrow broke file imports.** `FileName` was `NVARCHAR(50)` while the procedure parameter was `NVARCHAR(260)`, so a normal Windows path failed with *"String or binary data would be truncated"*. Lesson: column sizes must match the parameters that feed them.
- **"No data" is not "zero".** The month-over-month measure showed **-100 %** for a month with no transactions. It now returns blank when either month is empty, because a dashboard should never invent a trend.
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
