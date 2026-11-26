/* =====================================================================
   Rapor 2: Geçen aya göre harcama değişimi
   Ne gösteriyor : Her ayın gideri bir önceki aya göre ne kadar arttı/azaldı?
   T-SQL konuları: CTE, LAG (window function), WINDOW tanımı, NULLIF
   ===================================================================== */
WITH Aylik AS (
    SELECT YEAR(TxnDate)  AS Yil,
           MONTH(TxnDate) AS Ay,
           SUM(Tutar)     AS Gider
    FROM rpt.vw_Transactions
    WHERE IslemTuru = 'Gider'
    GROUP BY YEAR(TxnDate), MONTH(TxnDate)
)
SELECT Yil,
       Ay,
       Gider,
       LAG(Gider) OVER w                  AS GecenAyGider,
       Gider - LAG(Gider) OVER w          AS Fark,
       CAST((Gider - LAG(Gider) OVER w) * 100.0
            / NULLIF(LAG(Gider) OVER w, 0)
            AS DECIMAL(10,1))             AS DegisimYuzdesi
FROM Aylik
WINDOW w AS (ORDER BY Yil, Ay)
ORDER BY Yil, Ay;