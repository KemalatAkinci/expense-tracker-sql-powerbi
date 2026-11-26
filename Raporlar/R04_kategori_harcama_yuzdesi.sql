/* =====================================================================
   Rapor 4: Kategorilere göre harcama yüzdesi
   Ne gösteriyor : Her kategorinin toplam harcamadaki payı ve
                   kendi üst kategorisi içindeki payı
   T-SQL konuları: GROUP BY, SUM(SUM()) OVER () (gruplar üzerinde window),
                   PARTITION BY ile grup içi yüzde
   ===================================================================== */
USE harcama_takibi;
GO

SELECT ParentCategoryName,
       CategoryName,
       SUM(Tutar) AS Harcanan,
       CAST(SUM(Tutar) * 100.0
            / SUM(SUM(Tutar)) OVER () AS DECIMAL(5,1)) AS GenelYuzde,
       CAST(SUM(Tutar) * 100.0
            / SUM(SUM(Tutar)) OVER (PARTITION BY ParentCategoryName) AS DECIMAL(5,1)) AS GrupIciYuzde
FROM rpt.vw_Transactions
WHERE IslemTuru = 'Gider'
GROUP BY ParentCategoryName, CategoryName
ORDER BY ParentCategoryName, Harcanan DESC;