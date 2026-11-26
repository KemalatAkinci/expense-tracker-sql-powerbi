/* =====================================================================
   Rapor 10: Alışılmadık büyük harcamalar
   Ne gösteriyor : Kendi kategorisinin normalinden çok büyük olan işlemler
   T-SQL konuları: AVG / STDEV / COUNT OVER (PARTITION BY), WINDOW tanımı,
                   z-skor, NULLIF
   ===================================================================== */
USE harcama_takibi;
GO

/* "Büyük" göreceli bir kavram: 2.000 TL market alışverişi büyüktür,
   2.000 TL'lik kira küçüktür. Bu yüzden her işlemi KENDİ kategorisiyle
   karşılaştırıyoruz.

   - AVG(Tutar)   OVER w : kategorinin ortalama harcaması
   - STDEV(Tutar) OVER w : standart sapma, yani harcamaların ortalamadan
                           tipik olarak ne kadar uzaklaştığı
   - Z-skor = (Tutar - ortalama) / sapma
     "Bu harcama ortalamadan kaç sapma uzakta?" 3'ten büyükse çok nadir.

   Kural:
   1) Kategoride en az 10 işlem varsa: ortalama + 3 sapmadan büyükse alışılmadık.
   2) 10'dan az işlemi olan kategoriler (Tatil gibi) zaten nadir harcamalardır;
      istatistik için yeterli veri yok, hepsini listeye alıyoruz. */
WITH Istatistik AS (
    SELECT TxnDate,
           Description,
           CategoryName,
           Tutar,
           AVG(Tutar)   OVER w AS KategoriOrtalama,
           STDEV(Tutar) OVER w AS KategoriSapma,
           COUNT(*)     OVER w AS KategoriIslemSayisi
    FROM rpt.vw_Transactions
    WHERE IslemTuru = 'Gider'
    WINDOW w AS (PARTITION BY CategoryName)
)
SELECT TxnDate,
       Description,
       CategoryName,
       Tutar,
       CAST(KategoriOrtalama AS DECIMAL(18,2))          AS KategoriOrtalama,
       CAST(Tutar / KategoriOrtalama AS DECIMAL(10,1))  AS OrtalamaninKati,
       CAST((Tutar - KategoriOrtalama)
            / NULLIF(KategoriSapma, 0) AS DECIMAL(10,1)) AS ZSkor,
       CASE WHEN KategoriIslemSayisi < 10 THEN 'Nadir kategori'
            ELSE 'Ortalamanın çok üstünde'
       END AS Neden
FROM Istatistik
WHERE (KategoriIslemSayisi >= 10 AND Tutar > KategoriOrtalama + 3 * KategoriSapma)
   OR  KategoriIslemSayisi < 10
ORDER BY Tutar DESC;
