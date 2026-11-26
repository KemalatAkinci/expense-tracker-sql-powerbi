/* =====================================================================
   Rapor 6: Bütçeyi aşan kategoriler
   Ne gösteriyor : (1) Hangi ay, hangi kategoride ne kadar aştım?
                   (2) Hangi kategoriler bütçeyi en sık aşıyor?
   T-SQL konuları: View kullanımı, koşullu sayma (SUM + CASE), HAVING
   ===================================================================== */
USE harcama_takibi;
GO

-- 1) Detay: aşılan her ay-kategori, en büyük aşım en üstte
SELECT Yil,
       Ay,
       CategoryName,
       Butce,
       Harcanan,
       Harcanan - Butce AS AsimTutari,
       KullanimYuzdesi
FROM rpt.vw_BudgetVsActual
WHERE Durum = 'Aştı'
ORDER BY AsimTutari DESC;

-- 2) Özet: her kategori kaç ay aştı, ne kadar aştı
SELECT CategoryName,
       COUNT(*) AS ToplamAy,
       SUM(CASE WHEN Durum = 'Aştı' THEN 1 ELSE 0 END) AS AsilanAy,
       CAST(SUM(CASE WHEN Durum = 'Aştı' THEN 1 ELSE 0 END) * 100.0 / COUNT(*)
            AS DECIMAL(5,1)) AS AsmaOrani,
       SUM(CASE WHEN Durum = 'Aştı' THEN Harcanan - Butce ELSE 0 END) AS ToplamAsim
FROM rpt.vw_BudgetVsActual
WHERE Butce IS NOT NULL
GROUP BY CategoryName
HAVING SUM(CASE WHEN Durum = 'Aştı' THEN 1 ELSE 0 END) > 0
ORDER BY AsmaOrani DESC, ToplamAsim DESC;