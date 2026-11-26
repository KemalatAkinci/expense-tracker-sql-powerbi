/* =====================================================================
   02_veri.sql  —  Sahte (synthetic) veri
   01_kurulum.sql çalıştırıldıktan sonra, boş veritabanında çalıştırın.

   Ne üretir?
     - 3 hesap, 25 kategori (2 seviyeli), 40 kategori kuralı
     - 24 aylık banka + kredi kartı işlemi (Kasım 2024 – Ekim 2026)
       stg tablosuna, bankanın CSV formatında (13.11.2026 / -1234,56)
     - Bilerek bozuk satırlar (yükleme procedure'ünü test etmek için)
     - Her ay, her gider kategorisi için bütçe
     - Birkaç elle girilmiş nakit harcama
   Sonunda veriyi core'a yükler ve kategorilere ayırır.
   ===================================================================== */
USE harcama_takibi;
GO
SET NOCOUNT ON;

/* ---------------------------------------------------------------------
   1) Hesaplar
   --------------------------------------------------------------------- */
SET IDENTITY_INSERT core.Accounts ON;
INSERT INTO core.Accounts (AccountID, AccountName, AccountType, OpeningBalance) VALUES
(1, 'Garanti Vadesiz TL', 'Banka',      25000.00),
(2, 'Yapıkredi Bonus',    'KrediKarti',     0.00),
(3, 'Nakit Cüzdan',       'Nakit',       2500.00);
SET IDENTITY_INSERT core.Accounts OFF;
GO

/* ---------------------------------------------------------------------
   2) Kategoriler: 1–8 üst kategori, 9–25 alt kategori
   --------------------------------------------------------------------- */
SET IDENTITY_INSERT core.Categories ON;
INSERT INTO core.Categories (CategoryID, CategoryName, ParentCategoryID, CategoryType) VALUES
(1,  'Maaş',                    NULL, 'Gelir'),
(2,  'Konut',                   NULL, 'Gider'),
(3,  'Faturalar',               NULL, 'Gider'),
(4,  'Market & Yemek',          NULL, 'Gider'),
(5,  'Ulaşım',                  NULL, 'Gider'),
(6,  'Abonelikler',             NULL, 'Gider'),
(7,  'Yaşam',                   NULL, 'Gider'),
(8,  'Diğer',                   NULL, 'Gider'),
(9,  'Aylık Maaş',              1, 'Gelir'),
(10, 'Prim',                    1, 'Gelir'),
(11, 'Kira',                    2, 'Gider'),
(12, 'Aidat',                   2, 'Gider'),
(13, 'Elektrik',                3, 'Gider'),
(14, 'Su & Doğalgaz',           3, 'Gider'),
(15, 'İnternet & Telefon',      3, 'Gider'),
(16, 'Süpermarket',             4, 'Gider'),
(17, 'Restoran & Online Yemek', 4, 'Gider'),
(18, 'Akaryakıt',               5, 'Gider'),
(19, 'Toplu Taşıma',            5, 'Gider'),
(20, 'Taksi & Araç Bakım',      5, 'Gider'),
(21, 'Dijital Platformlar',     6, 'Gider'),
(22, 'Bulut & Yazılım',         6, 'Gider'),
(23, 'Spor & Sağlık',           7, 'Gider'),
(24, 'Alışveriş & Elektronik',  7, 'Gider'),
(25, 'Tatil & Konaklama',       7, 'Gider');
SET IDENTITY_INSERT core.Categories OFF;
GO

/* ---------------------------------------------------------------------
   3) Kategori kuralları (küçük Priority kazanır)
   --------------------------------------------------------------------- */
INSERT INTO core.CategoryRules (Pattern, CategoryID, Priority) VALUES
('MAAS ODEMESI',    9,  10),
('PRIM',            10, 20),
('KIRA',            11, 10),
('AIDAT',           12, 10),
('ENERJISA',        13, 50),
('CK BOGAZICI',     13, 50),
('ISKI',            14, 50),
('IGDAS',           14, 50),
('TURKCELL',        15, 50),
('VODAFONE',        15, 50),
('TURK TELEKOM',    15, 50),
('MIGROS',          16, 100),
('A101',            16, 100),
('BIM',             16, 150),   -- kısa kelime, başka açıklamalara da uyabilir
('SOK MARKET',      16, 100),
('CARREFOURSA',     16, 100),
('YEMEKSEPETI',     17, 100),
('GETIR',           17, 100),
('TRENDYOL YEMEK',  17, 10),    -- "TRENDYOL" kuralından önce kazanmalı
('STARBUCKS',       17, 100),
('SHELL',           18, 100),
('OPET',            18, 100),
('PETROL OFISI',    18, 100),
('ISTANBULKART',    19, 100),
('BITAKSI',         20, 100),
('HGS',             20, 100),
('NETFLIX',         21, 50),
('SPOTIFY',         21, 50),
('YOUTUBE PREMIUM', 21, 50),
('DISNEY PLUS',     21, 50),
('APPLE.COM/BILL',  22, 50),
('GOOGLE ONE',      22, 50),
('ECZANE',          23, 100),
('MACFIT',          23, 100),
('TRENDYOL',        24, 100),
('HEPSIBURADA',     24, 100),
('MEDIAMARKT',      24, 100),
('ARCELIK',         24, 100),
('PEGASUS',         25, 100),
('ETSTUR',          25, 100);
GO

