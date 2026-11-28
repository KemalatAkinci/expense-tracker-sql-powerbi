/* =====================================================================
   01_kurulum.sql  -  Veritabanı kurulumu
   Şemalar, tablolar, kısıtlar, index'ler, fonksiyonlar, view'lar,
   stored procedure'ler ve audit trigger.
   (SSMS > Generate Scripts ile üretilmiştir.)
   Sonra: 02_veri.sql
   ===================================================================== */
CREATE DATABASE harcama_takibi COLLATE Turkish_CI_AS;
GO

USE [harcama_takibi]
GO
/****** Object:  Schema [core]    Script Date: 26.11.2026 19:52:15 ******/
CREATE SCHEMA [core]
GO
/****** Object:  Schema [rpt]    Script Date: 26.11.2026 19:52:15 ******/
CREATE SCHEMA [rpt]
GO
/****** Object:  Schema [stg]    Script Date: 26.11.2026 19:52:15 ******/
CREATE SCHEMA [stg]
GO
/****** Object:  UserDefinedFunction [core].[fn_CleanDescription]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE FUNCTION [core].[fn_CleanDescription]
(
    @Text NVARCHAR(500)
)
RETURNS NVARCHAR(500)

AS
BEGIN
    DECLARE @s NVARCHAR(500) = @Text;

        IF @s IS NULL
            RETURN NULL;

        SET @s = REPLACE(@s, CHAR(9),  N' ');   -- Tab
        SET @s = REPLACE(@s, CHAR(10), N' ');   -- Satır sonu (LF)
        SET @s = REPLACE(@s, CHAR(13), N' ');   -- Satır başı (CR)

        WHILE CHARINDEX(N'  ', @s) > 0
            SET @s = REPLACE(@s, N'  ', N' ');

        SET @s = UPPER(TRIM(@s));

        SET @s = TRANSLATE(@s COLLATE Latin1_General_BIN, N'İŞĞÜÖÇ', N'ISGUOC');

    RETURN @s;
END;
GO
/****** Object:  Table [core].[Categories]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [core].[Categories](
	[CategoryID] [int] IDENTITY(1,1) NOT NULL,
	[CategoryName] [nvarchar](100) NOT NULL,
	[ParentCategoryID] [int] NULL,
	[CategoryType] [nvarchar](10) NULL,
PRIMARY KEY CLUSTERED 
(
	[CategoryID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_Categories_Name_Parent] UNIQUE NONCLUSTERED 
(
	[CategoryName] ASC,
	[ParentCategoryID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  UserDefinedFunction [core].[fn_CategoryTree]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE   FUNCTION [core].[fn_CategoryTree]
(
    @KategoriID INT
)
RETURNS TABLE
AS
RETURN
WITH Agac AS (
    SELECT CategoryID,
           CategoryName,
           ParentCategoryID,
           0 AS Seviye,
           CAST(CategoryName AS NVARCHAR(500)) AS Yol
    FROM core.Categories
    WHERE CategoryID = @KategoriID

    UNION ALL

    SELECT c.CategoryID,
           c.CategoryName,
           c.ParentCategoryID,
           a.Seviye + 1,
           CAST(a.Yol + ' > ' + c.CategoryName AS NVARCHAR(500))
    FROM core.Categories c
    JOIN Agac a ON c.ParentCategoryID = a.CategoryID
)
SELECT CategoryID, CategoryName, ParentCategoryID, Seviye, Yol
FROM Agac;
GO
/****** Object:  Table [core].[Accounts]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [core].[Accounts](
	[AccountID] [int] IDENTITY(1,1) NOT NULL,
	[AccountName] [nvarchar](100) NOT NULL,
	[AccountType] [nvarchar](20) NULL,
	[OpeningBalance] [decimal](18, 2) NULL,
	[CreatedAt] [datetime] NULL,
PRIMARY KEY CLUSTERED 
(
	[AccountID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[AccountName] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [core].[Transactions]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [core].[Transactions](
	[TransactionID] [bigint] IDENTITY(1,1) NOT NULL,
	[AccountID] [int] NOT NULL,
	[Txndate] [date] NOT NULL,
	[Description] [nvarchar](200) NOT NULL,
	[Amount] [decimal](13, 2) NULL,
	[CategoryID] [int] NULL,
	[Source] [nvarchar](10) NULL,
	[LoadID] [int] NULL,
	[CreatedAt] [datetime] NULL,
 CONSTRAINT [PK_Transactions] PRIMARY KEY NONCLUSTERED 
(
	[TransactionID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_Transactions_Unique] UNIQUE NONCLUSTERED 
(
	[AccountID] ASC,
	[Txndate] ASC,
	[Amount] ASC,
	[Description] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Index [CIX_Transactions_TxnDate]    Script Date: 26.11.2026 19:52:15 ******/
