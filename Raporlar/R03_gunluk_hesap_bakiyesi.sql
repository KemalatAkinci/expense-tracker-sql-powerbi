/* =====================================================================
   Rapor 3: Gün gün hesap bakiyesi
   Ne gösteriyor : Her hesabın, her işlem günü sonundaki bakiyesi
   T-SQL konuları: SUM() OVER (kümülatif toplam), PARTITION BY,
                   ROWS UNBOUNDED PRECEDING, WINDOW tanımı
   ===================================================================== */
USE harcama_takibi;
GO

WITH Gunluk AS (
    SELECT t.AccountID,
           t.AccountName,
           a.OpeningBalance,
           t.TxnDate,
           SUM(t.Amount) AS GunlukNet
    FROM rpt.vw_Transactions t
    JOIN core.Accounts a ON a.AccountID = t.AccountID
    GROUP BY t.AccountID, t.AccountName, a.OpeningBalance, t.TxnDate
)
SELECT AccountName,
       TxnDate,
       GunlukNet,
       OpeningBalance + SUM(GunlukNet) OVER w AS Bakiye
FROM Gunluk
WINDOW w AS (PARTITION BY AccountID ORDER BY TxnDate ROWS UNBOUNDED PRECEDING)
ORDER BY AccountName, TxnDate;