/* ---------------------------------------------------------------------
   4) 24 aylık işlem -> stg (banka CSV formatında)
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS #Ay, #Sayi, #Sablon, #Islem;

-- 24 ay ve yıllara göre enflasyon çarpanı
SELECT AyBasi,
       CAST(CASE YEAR(AyBasi) WHEN 2024 THEN 1.00 WHEN 2025 THEN 1.30 ELSE 1.65 END AS DECIMAL(4,2)) AS Enf
INTO #Ay
FROM (SELECT DATEADD(MONTH, value, CAST('2024-11-01' AS DATE)) AS AyBasi
      FROM GENERATE_SERIES(0, 23)) x;

SELECT value AS N INTO #Sayi FROM GENERATE_SERIES(1, 20);

-- Değişken harcama şablonları (K = kredi kartı)
CREATE TABLE #Sablon (Hesap CHAR(1), Aciklama NVARCHAR(200),
                      MinTutar DECIMAL(18,2), MaxTutar DECIMAL(18,2),
                      AylikAdet INT, SubeEkle BIT);
INSERT INTO #Sablon VALUES
('K', 'MIGROS',             100, 1200, 10, 1),
('K', 'CARREFOURSA',        150, 1500,  3, 1),
('K', 'A101',                50,  500,  8, 1),
('K', 'BIM',                 40,  400,  8, 1),
('K', 'SOK MARKET',          40,  400,  8, 1),
('K', 'YEMEKSEPETI',        200,  700,  6, 0),
('K', 'GETIR',              100,  500,  5, 0),
('K', 'TRENDYOL YEMEK',     200,  650,  3, 0),
('K', 'STARBUCKS',           90,  250, 14, 1),
('K', 'SHELL',             1000, 2500,  2, 1),
('K', 'OPET',              1000, 2500,  1, 1),
('K', 'ISTANBULKART DOLUM', 100,  300, 12, 0),
('K', 'BITAKSI',            120,  500,  4, 0),
('K', 'HGS GECIS UCRETI',    30,  150,  6, 0),
('K', 'TRENDYOL',           150, 2000,  4, 0),
('K', 'HEPSIBURADA',        200, 2500,  2, 0),
('K', 'ECZANE',              60,  600,  3, 1),
('K', 'BERBER',             250,  500,  2, 1),   -- kuralı yok -> Diğer
('K', 'KURU TEMIZLEME',     250,  600,  1, 1);   -- kuralı yok -> Diğer

CREATE TABLE #Islem (Id INT IDENTITY, Hesap CHAR(1), Tarih DATE,
                     Aciklama NVARCHAR(500), Tutar DECIMAL(18,2));

-- Her ay tekrarlanan sabit işlemler (B = banka, K = kart)
INSERT INTO #Islem (Hesap, Tarih, Aciklama, Tutar)
SELECT v.Hesap, DATEADD(DAY, v.Gun - 1, a.AyBasi), v.Aciklama, v.Tutar
FROM #Ay a
CROSS APPLY (VALUES
    ('B', 15, 'MAAS ODEMESI - ABC TEKNOLOJI A.S.',  ROUND(85000 * a.Enf, 0)),
    ('B',  2, 'KIRA ODEMESI EFT - AHMET YILMAZ',   -ROUND(18000 * a.Enf, 0)),
    ('B',  5, 'SITE YONETIMI AIDAT',               -ROUND(1500 * a.Enf, 0)),
    ('B', 10, 'ENERJISA ELEKTRIK FATURA',
        -ROUND((CASE WHEN MONTH(a.AyBasi) IN (7,8) THEN 1300
                     WHEN MONTH(a.AyBasi) IN (12,1,2) THEN 1000 ELSE 700 END
                + ABS(CHECKSUM(NEWID())) % 200) * a.Enf, 2)),
    ('B', 12, 'IGDAS DOGALGAZ FATURA',
        -ROUND((CASE WHEN MONTH(a.AyBasi) IN (12,1,2) THEN 3800
                     WHEN MONTH(a.AyBasi) IN (11,3) THEN 2200 ELSE 450 END
                + ABS(CHECKSUM(NEWID())) % 300) * a.Enf, 2)),
    ('B', 12, 'ISKI SU FATURA',
        -ROUND((300 + ABS(CHECKSUM(NEWID())) % 200) * a.Enf, 2)),
    ('B', 20, 'TURK TELEKOM INTERNET',             -ROUND(450 * a.Enf, 2)),
    ('B', 20, 'TURKCELL FATURA',                   -ROUND(380 * a.Enf, 2)),
    ('K',  3, 'NETFLIX.COM',             -229.99),
    ('K',  7, 'SPOTIFY',                  -99.99),
    ('K',  9, 'YOUTUBE PREMIUM',          -79.99),
    ('K', 18, 'DISNEY PLUS',             -134.99),
    ('K', 22, 'APPLE.COM/BILL ICLOUD',    -39.99),
    ('K',  1, 'MACFIT UYELIK',          -1500.00)
) v(Hesap, Gun, Aciklama, Tutar);

-- Prim: Ocak ve Temmuz
INSERT INTO #Islem (Hesap, Tarih, Aciklama, Tutar)
SELECT 'B', DATEADD(DAY, 14, AyBasi), 'YILLIK PRIM ODEMESI', ROUND(60000 * Enf, 0)
FROM #Ay WHERE MONTH(AyBasi) IN (1, 7);

-- Değişken harcamalar (rastgele gün, tutar ve şube)
-- Not: NEWID() CHOOSE/CASE içinde her dalda yeniden hesaplanır ve NULL üretebilir;
-- bu yüzden şube adı tek bir metinden SUBSTRING ile seçiliyor.
INSERT INTO #Islem (Hesap, Tarih, Aciklama, Tutar)
SELECT s.Hesap,
       DATEADD(DAY, ABS(CHECKSUM(NEWID())) % DAY(EOMONTH(a.AyBasi)), a.AyBasi),
       s.Aciklama + CASE WHEN s.SubeEkle = 1
                         THEN ' ' + RTRIM(SUBSTRING('KADIKOY BESIKTASATASEHIRUSKUDAR MALTEPE ',
                                (ABS(CHECKSUM(NEWID())) % 5) * 8 + 1, 8))
                              + ' ISTANBUL TR'
                         ELSE '' END,
       -ROUND((s.MinTutar + (ABS(CHECKSUM(NEWID()))
               % CAST((s.MaxTutar - s.MinTutar) * 100 AS INT)) / 100.0) * a.Enf, 2)
FROM #Ay a
CROSS JOIN #Sablon s
JOIN #Sayi n ON n.N <= s.AylikAdet;

-- Büyük, alışılmadık harcamalar
INSERT INTO #Islem (Hesap, Tarih, Aciklama, Tutar) VALUES
('K', '2025-03-20', 'ARCELIK MAGAZASI ATASEHIR ISTANBUL TR', -42000.00),
('K', '2025-07-04', 'ETSTUR OTEL REZERVASYON',                -38500.00),
('K', '2025-07-04', 'PEGASUS HAVA YOLLARI',                    -9800.00),
('K', '2025-11-25', 'TEKNOSA TELEVIZYON KADIKOY ISTANBUL TR', -32000.00),
('K', '2026-02-14', 'MEDIAMARKT LAPTOP ATASEHIR ISTANBUL TR', -54999.00),
('K', '2026-08-09', 'PEGASUS HAVA YOLLARI',                   -13400.00),
('K', '2026-08-10', 'ETSTUR OTEL REZERVASYON',                -47250.00);

-- stg'ye banka CSV formatında yaz (tarih gg.aa.yyyy, tutar virgüllü)
INSERT INTO stg.BankTransactions_Raw (TxnDate, Description, Amount, Balance, FileName)
SELECT CONVERT(NVARCHAR(10), i.Tarih, 104),
       i.Aciklama,
       REPLACE(CONVERT(NVARCHAR(30), i.Tutar), '.', ','),
       REPLACE(CONVERT(NVARCHAR(30), CAST(h.Acilis + SUM(i.Tutar) OVER (
               PARTITION BY i.Hesap ORDER BY i.Tarih, i.Id ROWS UNBOUNDED PRECEDING)
               AS DECIMAL(18,2))), '.', ','),
       h.Dosya
FROM #Islem i
JOIN (VALUES ('B', 'banka_hesap.csv', 25000.00),
             ('K', 'kredi_karti.csv',     0.00)) h(Hesap, Dosya, Acilis)
  ON h.Hesap = i.Hesap;

-- Bilerek bozuk satırlar: yükleme bunları atlamalı
INSERT INTO stg.BankTransactions_Raw (TxnDate, Description, Amount, Balance, FileName) VALUES
('31.02.2025', 'MIGROS KADIKOY ISTANBUL TR', '-350,00',  NULL, 'kredi_karti.csv'),  -- olmayan tarih
('12.04.2025', 'A101 MALTEPE ISTANBUL TR',   'ABC',      NULL, 'kredi_karti.csv'),  -- tutar sayı değil
('',           'SHELL BESIKTAS ISTANBUL TR', '-1500,00', NULL, 'kredi_karti.csv'),  -- tarih boş
('05.06.2025', '   getir    siparis   ',     '-420,50',  NULL, 'kredi_karti.csv');  -- dağınık açıklama (geçerli)

-- Aynı satırın kopyası: yalnızca bir kez yüklenmeli
INSERT INTO stg.BankTransactions_Raw (TxnDate, Description, Amount, Balance, FileName)
SELECT TOP 1 TxnDate, Description, Amount, Balance, FileName
FROM stg.BankTransactions_Raw WHERE FileName = 'banka_hesap.csv';
GO

/* ---------------------------------------------------------------------
   5) Bütçeler: her ay, her gider kategorisi (24 x 16 = 384 satır)
   --------------------------------------------------------------------- */
