/* =====================================================================
   Rapor 8: Her kategorinin en büyük 3 harcaması
   Ne gösteriyor : Her kategoride en çok para giden 3 işlem
   T-SQL konuları: ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...),
                   CTE ile window function sonucunu filtreleme
   ===================================================================== */
USE harcama_takibi;
GO

/* ROW_NUMBER: Her kategori (PARTITION BY) içinde işlemleri tutara göre
   büyükten küçüğe sıralayıp 1, 2, 3, ... numarası verir.

   Neden CTE? Window function'lar WHERE'de kullanılamaz
   (WHERE, numaralar verilmeden önce çalışır). Önce CTE'de numaralayıp
   sonra dışarıda "Sira <= 3" diye filtreliyoruz.

   ROW_NUMBER / RANK / DENSE_RANK farkı (eşit tutarlarda):
     ROW_NUMBER -> 1, 2, 3   (eşitlik olsa da her satır farklı numara alır)
     RANK       -> 1, 1, 3   (eşitler aynı numara, sonraki numara atlanır)
     DENSE_RANK -> 1, 1, 2   (eşitler aynı numara, atlama yok)
   Abonelikler her ay aynı tutarda olduğu için RANK kullansaydık
   Netflix kategorisinden 24 satır gelirdi. ROW_NUMBER tam 3 satır verir;
   eşitlikte en yeni tarihli işlem önce gelir. */
WITH Sirali AS (
    SELECT CategoryName,
           TxnDate,
           Description,
           AccountName,
           Tutar,
           ROW_NUMBER() OVER (PARTITION BY CategoryName
                              ORDER BY Tutar DESC, TxnDate DESC) AS Sira
    FROM rpt.vw_Transactions
    WHERE IslemTuru = 'Gider'
)
SELECT CategoryName,
       Sira,
       TxnDate,
       Description,
       AccountName,
       Tutar
FROM Sirali
WHERE Sira <= 3
ORDER BY CategoryName, Sira;
