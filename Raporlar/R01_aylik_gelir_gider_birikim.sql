/* =====================================================================
   Rapor 1: Aylık toplam gelir, gider ve birikim
   Ne gösteriyor : Her ay ne kadar kazandım, ne kadar harcadım, ne kaldı?
   T-SQL konuları: GROUP BY, koşullu toplama (SUM + CASE), NULLIF
   ===================================================================== */
SELECT YEAR(TxnDate)  AS Yil,
       MONTH(TxnDate) AS Ay,
       SUM(CASE WHEN IslemTuru = 'Gelir' THEN Tutar ELSE 0 END) AS Gelir,
       SUM(CASE WHEN IslemTuru = 'Gider' THEN Tutar ELSE 0 END) AS Gider,
       SUM(Amount) AS Birikim,
       CAST(SUM(Amount) * 100.0
            / NULLIF(SUM(CASE WHEN IslemTuru = 'Gelir' THEN Tutar ELSE 0 END), 0)
            AS DECIMAL(10,1)) AS TasarrufOrani
FROM rpt.vw_Transactions
GROUP BY YEAR(TxnDate), MONTH(TxnDate)
ORDER BY Yil, Ay;