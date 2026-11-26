/* =====================================================================
   Rapor 12: Kategori x ay tablosu
   Ne gösteriyor : Satırlarda kategoriler, sütunlarda seçilen yılın ayları;
                   hücrelerde o ay o kategoriye harcanan tutar
   T-SQL konuları: PIVOT, ISNULL, SUM() OVER (PARTITION BY),
                   vw_Date ile Türkçe ay adları
   ===================================================================== */
USE harcama_takibi;
GO

DECLARE @Yil INT = 2025;      -- başka yıl için sadece bunu değiştir

WITH Kaynak AS (
    -- PIVOT'a sadece gerekli kolonları veriyoruz; fazladan bir kolon
    -- (örneğin TransactionID) gruplamaya katılıp tabloyu dağıtırdı.
    SELECT t.CategoryName,
           d.AyAdi,
           t.Tutar,
           SUM(t.Tutar) OVER (PARTITION BY t.CategoryName) AS YillikToplam
    FROM rpt.vw_Transactions t
    JOIN rpt.vw_Date d ON d.Tarih = t.TxnDate
    WHERE t.IslemTuru = 'Gider'
      AND d.Yil = @Yil
)
SELECT CategoryName,
       ISNULL([Ocak], 0)    AS Ocak,
       ISNULL([Şubat], 0)   AS Şubat,
       ISNULL([Mart], 0)    AS Mart,
       ISNULL([Nisan], 0)   AS Nisan,
       ISNULL([Mayıs], 0)   AS Mayıs,
       ISNULL([Haziran], 0) AS Haziran,
       ISNULL([Temmuz], 0)  AS Temmuz,
       ISNULL([Ağustos], 0) AS Ağustos,
       ISNULL([Eylül], 0)   AS Eylül,
       ISNULL([Ekim], 0)    AS Ekim,
       ISNULL([Kasım], 0)   AS Kasım,
       ISNULL([Aralık], 0)  AS Aralık,
       YillikToplam
FROM Kaynak
PIVOT (
    SUM(Tutar)
    FOR AyAdi IN ([Ocak], [Şubat], [Mart], [Nisan], [Mayıs], [Haziran],
                  [Temmuz], [Ağustos], [Eylül], [Ekim], [Kasım], [Aralık])
) AS p
ORDER BY YillikToplam DESC;