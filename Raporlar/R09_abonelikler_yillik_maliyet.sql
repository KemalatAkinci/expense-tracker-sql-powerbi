/* =====================================================================
   Rapor 9: Abonelikler ve yıllık maliyeti
   Ne gösteriyor : Her ay aynı yere aynı tutarı ödediğim abonelikler,
                   yıllık maliyetleri ve hâlâ aktif olup olmadıkları
   T-SQL konuları: GROUP BY + HAVING, COUNT(DISTINCT), DATETRUNC,
                   geçici tablo (#), CROSS JOIN
   ===================================================================== */
USE harcama_takibi;
GO

/* Aboneliği nasıl tanıyoruz?
   Aynı açıklama + aynı tutar, en az 6 farklı ayda tekrar ediyorsa abonelik.
   - COUNT(DISTINCT DATETRUNC(MONTH, TxnDate)): kaç FARKLI ayda ödendiği.
     Aynı ay içinde iki kez ödense bile 1 ay sayılır.
   - Kira, aidat ve faturalar da her ay tekrar ediyor ama abonelik değil;
     o yüzden Konut ve Faturalar dışarıda.
   - Not: Gerçek veride bir aboneliğe zam gelirse (Netflix 229,99 -> 249,99)
     iki ayrı satır olarak görünür. */

DROP TABLE IF EXISTS #Abonelik;

WITH Tekrarlayan AS (
    SELECT Description,
           CategoryName,
           Tutar,
           COUNT(DISTINCT DATETRUNC(MONTH, TxnDate)) AS AySayisi,
           MIN(TxnDate) AS IlkOdeme,
           MAX(TxnDate) AS SonOdeme
    FROM rpt.vw_Transactions
    WHERE IslemTuru = 'Gider'
      AND ParentCategoryName NOT IN ('Konut', 'Faturalar')
    GROUP BY Description, CategoryName, Tutar
    HAVING COUNT(DISTINCT DATETRUNC(MONTH, TxnDate)) >= 6
),
SonVeri AS (
    -- Bugünün tarihi yerine verideki son işlem tarihine göre bakıyoruz;
    -- veri birkaç hafta geriden gelse bile abonelik "bitmiş" görünmesin.
    SELECT MAX(TxnDate) AS SonTarih
    FROM core.Transactions
)
SELECT t.Description          AS Abonelik,
       t.CategoryName,
       t.Tutar                AS AylikTutar,
       t.Tutar * 12           AS YillikMaliyet,
       t.AySayisi,
       t.Tutar * t.AySayisi   AS SimdiyeKadarOdenen,
       t.IlkOdeme,
       t.SonOdeme,
       CASE WHEN t.SonOdeme >= DATEADD(MONTH, -2, s.SonTarih)
            THEN 'Aktif' ELSE 'Bitmiş' END AS Durum
INTO #Abonelik
FROM Tekrarlayan t
CROSS JOIN SonVeri s;

-- 1) Abonelik listesi, en pahalı en üstte
SELECT *
FROM #Abonelik
ORDER BY YillikMaliyet DESC;

-- 2) Özet: aktif aboneliklerin toplam aylık ve yıllık maliyeti
SELECT COUNT(*)           AS AktifAbonelikSayisi,
       SUM(AylikTutar)    AS ToplamAylik,
       SUM(YillikMaliyet) AS ToplamYillik
FROM #Abonelik
WHERE Durum = 'Aktif';