INSERT INTO core.Budgets (BudgetYear, BudgetMonth, CategoryID, Amount)
SELECT YEAR(a.AyBasi),
       MONTH(a.AyBasi),
       b.CategoryID,
       ROUND(b.Tutar * CASE WHEN b.Enflasyon = 1
                            THEN CASE YEAR(a.AyBasi) WHEN 2024 THEN 1.00
                                                     WHEN 2025 THEN 1.30 ELSE 1.65 END
                            ELSE 1 END, 0)
FROM (SELECT DATEADD(MONTH, value, CAST('2024-11-01' AS DATE)) AS AyBasi
      FROM GENERATE_SERIES(0, 23)) a
CROSS JOIN (VALUES
    (11, 18000, 1),   -- Kira
    (12,  1500, 1),   -- Aidat
    (13,  1000, 1),   -- Elektrik
    (14,  2500, 1),   -- Su & Doğalgaz (kışın aşılır)
    (15,   900, 1),   -- İnternet & Telefon
    (16, 14000, 1),   -- Süpermarket
    (17,  7000, 1),   -- Restoran & Online Yemek
    (18,  5500, 1),   -- Akaryakıt
    (19,  2500, 1),   -- Toplu Taşıma
    (20,  2000, 1),   -- Taksi & Araç
    (21,   600, 0),   -- Dijital Platformlar (sabit fiyat)
    (22,    50, 0),   -- Bulut & Yazılım
    (23,  2500, 1),   -- Spor & Sağlık
    (24,  6000, 1),   -- Alışveriş & Elektronik
    (25,  3000, 1),   -- Tatil & Konaklama
    (8,   2000, 1)    -- Diğer
) b(CategoryID, Tutar, Enflasyon);
GO

