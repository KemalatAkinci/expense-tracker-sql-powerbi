/* =====================================================================
   Rapor 14: Nakit ve kart harcaması karşılaştırması
   Ne gösteriyor : Harcamalarım hangi ödeme yoluyla yapılıyor
                   (nakit, kredi kartı, banka hesabı) ve bu ay ay nasıl değişiyor?
   T-SQL konuları: GROUP BY + CASE ile etiket, SUM(SUM()) OVER (),
                   koşullu toplama ile aylık döküm, NULLIF
   ===================================================================== */
USE harcama_takibi;
GO

/* Ödeme yolunu hesabın türü belirliyor (core.Accounts.AccountType):
   - Nakit      : cüzdandan, elle girilen harcamalar
   - KrediKarti : kartla yapılan alışverişler
   - Banka      : hesaptan çıkan havale / EFT / otomatik ödemeler
                  (kira, aidat, faturalar)
   Not: Sahte veride nakit işlemler sadece usp_AddTransaction ile denediğin
   birkaç kayıttan oluşuyor; gerçek veride bu oran anlamlı olacak. */

-- 1) Genel karşılaştırma
SELECT CASE AccountType
            WHEN 'Nakit'      THEN 'Nakit'
            WHEN 'KrediKarti' THEN 'Kredi kartı'
            ELSE 'Banka (havale / fatura)'
       END                                  AS OdemeYolu,
       COUNT(*)                             AS IslemSayisi,
       SUM(Tutar)                           AS ToplamHarcama,
       CAST(AVG(Tutar) AS DECIMAL(18,2))    AS OrtalamaIslem,
       MAX(Tutar)                           AS EnBuyukIslem,
       CAST(SUM(Tutar) * 100.0
            / SUM(SUM(Tutar)) OVER () AS DECIMAL(5,1)) AS ToplamdakiPay
FROM rpt.vw_Transactions
WHERE IslemTuru = 'Gider'
GROUP BY AccountType
ORDER BY ToplamHarcama DESC;

-- 2) Aylık döküm: her ay hangi yoldan ne kadar harcandı?
SELECT YEAR(TxnDate)  AS Yil,
       MONTH(TxnDate) AS Ay,
       SUM(CASE WHEN AccountType = 'Nakit'      THEN Tutar ELSE 0 END) AS Nakit,
       SUM(CASE WHEN AccountType = 'KrediKarti' THEN Tutar ELSE 0 END) AS KrediKarti,
       SUM(CASE WHEN AccountType = 'Banka'      THEN Tutar ELSE 0 END) AS Banka,
       SUM(Tutar) AS Toplam,
       CAST(SUM(CASE WHEN AccountType = 'KrediKarti' THEN Tutar ELSE 0 END) * 100.0
            / NULLIF(SUM(Tutar), 0) AS DECIMAL(5,1)) AS KartPayi,
       CAST(SUM(CASE WHEN AccountType = 'Nakit' THEN Tutar ELSE 0 END) * 100.0
            / NULLIF(SUM(Tutar), 0) AS DECIMAL(5,1)) AS NakitPayi
FROM rpt.vw_Transactions
WHERE IslemTuru = 'Gider'
GROUP BY YEAR(TxnDate), MONTH(TxnDate)
ORDER BY Yil, Ay;

-- 3) Hangi kategoride hangi ödeme yolu kullanılıyor?
SELECT ParentCategoryName,
       SUM(CASE WHEN AccountType = 'Nakit'      THEN Tutar ELSE 0 END) AS Nakit,
       SUM(CASE WHEN AccountType = 'KrediKarti' THEN Tutar ELSE 0 END) AS KrediKarti,
       SUM(CASE WHEN AccountType = 'Banka'      THEN Tutar ELSE 0 END) AS Banka
FROM rpt.vw_Transactions
WHERE IslemTuru = 'Gider'
GROUP BY ParentCategoryName
ORDER BY ParentCategoryName;
