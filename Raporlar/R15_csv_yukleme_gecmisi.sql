/* =====================================================================
   Rapor 15: CSV yükleme geçmişi
   Ne gösteriyor : usp_LoadBankFile'ın her çalışması: hangi dosya, hangi
                   hesap, başarılı mı, kaç satır yüklendi / atlandı?
                   Ve hesap bazında "en son ne zaman ekstre yükledim?"
   T-SQL konuları: LEFT JOIN, OUTER APPLY ile satır başına alt sorgu,
                   koşullu sayma, MAX(CASE ...), DATEDIFF + GETDATE
   ===================================================================== */
USE harcama_takibi;
GO

-- 1) Yükleme geçmişi: en yeni yükleme en üstte
SELECT l.LoadID,
       l.LoadedAt,
       l.FileName,
       a.AccountName,
       l.Status,
       l.RowsLoaded,
       l.RowsSkipped,
       CAST(l.RowsSkipped * 100.0
            / NULLIF(l.RowsLoaded + l.RowsSkipped, 0) AS DECIMAL(5,1)) AS AtlanmaOrani,
       x.SuAnKayitliIslem,   -- sonradan silinen işlem olduysa RowsLoaded'dan az çıkar
       x.IlkIslemTarihi,
       x.SonIslemTarihi
FROM core.LoadLog l
LEFT JOIN core.Accounts a ON a.AccountID = l.AccountID
OUTER APPLY (
    -- Her yükleme için: bu yüklemeden gelen işlemler şu an core'da ne durumda?
    SELECT COUNT(*)     AS SuAnKayitliIslem,
           MIN(TxnDate) AS IlkIslemTarihi,
           MAX(TxnDate) AS SonIslemTarihi
    FROM core.Transactions t
    WHERE t.LoadID = l.LoadID
) x
ORDER BY l.LoadedAt DESC;

-- 2) Hesap bazında özet: hangi hesabın ekstresini ne zamandır yüklemedim?
SELECT a.AccountName,
       a.AccountType,
       COUNT(l.LoadID)                                          AS ToplamYukleme,
       SUM(CASE WHEN l.Status = 'Basarili' THEN 1 ELSE 0 END)  AS Basarili,
       SUM(CASE WHEN l.Status = 'Hatali'   THEN 1 ELSE 0 END)  AS Hatali,
       ISNULL(SUM(l.RowsLoaded), 0)                             AS ToplamYuklenenSatir,
       MAX(CASE WHEN l.Status = 'Basarili' THEN l.LoadedAt END) AS SonBasariliYukleme,
       DATEDIFF(DAY,
                MAX(CASE WHEN l.Status = 'Basarili' THEN l.LoadedAt END),
                GETDATE())                                      AS SonYuklemedenBeriGun,
       (SELECT COUNT(*) FROM core.Transactions t
        WHERE t.AccountID = a.AccountID AND t.Source = 'Manuel') AS ManuelGirilenIslem
FROM core.Accounts a
LEFT JOIN core.LoadLog l ON l.AccountID = a.AccountID
GROUP BY a.AccountID, a.AccountName, a.AccountType
ORDER BY a.AccountName;
