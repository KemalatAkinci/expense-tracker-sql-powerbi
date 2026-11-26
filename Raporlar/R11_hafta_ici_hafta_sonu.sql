/* =====================================================================
   Rapor 11: Hafta içi ve hafta sonu harcama karşılaştırması
   Ne gösteriyor : Hafta sonları daha mı çok harcıyorum?
   T-SQL konuları: Tarih tablosu (vw_Date) ile JOIN, birden fazla CTE,
                   günlük ortalama, SUM() OVER ()
   ===================================================================== */
USE harcama_takibi;
GO

/* Dikkat: Toplamları doğrudan karşılaştırmak yanıltır. Haftada 5 gün
   hafta içi, 2 gün hafta sonu var; hafta içi toplamı her zaman büyük çıkar.
   Doğru karşılaştırma GÜNLÜK ORTALAMA: toplam harcama / o türden gün sayısı.
   Gün sayısını vw_Date'ten alıyoruz; harcama olmayan günler de sayılmalı.

   Kira, aidat, faturalar ve abonelikler belli bir günde otomatik çıkar,
   hangi gün olduğu benim seçimim değil; bu yüzden dışarıda bırakıldı. */

-- 1) Hafta içi / hafta sonu
WITH Aralik AS (
    SELECT MIN(TxnDate) AS Ilk, MAX(TxnDate) AS Son
    FROM core.Transactions
),
GunSayilari AS (
    SELECT d.HaftaSonuMu, COUNT(*) AS GunSayisi
    FROM rpt.vw_Date d
    CROSS JOIN Aralik a
    WHERE d.Tarih BETWEEN a.Ilk AND a.Son
    GROUP BY d.HaftaSonuMu
),
Harcama AS (
    SELECT d.HaftaSonuMu,
           COUNT(*)     AS IslemSayisi,
           SUM(t.Tutar) AS ToplamHarcama
    FROM rpt.vw_Transactions t
    JOIN rpt.vw_Date d ON d.Tarih = t.TxnDate
    WHERE t.IslemTuru = 'Gider'
      AND t.ParentCategoryName NOT IN ('Konut', 'Faturalar', 'Abonelikler')
    GROUP BY d.HaftaSonuMu
)
SELECT CASE h.HaftaSonuMu WHEN 1 THEN 'Hafta sonu' ELSE 'Hafta içi' END AS GunTuru,
       g.GunSayisi,
       h.IslemSayisi,
       h.ToplamHarcama,
       CAST(h.ToplamHarcama / g.GunSayisi  AS DECIMAL(18,2)) AS GunlukOrtalama,
       CAST(h.ToplamHarcama / h.IslemSayisi AS DECIMAL(18,2)) AS IslemBasiOrtalama,
       CAST(h.ToplamHarcama * 100.0
            / SUM(h.ToplamHarcama) OVER () AS DECIMAL(5,1))    AS ToplamdakiPay
FROM Harcama h
JOIN GunSayilari g ON g.HaftaSonuMu = h.HaftaSonuMu
ORDER BY h.HaftaSonuMu;

-- 2) Aynı karşılaştırma gün gün (Pazartesi ... Pazar)
WITH Aralik AS (
    SELECT MIN(TxnDate) AS Ilk, MAX(TxnDate) AS Son
    FROM core.Transactions
),
GunSayilari AS (
    SELECT d.HaftaninGunu, d.GunAdi, COUNT(*) AS GunSayisi
    FROM rpt.vw_Date d
    CROSS JOIN Aralik a
    WHERE d.Tarih BETWEEN a.Ilk AND a.Son
    GROUP BY d.HaftaninGunu, d.GunAdi
),
Harcama AS (
    SELECT d.HaftaninGunu, SUM(t.Tutar) AS ToplamHarcama
    FROM rpt.vw_Transactions t
    JOIN rpt.vw_Date d ON d.Tarih = t.TxnDate
    WHERE t.IslemTuru = 'Gider'
      AND t.ParentCategoryName NOT IN ('Konut', 'Faturalar', 'Abonelikler')
    GROUP BY d.HaftaninGunu
)
SELECT g.GunAdi,
       g.GunSayisi,
       COALESCE(h.ToplamHarcama, 0) AS ToplamHarcama,
       CAST(COALESCE(h.ToplamHarcama, 0) / g.GunSayisi AS DECIMAL(18,2)) AS GunlukOrtalama
FROM GunSayilari g
LEFT JOIN Harcama h ON h.HaftaninGunu = g.HaftaninGunu
ORDER BY g.HaftaninGunu;
