/* =====================================================================
   Rapor 5: Üst kategori toplamları
   Ne gösteriyor : Her harcama, ağacın en tepesindeki kategoriye taşınır
                   ve orada toplanır (kaç seviye olursa olsun)
   T-SQL konuları: Recursive CTE (kökü aşağı doğru miras bırakma),
                   GROUP BY, SUM(SUM()) OVER ()
   ===================================================================== */
USE harcama_takibi;
GO

WITH KokBul AS (
    -- Başlangıç: tepedeki kategoriler kendi kökleridir
    SELECT CategoryID,
           CategoryID   AS KokID,
           CategoryName AS KokAdi
    FROM core.Categories
    WHERE ParentCategoryID IS NULL

    UNION ALL

    -- Tekrar: her çocuk, ebeveyninin kökünü devralır
    SELECT c.CategoryID,
           k.KokID,
           k.KokAdi
    FROM core.Categories c
    JOIN KokBul k ON c.ParentCategoryID = k.CategoryID
)
SELECT k.KokAdi AS UstKategori,
       SUM(-t.Amount) AS Harcanan,
       CAST(SUM(-t.Amount) * 100.0
            / SUM(SUM(-t.Amount)) OVER () AS DECIMAL(5,1)) AS Yuzde
FROM core.Transactions t
JOIN KokBul k ON k.CategoryID = t.CategoryID
WHERE t.Amount < 0
GROUP BY k.KokAdi
ORDER BY Harcanan DESC;