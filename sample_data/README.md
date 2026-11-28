# Sample bank files

Two small, synthetic statement files for **November 2026** in the format that `core.usp_LoadBankFile` expects. Use them to try the real file-import path (`BULK INSERT`), which `02_veri.sql` skips because it writes the synthetic history straight into the staging table.

| File | Account | Rows |
|---|---|---|
| `banka_hesap_2026_11.csv` | 1 – bank account | 8 (salary, rent, bills) |
| `kredi_karti_2026_11.csv` | 2 – credit card | 30 (groceries, fuel, subscriptions…) |

## Format

```
Tarih;Aciklama;Tutar;Bakiye
15.11.2026;MAAS ODEMESI - ABC TEKNOLOJI A.S.;140250,00;154762,85
```

- Semicolon-separated, UTF-8, first row is the header
- Date: `dd.MM.yyyy`
- Amount: Turkish decimal comma, **expenses negative**, income positive
- Balance is optional (kept in staging only)

## Rows that are wrong on purpose

The card file ends with two test rows:

| Row | Expected result |
|---|---|
| `31.11.2026;MIGROS KADIKOY…` | **Skipped**: November has no 31st, so `TRY_CONVERT` returns `NULL` |
| `18.11.2026;   starbucks    besiktas   istanbul tr ;…` | **Loaded and cleaned** to `STARBUCKS BESIKTAS ISTANBUL TR`, then categorized |

After loading, `core.LoadLog` shows **8 loaded / 0 skipped** for the bank file and **29 loaded / 1 skipped** for the card file. Loading the same file again inserts 0 rows.

## How to load

```sql
EXEC core.usp_LoadBankFile 'C:\path\to\repo\sample_data\banka_hesap_2026_11.csv', 1;
EXEC core.usp_LoadBankFile 'C:\path\to\repo\sample_data\kredi_karti_2026_11.csv', 2;
EXEC core.usp_CategorizeTransactions;

SELECT TOP (2) * FROM core.LoadLog ORDER BY LoadID DESC;
```

> `BULK INSERT` reads the file with the **SQL Server service account**, not your Windows user. If you get *"Operating system error 5 (Access is denied)"*, copy the files to a folder such as `C:\Data\` and use that path.