CREATE CLUSTERED INDEX [CIX_Transactions_TxnDate] ON [core].[Transactions]
(
	[Txndate] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  View [rpt].[vw_Transactions]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE   VIEW [rpt].[vw_Transactions]
AS
SELECT t.TransactionID,
       t.TxnDate,
       t.AccountID,
       a.AccountName,
       a.AccountType,
       t.Description,
       t.Amount,
       ABS(t.Amount) AS Tutar,
       CASE WHEN t.Amount > 0 THEN 'Gelir' ELSE 'Gider' END AS IslemTuru,
       t.CategoryID,
       COALESCE(c.CategoryName, 'Kategorisiz') AS CategoryName,
       COALESCE(p.CategoryName, c.CategoryName, 'Kategorisiz') AS ParentCategoryName,
       t.Source
FROM core.Transactions t
JOIN core.Accounts a        ON a.AccountID  = t.AccountID
LEFT JOIN core.Categories c ON c.CategoryID = t.CategoryID
LEFT JOIN core.Categories p ON p.CategoryID = c.ParentCategoryID;
GO
/****** Object:  View [rpt].[vw_Date]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE VIEW [rpt].[vw_Date]
AS
-- 1. kat: İşlemlerin ilk yılının 1 Ocak'ı ile son yılının 31 Aralık'ı (tek satır)
WITH Aralik AS (
    SELECT DATEFROMPARTS(YEAR(MIN(TxnDate)), 1, 1)   AS Baslangic,
           DATEFROMPARTS(YEAR(MAX(TxnDate)), 12, 31) AS Bitis
    FROM core.Transactions
),

-- 2. kat: Aradaki her gün için bir satır (tek kolon: Tarih)
Gunler AS (
    SELECT DATEADD(DAY, s.value, a.Baslangic) AS Tarih
    FROM Aralik a
    CROSS APPLY GENERATE_SERIES(0, DATEDIFF(DAY, a.Baslangic, a.Bitis)) s
)

-- 3. kat: Her güne bilgi kolonlarını ekle
SELECT Tarih,
       YEAR(Tarih)                AS Yil,          -- 2025
       DATEPART(QUARTER, Tarih)   AS Ceyrek,       -- 1
       MONTH(Tarih)               AS Ay,           -- 3
       CHOOSE(MONTH(Tarih), 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
              'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık') AS AyAdi,   -- Mart
       FORMAT(Tarih, 'yyyy-MM')   AS YilAy,        -- '2025-03' (grafik etiketi)
       DATETRUNC(MONTH, Tarih)    AS AyBasi,       -- 2025-03-01 (aylık eşleştirme)
       DAY(Tarih)                 AS Gun,          -- 17
       DATEDIFF(DAY, '19000101', Tarih) % 7 + 1 AS HaftaninGunu,    -- 1=Pzt ... 7=Paz
       CHOOSE(DATEDIFF(DAY, '19000101', Tarih) % 7 + 1,
              'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar') AS GunAdi,
       CASE WHEN DATEDIFF(DAY, '19000101', Tarih) % 7 >= 5 THEN 1 ELSE 0 END AS HaftaSonuMu
FROM Gunler;
GO
/****** Object:  Table [core].[Budgets]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [core].[Budgets](
	[BudgetID] [int] IDENTITY(1,1) NOT NULL,
	[BudgetYear] [int] NULL,
	[BudgetMonth] [tinyint] NULL,
	[CategoryID] [int] NULL,
	[Amount] [decimal](13, 2) NULL,
PRIMARY KEY CLUSTERED 
(
	[BudgetID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_Budget_Unique] UNIQUE NONCLUSTERED 
(
	[BudgetYear] ASC,
	[BudgetMonth] ASC,
	[CategoryID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  View [rpt].[vw_BudgetVsActual]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE   VIEW [rpt].[vw_BudgetVsActual]
AS
-- 1. kat: Bütçe (her ay, her kategori)
WITH Butce AS (
    SELECT BudgetYear  AS Yil,
           BudgetMonth AS Ay,
           CategoryID,
           Amount      AS Butce
    FROM core.Budgets
),

-- 2. kat: Gerçekleşen harcama (her ay, her kategori)
Gerceklesen AS (
    SELECT YEAR(TxnDate)  AS Yil,
           MONTH(TxnDate) AS Ay,
           CategoryID,
           SUM(-Amount)   AS Harcanan
    FROM core.Transactions
    WHERE Amount < 0
      AND CategoryID IS NOT NULL
    GROUP BY YEAR(TxnDate), MONTH(TxnDate), CategoryID
),

-- 3. kat: İkisini birleştir, hiçbir satırı kaybetme
Birlesik AS (
    SELECT COALESCE(b.Yil, g.Yil)               AS Yil,
           COALESCE(b.Ay, g.Ay)                 AS Ay,
           COALESCE(b.CategoryID, g.CategoryID) AS CategoryID,
           b.Butce,
           COALESCE(g.Harcanan, 0)              AS Harcanan
    FROM Butce b
    FULL OUTER JOIN Gerceklesen g
      ON  g.Yil        = b.Yil
      AND g.Ay         = b.Ay
      AND g.CategoryID = b.CategoryID
)

-- 4. kat: Adlar, fark, yüzde, durum
SELECT x.Yil,
       x.Ay,
       DATEFROMPARTS(x.Yil, x.Ay, 1) AS AyBasi,
       x.CategoryID,
       c.CategoryName,
       COALESCE(p.CategoryName, c.CategoryName) AS ParentCategoryName,
       x.Butce,
       x.Harcanan,
       x.Butce - x.Harcanan AS Fark,
       CAST(x.Harcanan * 100.0 / x.Butce AS DECIMAL(10,1)) AS KullanimYuzdesi,
       CASE WHEN x.Butce IS NULL      THEN 'Bütçe yok'
            WHEN x.Harcanan > x.Butce THEN 'Aştı'
            ELSE 'Bütçe içinde'
       END AS Durum
FROM Birlesik x
JOIN core.Categories c      ON c.CategoryID = x.CategoryID
LEFT JOIN core.Categories p ON p.CategoryID = c.ParentCategoryID;
GO
/****** Object:  Table [core].[CategoryRules]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [core].[CategoryRules](
	[RuleID] [int] IDENTITY(1,1) NOT NULL,
	[Pattern] [nvarchar](100) NOT NULL,
	[CategoryID] [int] NOT NULL,
	[Priority] [int] NULL,
	[IsActive] [bit] NULL,
PRIMARY KEY CLUSTERED 
(
	[RuleID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[Pattern] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [core].[Loadlog]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [core].[Loadlog](
	[LoadID] [int] IDENTITY(1,1) NOT NULL,
	[FileName] [nvarchar](260) NOT NULL,
	[AccountID] [int] NOT NULL,
	[LoadedAt] [datetime] NULL,
	[RowsLoaded] [int] NULL,
	[RowsSkipped] [int] NULL,
	[Status] [nvarchar](10) NULL,
PRIMARY KEY CLUSTERED 
(
	[LoadID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [core].[TransactionAudit]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [core].[TransactionAudit](
	[AuditID] [int] IDENTITY(1,1) NOT NULL,
	[TransactionID] [bigint] NOT NULL,
	[OldAmount] [decimal](13, 2) NULL,
	[OldCategoryID] [int] NULL,
	[ActionType] [nvarchar](10) NULL,
	[ChangeAt] [datetime] NULL,
PRIMARY KEY CLUSTERED 
(
	[AuditID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [stg].[BankTransactions_Raw]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [stg].[BankTransactions_Raw](
	[TxnDate] [nvarchar](50) NULL,
	[Description] [nvarchar](200) NULL,
	[Amount] [nvarchar](50) NULL,
	[Balance] [nvarchar](50) NULL,
	[FileName] [nvarchar](260) NULL
) ON [PRIMARY]
GO
/****** Object:  Index [IX_Transactions_CategoryID]    Script Date: 26.11.2026 19:52:15 ******/
CREATE NONCLUSTERED INDEX [IX_Transactions_CategoryID] ON [core].[Transactions]
(
	[CategoryID] ASC
)
INCLUDE([Amount]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [core].[Accounts] ADD  DEFAULT ((0)) FOR [OpeningBalance]
GO
ALTER TABLE [core].[Accounts] ADD  DEFAULT (getdate()) FOR [CreatedAt]
GO
ALTER TABLE [core].[CategoryRules] ADD  DEFAULT ((100)) FOR [Priority]
GO
ALTER TABLE [core].[CategoryRules] ADD  DEFAULT ((1)) FOR [IsActive]
GO
ALTER TABLE [core].[Loadlog] ADD  DEFAULT (getdate()) FOR [LoadedAt]
GO
ALTER TABLE [core].[Loadlog] ADD  DEFAULT ((0)) FOR [RowsLoaded]
GO
ALTER TABLE [core].[Loadlog] ADD  DEFAULT ((0)) FOR [RowsSkipped]
GO
ALTER TABLE [core].[TransactionAudit] ADD  DEFAULT (getdate()) FOR [ChangeAt]
GO
ALTER TABLE [core].[Transactions] ADD  DEFAULT ('CSV') FOR [Source]
GO
ALTER TABLE [core].[Transactions] ADD  DEFAULT (getdate()) FOR [CreatedAt]
GO
ALTER TABLE [core].[Budgets]  WITH CHECK ADD FOREIGN KEY([CategoryID])
REFERENCES [core].[Categories] ([CategoryID])
GO
ALTER TABLE [core].[Categories]  WITH CHECK ADD FOREIGN KEY([ParentCategoryID])
REFERENCES [core].[Categories] ([CategoryID])
GO
ALTER TABLE [core].[CategoryRules]  WITH CHECK ADD FOREIGN KEY([CategoryID])
REFERENCES [core].[Categories] ([CategoryID])
GO
ALTER TABLE [core].[Loadlog]  WITH CHECK ADD FOREIGN KEY([AccountID])
REFERENCES [core].[Accounts] ([AccountID])
GO
ALTER TABLE [core].[Transactions]  WITH CHECK ADD FOREIGN KEY([AccountID])
REFERENCES [core].[Accounts] ([AccountID])
GO
ALTER TABLE [core].[Transactions]  WITH CHECK ADD FOREIGN KEY([CategoryID])
REFERENCES [core].[Categories] ([CategoryID])
GO
ALTER TABLE [core].[Transactions]  WITH CHECK ADD FOREIGN KEY([LoadID])
REFERENCES [core].[Loadlog] ([LoadID])
GO
ALTER TABLE [core].[Accounts]  WITH CHECK ADD CHECK  (([AccountType]='Nakit' OR [AccountType]='KrediKarti' OR [AccountType]='Banka'))
GO
ALTER TABLE [core].[Budgets]  WITH CHECK ADD CHECK  (([Amount]>(0)))
GO
ALTER TABLE [core].[Budgets]  WITH CHECK ADD CHECK  (([BudgetMonth]>=(1) AND [BudgetMonth]<=(12)))
GO
ALTER TABLE [core].[Budgets]  WITH CHECK ADD CHECK  (([BudgetYear]>=(2020) AND [BudgetYear]<=(2100)))
GO
ALTER TABLE [core].[Categories]  WITH CHECK ADD CHECK  (([CategoryType]='Gider' OR [CategoryType]='Gelir'))
GO
ALTER TABLE [core].[CategoryRules]  WITH CHECK ADD CHECK  (([Priority]>(0)))
GO
ALTER TABLE [core].[Loadlog]  WITH CHECK ADD CHECK  (([RowsLoaded]>=(0)))
GO
ALTER TABLE [core].[Loadlog]  WITH CHECK ADD CHECK  (([RowsSkipped]>=(0)))
GO
ALTER TABLE [core].[Loadlog]  WITH CHECK ADD CHECK  (([Status]='Hatali' OR [Status]='Basarili'))
GO
ALTER TABLE [core].[TransactionAudit]  WITH CHECK ADD CHECK  (([ActionType]='DELETE' OR [ActionType]='UPDATE'))
GO
ALTER TABLE [core].[Transactions]  WITH CHECK ADD  CONSTRAINT [CK_Transactions_Amount] CHECK  (([Amount]<>(0)))
GO
ALTER TABLE [core].[Transactions] CHECK CONSTRAINT [CK_Transactions_Amount]
GO
ALTER TABLE [core].[Transactions]  WITH CHECK ADD  CONSTRAINT [CK_Transactions_Source] CHECK  (([Source]=N'Manuel' OR [Source]=N'CSV'))
GO
ALTER TABLE [core].[Transactions] CHECK CONSTRAINT [CK_Transactions_Source]
GO
/****** Object:  StoredProcedure [core].[usp_AddTransaction]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE   PROCEDURE [core].[usp_AddTransaction]
    @AccountID   INT,
    @Description NVARCHAR(500),
    @Amount      DECIMAL(18,2),
    @TxnDate     DATE = NULL,
    @CategoryID  INT  = NULL
AS
BEGIN
    SET NOCOUNT ON;

        IF NOT EXISTS (SELECT 1 FROM core.Accounts
                       WHERE AccountID = @AccountID
                         AND AccountType = N'Nakit')
        THROW 50001, N'Bu hesap yok ya da nakit hesabı değil.', 1;


        IF @Amount IS NULL OR @Amount = 0
            THROW 50002, N'Tutar boş veya 0 olamaz.', 1;

        SET @TxnDate     = ISNULL(@TxnDate, CAST(GETDATE() AS DATE));
        SET @Description = core.fn_CleanDescription(@Description);

        IF @Description IS NULL OR @Description = N''
            THROW 50003, N'Açıklama boş olamaz.', 1;


        IF EXISTS (SELECT 1 FROM core.Transactions
               WHERE AccountID   = @AccountID
                 AND TxnDate     = @TxnDate
                 AND Amount      = @Amount
                 AND Description = @Description)
            THROW 50004, N'Bu işlem zaten kayıtlı.', 1;


        INSERT INTO core.Transactions
            (AccountID, TxnDate, Description, Amount, CategoryID, Source, LoadID)
        VALUES
            (@AccountID, @TxnDate, @Description, @Amount, @CategoryID, N'Manuel', NULL);

        SELECT SCOPE_IDENTITY() AS YeniTransactionID;
END;
GO
/****** Object:  StoredProcedure [core].[usp_CategorizeTransactions]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE PROCEDURE [core].[usp_CategorizeTransactions]
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @DigerID        INT;
    DECLARE @KuralIleAtanan INT = 0;
    DECLARE @DigereAtanan   INT = 0;

    -- Adım 2: "Diğer" kategorisini isimle bul
    SELECT @DigerID = CategoryID
    FROM core.Categories
    WHERE CategoryName = N'Diğer'
      AND ParentCategoryID IS NULL;

    IF @DigerID IS NULL
        THROW 50010, N'"Diğer" kategorisi bulunamadı.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Adım 4: Kurala uyanlara, en öncelikli kuralın kategorisini ata
        UPDATE t
        SET t.CategoryID = r.CategoryID
        FROM core.Transactions t
        CROSS APPLY (
            SELECT TOP 1 cr.CategoryID
            FROM core.CategoryRules cr
            WHERE cr.IsActive = 1
              AND t.Description LIKE N'%' + cr.Pattern + N'%'
            ORDER BY cr.Priority, LEN(cr.Pattern) DESC, cr.RuleID
        ) r
        WHERE t.CategoryID IS NULL;

        SET @KuralIleAtanan = @@ROWCOUNT;

        -- Adım 5: Hiçbir kurala uymayanlar → Diğer
        UPDATE core.Transactions
        SET CategoryID = @DigerID
        WHERE CategoryID IS NULL;

        SET @DigereAtanan = @@ROWCOUNT;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH

    -- Adım 7: Sonuç
    SELECT @KuralIleAtanan AS KuralIleAtanan,
           @DigereAtanan   AS DigereAtanan;
END;
GO
/****** Object:  StoredProcedure [core].[usp_LoadBankFile]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO



CREATE   PROCEDURE [core].[usp_LoadBankFile]
    @FilePath  NVARCHAR(260),
    @AccountID INT,
    @DosyaOku  BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @LoadID  INT;
    DECLARE @Toplam  INT = 0;
    DECLARE @Eklenen INT = 0;
    DECLARE @Atlanan INT = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 3) CSV'yi oku
        CREATE TABLE #Dosya (
            TxnDate     NVARCHAR(50),
            Description NVARCHAR(500),
            Amount      NVARCHAR(50),
            Balance     NVARCHAR(50)
        );

        IF @DosyaOku = 1
        BEGIN
            DECLARE @Komut NVARCHAR(MAX) = N'
                BULK INSERT #Dosya
                FROM ''' + @FilePath + N'''
                WITH (
                    FIRSTROW        = 2,
                    FIELDTERMINATOR = '';'',
                    ROWTERMINATOR   = ''\n'',
                    CODEPAGE        = ''65001''
                );';
            EXEC (@Komut);

            -- 4) stg'ye yaz
            DELETE FROM stg.BankTransactions_Raw
            WHERE FileName = @FilePath;

            INSERT INTO stg.BankTransactions_Raw (TxnDate, Description, Amount, Balance, FileName)
            SELECT TxnDate, Description, Amount, Balance, @FilePath
            FROM #Dosya;
        END

        -- 5) LoadLog kaydı aç
        INSERT INTO core.LoadLog (FileName, AccountID, Status)
        VALUES (@FilePath, @AccountID, N'Basarili');

        SET @LoadID = SCOPE_IDENTITY();

        -- 6) Temizle ve core'a ekle
        SELECT
            TRY_CONVERT(DATE, NULLIF(TRIM(TxnDate), ''), 104) AS TxnDate,
            core.fn_CleanDescription(Description) AS Description,
            TRY_CONVERT(DECIMAL(18,2), REPLACE(REPLACE(NULLIF(TRIM(Amount), ''), '.', ''), ',', '.')) AS Amount
        INTO #Temiz
        FROM stg.BankTransactions_Raw
        WHERE FileName = @FilePath;

        SELECT @Toplam = COUNT(*) FROM #Temiz;

        INSERT INTO core.Transactions (AccountID, TxnDate, Description, Amount, Source, LoadID)
        SELECT DISTINCT @AccountID, t.TxnDate, t.Description, t.Amount, N'CSV', @LoadID
        FROM #Temiz t
        WHERE t.TxnDate IS NOT NULL
          AND t.Amount IS NOT NULL
          AND t.Amount <> 0
          AND t.Description <> N''
          AND NOT EXISTS (
                SELECT 1 FROM core.Transactions c
                WHERE c.AccountID   = @AccountID
                  AND c.TxnDate     = t.TxnDate
                  AND c.Amount      = t.Amount
                  AND c.Description = t.Description
          );

        SET @Eklenen = @@ROWCOUNT;
        SET @Atlanan = @Toplam - @Eklenen;

        -- 7) LoadLog'u güncelle
        UPDATE core.LoadLog
        SET RowsLoaded  = @Eklenen,
            RowsSkipped = @Atlanan
        WHERE LoadID = @LoadID;

        COMMIT TRANSACTION;

        SELECT @Eklenen AS EklenenSatir, @Atlanan AS AtlananSatir;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        -- 8) Hatayı LoadLog'a yaz
        INSERT INTO core.LoadLog (FileName, AccountID, Status)
        VALUES (@FilePath, @AccountID, N'Hatali');

        THROW;
    END CATCH
END;
GO
/****** Object:  Trigger [core].[trg_Transactions_Audit]    Script Date: 26.11.2026 19:52:15 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TRIGGER [core].[trg_Transactions_Audit]
ON [core].[Transactions]
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- DELETE: inserted boş, deleted dolu
    INSERT INTO core.TransactionAudit (TransactionID, OldAmount, OldCategoryID, ActionType)
    SELECT d.TransactionID, d.Amount, d.CategoryID, 'DELETE'
    FROM deleted d
    WHERE NOT EXISTS (SELECT 1 FROM inserted);


    -- UPDATE: inserted ve deleted ikisi de dolu
    INSERT INTO core.TransactionAudit (TransactionID, OldAmount, OldCategoryID, ActionType)
    SELECT d.TransactionID, d.Amount, d.CategoryID, 'UPDATE'
    FROM deleted d
    JOIN inserted i ON i.TransactionID = d.TransactionID
    WHERE d.Amount IS DISTINCT FROM i.Amount
       OR (d.CategoryID IS NOT NULL
           AND d.CategoryID IS DISTINCT FROM i.CategoryID);
END;
GO
ALTER TABLE [core].[Transactions] ENABLE TRIGGER [trg_Transactions_Audit]
GO
