/* =====================================================================
   Rapor 13: Kategorisi bulunamayan işlemler
   Ne gösteriyor : Hiçbir kurala uymadığı için "Diğer"e düşen (veya hiç
                   kategorilenmemiş) işlemler ve bunlar için yeni kural önerisi
   T-SQL konuları: Geçici tablo (#), CHARINDEX + LEFT ile metin bölme,
                   EXISTS, koşullu toplama, kapsama oranı
   ===================================================================== */
USE harcama_takibi;
GO

/* Bu rapor sistemin "bakım ekranı": Diğer'e düşen işlemlere bakıp
   CategoryRules tablosuna yeni kural eklersin, sonra kategorileri
   sıfırlayıp usp_CategorizeTransactions'ı tekrar çalıştırırsın.

   Aynı listeyi üç sorguda kullanacağımız için geçici tabloya alıyoruz
   (CTE sadece kendisinden hemen sonraki TEK sorguda geçerlidir). */

DROP TABLE IF EXISTS #Bulunamayan;

SELECT TransactionID,
       TxnDate,
       AccountName,
       Description,
       Tutar,
       IslemTuru,
       Source,
       CategoryName,
       -- Açıklamanın ilk kelimesi kural adayı: 'BERBER KADIKOY ISTANBUL TR' -> 'BERBER'
       CASE WHEN CHARINDEX(' ', Description) > 0
            THEN LEFT(Description, CHARINDEX(' ', Description) - 1)
            ELSE Description
       END AS OnerilenPattern
INTO #Bulunamayan
FROM rpt.vw_Transactions
WHERE CategoryName IN ('Diğer', 'Kategorisiz');

-- 1) Kural önerileri: en çok para giden kelimeler en üstte
SELECT b.OnerilenPattern,
       COUNT(*)          AS IslemSayisi,
       SUM(b.Tutar)      AS ToplamTutar,
       MIN(b.TxnDate)    AS IlkTarih,
       MAX(b.TxnDate)    AS SonTarih,
       CASE WHEN EXISTS (SELECT 1 FROM core.CategoryRules cr
                         WHERE cr.Pattern = b.OnerilenPattern)
            THEN 'Kural var ama tutmamış, kontrol et'
            ELSE 'Yeni kural adayı'
       END AS Oneri
FROM #Bulunamayan b
GROUP BY b.OnerilenPattern
ORDER BY ToplamTutar DESC;

-- 2) Detay: işlemlerin tek tek listesi
SELECT TxnDate,
       AccountName,
       Description,
       Tutar,
       Source,
       CategoryName
FROM #Bulunamayan
ORDER BY Tutar DESC;

-- 3) Kapsama: giderlerin yüzde kaçı otomatik olarak kategorilenebildi?
SELECT COUNT(*) AS ToplamGiderIslemi,
       SUM(CASE WHEN CategoryName IN ('Diğer', 'Kategorisiz') THEN 1 ELSE 0 END) AS BulunamayanIslem,
       CAST(SUM(CASE WHEN CategoryName NOT IN ('Diğer', 'Kategorisiz') THEN Tutar ELSE 0 END)
            * 100.0 / SUM(Tutar) AS DECIMAL(5,1)) AS TutarKapsamaYuzdesi
FROM rpt.vw_Transactions
WHERE IslemTuru = 'Gider';
