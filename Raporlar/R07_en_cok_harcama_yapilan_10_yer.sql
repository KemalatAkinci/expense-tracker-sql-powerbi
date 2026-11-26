/* =====================================================================
   Rapor 7: En çok harcama yapılan 10 yer
   Ne gösteriyor : Param en çok hangi işyerine / markaya gitti?
                   (MIGROS KADIKOY ve MIGROS BESIKTAS aynı yer sayılır)
   T-SQL konuları: OUTER APPLY + TOP 1, COALESCE, GROUP BY, TOP
   ===================================================================== */
USE harcama_takibi;
GO

/* Banka açıklamasında şube ve şehir de yazıyor: 'MIGROS KADIKOY ISTANBUL TR'.
   Açıklamaya göre gruplasaydık her şube ayrı bir yer olurdu.
   Bu yüzden açıklamaya uyan kategori kuralının Pattern'ini ('MIGROS')
   işyeri adı olarak kullanıyoruz. Bu, usp_CategorizeTransactions'taki
   eşleştirmenin aynısı (aynı öncelik sırası).

   OUTER APPLY: CROSS APPLY gibi çalışır ama kurala uymayan işlemleri ATMAZ,
   Pattern'i NULL bırakır. COALESCE o durumda açıklamanın kendisini yazar. */
WITH Harcamalar AS (
    SELECT COALESCE(r.Pattern, t.Description) AS Yer,
           t.Tutar
    FROM rpt.vw_Transactions t
    OUTER APPLY (
        SELECT TOP 1 cr.Pattern
        FROM core.CategoryRules cr
        WHERE cr.IsActive = 1
          AND t.Description LIKE '%' + cr.Pattern + '%'
        ORDER BY cr.Priority, LEN(cr.Pattern) DESC, cr.RuleID
    ) r
    WHERE t.IslemTuru = 'Gider'
      AND t.ParentCategoryName <> 'Konut'      -- kira ve aidat bir "yer" değil
)
SELECT TOP 10
       Yer,
       COUNT(*)                          AS IslemSayisi,
       SUM(Tutar)                        AS ToplamHarcama,
       CAST(AVG(Tutar) AS DECIMAL(18,2)) AS OrtalamaHarcama
FROM Harcamalar
GROUP BY Yer
ORDER BY ToplamHarcama DESC;