/* ---------------------------------------------------------------------
   6) stg -> core yükleme, nakit girişleri ve kategorileme
   --------------------------------------------------------------------- */
EXEC core.usp_LoadBankFile N'banka_hesap.csv', 1, @DosyaOku = 0;
EXEC core.usp_LoadBankFile N'kredi_karti.csv', 2, @DosyaOku = 0;

-- Aynı veriyi tekrar yüklemek 0 satır eklemeli (test)
EXEC core.usp_LoadBankFile N'kredi_karti.csv', 2, @DosyaOku = 0;

-- Elle girilen nakit harcamalar
EXEC core.usp_AddTransaction @AccountID = 3, @Description = N'Pazar',   @Amount = -340.50, @TxnDate = '2026-10-10';
EXEC core.usp_AddTransaction @AccountID = 3, @Description = N'Simitçi', @Amount = -25.00,  @TxnDate = '2026-10-20';
EXEC core.usp_AddTransaction @AccountID = 3, @Description = N'Şok Market Üsküdar', @Amount = -185.75, @TxnDate = '2026-10-22';

EXEC core.usp_CategorizeTransactions;
GO

-- Kontrol
SELECT a.AccountName, COUNT(*) AS IslemSayisi
FROM core.Transactions t
JOIN core.Accounts a ON a.AccountID = t.AccountID
GROUP BY a.AccountName;

SELECT * FROM core.LoadLog;
