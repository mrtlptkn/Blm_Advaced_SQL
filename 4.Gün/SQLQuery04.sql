
-- Clustered Indeks olduðu durum
SELECT * FROM Production.Product
-- SubTree Cost: 0,0127253

-- Product Tablosundaki tüm kayýtlarý alýr yeni bir NonIndexedProducts tablosu create eder ve verileri içerisine Insert eder.
-- SELECT * INTO ile kayýt girilmiþ olan tablolarda Indeksler kopyalanmaz
-- Yani NonIndexedProducts þuan indeksiz oluþtu
SELECT * INTO NonIndexedProducts FROM Production.Product 

-- Indeks olmayýnca arama Indexed bir aramadan Table Scan dediðimiz Tablo taramasýna döndü.
SELECT * FROM NonIndexedProducts
-- SubTreeCost Cost 0,013466 -> Bu sorgunun sonuç döndürmesi için ne kadar alt iþlem yapýldý. 


-- Indeks kullanýmý Execution Plan açýsýnda %1 daha az maliyet oluþturmuþ ve zaman açýsýnda ise 100ms daha hýzlý çalýþýyor.

SET STATISTICS IO ON -- Bu sorguyu çalýþtýrýken okuma yazma iþlemleri ile ilgili istatistikler
SET STATISTICS TIME ON -- Bu sorguyu çalýþtýrýken sorgu ile alakalý zaman istatistikleri
SELECT * FROM Production.Product
SET STATISTICS IO OFF
SET STATISTICS TIME OFF  -- CLUSTERED INDEX SCAN

SET STATISTICS IO ON
SET STATISTICS TIME ON
SELECT * FROM NonIndexedProducts -- TABLE SCAN
SET STATISTICS IO OFF
SET STATISTICS TIME OFF


-- CLUSTERED INDEX SEEK -> Indeks üzerinden nokta atýþý bir kaydý arýyoruz.
SELECT * FROM Production.Product WHERE ProductID=1 -- ID 1 olan sadece 1 adet kayýt var. Tarama yerine arama operatörünü tercih etmeliydi. 

-- Indeksler hem select * from gibi tarama sorgularýnda hemde Select * from where Id gibi arama sorgularýnda 
-- performans açýsýnda faydalý olur.

SELECT * FROM NonIndexedProducts WHERE ProductID=1 -- Aranarak bulunacak bir kaydý bile Table SCAN ile çözmeye çalýþýyor 


-- ID alaný Clustred Index -> PK olduðundan SELECT * FROM TableName ve SELECT * FROM WHERE ID = ? gibi sorgular Clustered Index üzerinden çalþýr. SQL Tablodaki indeksler en optimize olaný otomatik olarak tercih eder. 

-- Eðer sorgumuz Non Clustered bir alana göre arama iþlemi yapýlacak þekilde aþaðýdaki gibi yazýlsaydý
-- bu durumda SQL indeks tercih cludtered Index deðil Non Clustered Indeks olacaktý. 
-- Bu sorgu için Execution Plan AK_Product_Name denilen bir indeksi tercih etti. 
-- Non Clustered Indekler Clustered Indekslerin yeterli olmadýðý durumlarda sorgularýmý optimize etmek için tablolara tanýmladýðýmýz mantýksal arama yapýlarý
SELECT * FROM Production.Product WHERE Name LIKE '%ch%' -- INDEX SCAN 

-- SCAN yapmasýný sebebi ch içeren bir çok kaydýn veritabanýnda olma ihtimali -> Bu kayýt çok fazla
-- page daðýlmýþ olabilir. LIKe sorgularýnda INDEX SCAN operatörürü görürüz.

-- INDEX SEEK aramsý yaptý
-- ReorderPoint alanýna Non Clustered Index tanýmladýk
-- WHERE ReorderPoint=600 bu filtreden dolayý belirli bir aralýkda arama yapsýn diye bunu yaptýk.
SELECT  p.ProductNumber,p.ReorderPoint FROM Production.Product p WHERE ReorderPoint=600
-- Belirli aralýklar Between sorgularý gibi
-- WHERE ReorderPoint=600 þeklinde sayýsal deðer aralýðýna sahip sorgular tarama iþlemi yerine arama iþlemini tercih eder.
-- INDEX SEEK gerçekleþmesi için aranacak deðerin NON-CLUSTERED INDEX tanýmlanmasý lazým
-- SEEK iþlemi SCAN göre çok daha az maliyetlidir. Genelde görmek istediðimiz bir durumdur

SELECT  p.ProductNumber,p.ReorderPoint FROM Production.Product p WHERE ReorderPoint BETWEEN 600 AND 700


-- KEY LOOKUP keþfi
SELECT * FROM Production.Product WHERE Name LIKE '%ch%' -- KEY LOOKUP 

-- Name dýþýndaki herhangi bir alanda non clustered indeks tanýmý olmadýðýndan dolayý yukarýdaki sorgu diðer indekslenmemiþ alanlarý bulmak için bulduðu ID kayýtlarýna göre diðer alanlarý getirmek için ekstra bir iþlem yaptý.
-- Select * þekilnde tüm alanlarý döndüren sorgular bizi sürekli KEY LOOKUP yapmaya zorlar
-- Öncelikle bu raporun çalýþmasý için ekranda gereken alanlar neler bunlarý optimize edeceðiz
-- Name alanýna ilgili diðer alanlarý INclude Columns yapacaðýz.

SELECT Name FROM Production.Product WHERE Name LIKE '%ch%' -- Non Clustered Index SCAN


-- KEY LOOKUP iþleminden kurtulmak için

SELECT Name,Color,ProductNumber,ProductID  FROM Production.Product WHERE Name LIKE '%ch%' -- KEY LOOKUP 
-- Name Indeksine Color ve ProductNumber deðerlerini Include columns yaptýk
-- Uyarý her zaman sorguyu key lookuptan kurmak çalýþmayýn
-- Çok fazla tercih edilen kullanýlan bir sorgu ise ve çok fazla kayýt döndürecek ise o zaman yapmakda fayda var.


-- UNIQUE INDEX Kullanýmý
-- Product Number alaný üzerinde bir Unique Index oluþturduk
-- UX þeklinde olan indeksler uygulama genelinde Unique indeksler olarak isimlendirebilir.
CREATE UNIQUE NONCLUSTERED INDEX UX_ProductNumber ON Production.Product(ProductNumber)

-- N_CIX -> Non ClusteredIndex
DROP INDEX IF EXISTS N_CIX_ProductName ON Production.Product
-- INCLUDE COLUMNS ILE INDEX OLUÞTURMA SCRIPTI (COVERED INDEX)
CREATE NONCLUSTERED INDEX N_CIX_ProductName ON Production.Product(Name) INCLUDE(ProductNumber,Color)

-- COMPOSITE INDEX:
-- Birden fazla sutunu gruplayan, birleþtiren ve veri tabanýnda genel olarak tutarlýk saðlama amaçlý kullanýlan bir index sekli

-- Ayný anda Hem Color Red Hemde isim Tablet-> Red Tabletten veritabanýnda sadece tek bir kayýt olabilir
-- CREATE UNIQUE NONCLUSTERED  INDEX CIX ON Production.Product(Name,Color)
DROP INDEX IF EXISTS CIX ON Production.Product
CREATE NONCLUSTERED  INDEX CIX ON Production.Product(Name,Color)

-- UNIQUE OLMAYAN CASE Sorgu amaçlý ilgili indeks üzerin sorguyu çalýþtýrmayý saðlar. Ayný zamanda Unique olanda bunu saðlar.
-- UNIQUE COMPOSITE KEY farký (Name,Color) ayný olan bir kayýt veritabanýnda olamaz.
SELECT Name,Color FROM Production.Product WHERE Color='Black'


SELECT * FROM Products

-- FILTERED INDEX
DROP INDEX IF EXISTS FIX_StockAndPrice ON Products
CREATE NONCLUSTERED INDEX FIX_StockAndPrice ON Products(UnitPrice,Stock) INCLUDE(ProductName)
WHERE UnitPrice > 0 AND Stock > 10 -- Minimum stok deðerinin üstündekiler
-- Vitrinde gösterilecek ürünler

SELECT p.UnitPrice, p.Stock FROM Products p WHERE p.UnitPrice > 0 AND Stock > 10   

-- ProductName sutununda bir indeks olduðu için Filtered Index yerine SQL Clustered Index SCAN taramasýný önerdi. 
SELECT p.UnitPrice, p.Stock,P.ProductName FROM Products p WHERE p.UnitPrice > 0 AND Stock > 10  


-- ProductName FIX indeksin çalýþmasýný engellediði için bu sorgunun FIX indeksten çalýþmasýna zorlamak için ne yapmamýz gerekir ? 

SELECT p.UnitPrice, p.Stock,P.ProductName FROM Products p WITH (INDEX(FIX_StockAndPrice)) WHERE p.UnitPrice > 0 AND Stock > 10  


SELECT p.UnitPrice, p.Stock FROM Products p WHERE p.UnitPrice > 0 AND Stock > 10   


-- Indeks maliyetlerini raporlayan hazýr sistem store procedure

EXEC sp_spaceused 'Production.Product'

-- Not: Indeksler veri tabanýndaki tablolardan daha fazla yer kaplayabiliyorlar
-- Gereksiz indek disk maliyeti oluþtur. 

-- Uygulama genelideki tüm indekslerin sorgusu
SELECT * FROM sys.indexes s


-- INDEXLERÝN DE KENDÝ ÝÇLERÝNDE ÝSTATÝSTÝKLERÝ VAR
-- Bizim bu veritabanýnda indeks istatistikleri neler ? 

-- dm_db þeklinde tanýmlanan özel functionlar veya view üzerinde sql deki objelerin kullanýmlarý ile ilgili
-- bilgi sahibi oluyor
SELECT * FROM sys.dm_db_index_physical_stats(DB_ID(),NULL,NULL,NULL,NULL)


GO
CREATE OR ALTER VIEW  Vm_IndexAnalysis
AS
SELECT 
dbschemas.[name] as 'Schema', 
dbtables.[name] as 'Table', 
dbindexes.[name] as 'Index', 
indexstats.avg_fragmentation_in_percent as fragmentation, 
indexstats.page_count as pageCount
FROM sys.dm_db_index_physical_stats (DB_ID(), NULL, NULL, NULL, NULL) AS indexstats
INNER JOIN sys.tables dbtables on dbtables.[object_id] = indexstats.[object_id] 
INNER JOIN sys.schemas dbschemas on dbtables.[schema_id] = dbschemas.[schema_id] 
INNER JOIN sys.indexes AS dbindexes ON dbindexes.[object_id] = indexstats.[object_id] AND indexstats.index_id = dbindexes.index_id WHERE indexstats.database_id = DB_ID() 


SELECT * FROM Vm_IndexAnalysis

 -- DB_ID() þuan üzerinde çalýþtýðýmýz database temsil eder.


 -- INDEXleri bozan fragmanstayon deðerinin artmasýna sebep olan þeyler
 -- Yoðun Transaction iþlemleri, INSERT,UPDATE,DELETE
 -- ETL iþlemleri (Veri kaynaðýnda veri alýnýrak gün sonu Joblar ile BULK iþlemler yapma)
 -- Bu sebepten dolayý Indeks bakýmý yapmamýz gerekir.
 -- REORGANIZE (Indekslerin yapýsýný bozmadan fragmantasyon deðerlerini düþürmemizi saðlayan yaklaþým)
 -- Genelde %30 kadar olan bozulmalarý düzeltir. Disk birleþtirme iþlemine benzer iþlem
 -- Fragmantasyon deðeri %30 üzerine çýkmýþ ise önerile REBUILD (Indeksleri silip tekrardan oluþturma)
 -- Örnek olarak Disk Format iþlemi (Sýk yapýlan bir iþlem deðil). Bu iþlem yapýlýrken veritabanýn yoðun olmadýðý zaman dili seçilmeli ve hýzlý olmasý açýsýnda indeksler bu iþlem sýrasýnda disabled edilmelidir. 


 -- Rebuild sonrasý total fragmantasyon deðerlerinde bir deðiþim gözlemlemezseniz, o zaman indekslerde fiziksel bozulmalar yok, pageler arasý boþluklar çok oluþmuþ demektir. Bu durumda reoganize denebilir.
 -- %30 üstü  fragmantasyon oranýna sahip caselerde yapýlmasý önerilen bir iþlem.

 -- SCRIPT ILE YAPMAK ÝÇÝN
 ALTER INDEX AK_Product_rowguid ON Production.Product DISABLE;
 ALTER INDEX AK_Product_rowguid ON Production.Product REBUILD;
 ALTER INDEX AK_Product_rowguid ON Production.Product REORGANIZE

 ALTER INDEX ALL ON Production.Product REBUILD
 ALTER INDEX ALL ON Production.Product REORGANIZE


 -- Ýlgili veritabanýndaki Indexleri Rebuild eden Script



 GO
 CREATE OR ALTER PROCEDURE SP_IndexMagement(@PageCount BIGINT, @Fragmentation FLOAT)
 AS
 BEGIN

 SET NOCOUNT ON;

DECLARE @DatabaseName SYSNAME;
DECLARE @SchemaName SYSNAME;
DECLARE @TableName SYSNAME;
DECLARE @IndexName SYSNAME;
DECLARE @SQL NVARCHAR(MAX);

DECLARE IndexCursor CURSOR LOCAL FAST_FORWARD FOR SELECT
    DB_NAME() AS DatabaseName,
    SCHEMA_NAME(o.schema_id) AS SchemaName,
    o.name AS TableName,
    i.name AS IndexName,
    ips.avg_fragmentation_in_percent,
    ips.page_count
FROM sys.dm_db_index_physical_stats
(
    DB_ID(),
    NULL,
    NULL,
    NULL,
    'LIMITED'
) ips
INNER JOIN sys.indexes i
    ON ips.object_id = i.object_id
    AND ips.index_id = i.index_id
INNER JOIN sys.objects o
    ON i.object_id = o.object_id
WHERE
    ips.database_id = DB_ID()
    AND ips.index_id > 0
    AND i.is_disabled = 0
    AND ips.page_count >= @PageCount
    AND ips.avg_fragmentation_in_percent >= @Fragmentation;

OPEN IndexCursor;

FETCH NEXT FROM IndexCursor
INTO
    @DatabaseName,
    @SchemaName,
    @TableName,
    @IndexName,
    @Fragmentation,
    @PageCount;

WHILE @@FETCH_STATUS = 0 -- Okuncak satýr bitene kadar WHILE içerisinde döngü çalýþýr. 
BEGIN

    BEGIN TRY

        IF @Fragmentation >= 30 -- Cusordaki her bir satýrdaki fragmantasyon deðerine göre REBUILD yada REORGANIZE SQL sorgunun sp_executesql execute edileceðine karar veriyor
        BEGIN
            SET @SQL =
                N'ALTER INDEX ' + QUOTENAME(@IndexName) +
                N' ON ' + QUOTENAME(@SchemaName) +
                N'.' + QUOTENAME(@TableName) +
                N' REBUILD;';

            PRINT 'REBUILD: ' + @IndexName;
        END
        ELSE
        BEGIN
            SET @SQL =
                N'ALTER INDEX ' + QUOTENAME(@IndexName) +
                N' ON ' + QUOTENAME(@SchemaName) +
                N'.' + QUOTENAME(@TableName) +
                N' REORGANIZE;';

            PRINT 'REORGANIZE: ' + @IndexName;
        END;

        EXEC sp_executesql @SQL;

    END TRY
    BEGIN CATCH

        PRINT 'ERROR: ' + @IndexName
            + ' - ' + ERROR_MESSAGE();

    END CATCH;

	-- CURSOR DAKÝ bir sonraki satýra geç
    FETCH NEXT FROM IndexCursor
    INTO
        @DatabaseName,
        @SchemaName,
        @TableName,
        @IndexName,
        @Fragmentation,
        @PageCount;

END;

-- NOT CURSOR BÝLGÝLERÝ RAMDE tutulduðunda dolayý
-- Ýþlem sonrasý cursor close etmemiz ve 
-- DEALLOCATE ile cursor için sql üzerinde ayrýlan ram alanýný ise geri tahsis ediyoruz.

CLOSE IndexCursor;
DEALLOCATE IndexCursor;

END

EXEC SP_IndexMagement 1,10


-- DYNAMIC SQL

-- ALTER INDEX [PK_Product] ON Production.Product REBUILD;
-- ALTER INDEX [UX_ProductNumber] ON Production.Product REBUILD;
-- ALTER INDEX [AK_Product_rowguid] ON Production.Product REBUILD;
-- ALTER INDEX [N_CIX_ProductName] ON Production.Product REBUILD;
-- ALTER INDEX [CIX] ON Production.Product REBUILD;

DECLARE @SQL1 NVARCHAR(MAX) = N'';

SELECT @SQL1 +=
    CASE
        WHEN avg_fragmentation_in_percent >= 30
            THEN 'ALTER INDEX ' + QUOTENAME(i.name) +
                 ' ON Production.Product REBUILD;'
        WHEN avg_fragmentation_in_percent >= 5 AND avg_fragmentation_in_percent < 30
            THEN 'ALTER INDEX ' + QUOTENAME(i.name) +
                 ' ON Production.Product REORGANIZE;'
        ELSE ''
    END
FROM sys.dm_db_index_physical_stats(
    DB_ID(), OBJECT_ID('Production.Product'), NULL, NULL, 'LIMITED'
) ips
JOIN sys.indexes i
    ON ips.object_id = i.object_id
    AND ips.index_id = i.index_id
WHERE i.index_id > 0
  AND i.name IS NOT NULL;

PRINT @SQL1;
EXEC sp_executesql @SQL;


-- MS SQL ÖZEL INDEKS

-- FULL TEXT INDEX
-- Sadece Metinsel ifadeler için kullanýlýr. Genelde indekslenemeyen NVARCHAR(MAX) gibi veri tipleri seçilir.

-- FREETEXT VEYA CONTAÝNS gibi arama iþlemleri yapar.

-- 1. Adým bunu desteklenmesi için bir catalog oluþturuyoruz
CREATE FULLTEXT CATALOG ProductCatalog AS DEFAULT;
GO

-- 2 adým 
CREATE FULLTEXT INDEX ON Production.Product
(
    Name LANGUAGE 1033 -- Name alaný sayýsal ifade olmaz
)
KEY INDEX AK_Product_rowguid -- UNIQUE bir alan üzerinden tabloda full text indeks oluþturuyoruz
WITH CHANGE_TRACKING AUTO;
GO



SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT *
FROM Production.Product
WHERE Name LIKE '%Mountain%';

GO


-- Analiz sonucu LIKE operatöründe daha hýzlý metin üzerinde arama yaptýk.
SELECT *
FROM Production.Product
WHERE CONTAINS(Name, '"Mountain"');

GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- Normal Ýndekslenemeyen veri tiplerini yazalým
-- varchar(MAX), nvarchar(MAX), ntext, image, binary, image, xml (özel xml indeks açmamýz lazým)
-- spatial veriler (geography) SPATIAL INDEX ile indekslenebilir, geometry 


SELECT * FROM TEST_Products

SELECT * INTO  TEST_Products FROM Production.Product
CREATE NONCLUSTERED INDEX IX_Name ON Test_Products(Name)

-- Name Nvarchar(MAX) -- indekslenemez
-- Fakat Nvarchar(MAX) olmasýna raðmen fulltext search index name alaný için atabildik.
-- Metinsel ifadelerin MAX tipinde tanýmlandýðý durumlarda arama iþlemlerini yapmak için normal
-- indeks yeterli olmuyor ama fulltext search ile arama yapabiliyoruz.

-- 2 adým 
CREATE FULLTEXT INDEX ON TEST_Products
(
    Name LANGUAGE 1033
)
KEY INDEX AK_Product_rowguid -- UNIQUE bir alan üzerinden tabloda full text indeks oluþturuyoruz
WITH CHANGE_TRACKING AUTO;
GO


-- Þimdi aþaðýda sorguyu denersek FULLTEXT SEARCH DAHA performanslý çalýþacak

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT *
FROM TEST_Products
WHERE Name LIKE '%Mountain%';

GO


-- Analiz sonucu LIKE operatöründe daha hýzlý metin üzerinde arama yaptýk.
SELECT *
FROM TEST_Products
WHERE CONTAINS(Name, '"Mountain"');

GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- FULLTEXT search  gibi özel durumlarda indeks desteklenmeyen tiplere index atmak için örneðin XML
-- özel indeksler kullanmalýyýz
CREATE XML INDEX PXML_ProductData
ON dbo.ProductXML(ProductData);


-- INDEKS OPTIONS ÝLE INDEKS OLUÞTURMA

CREATE NONCLUSTERED INDEX IX_Product_Name
ON Production.Product (Name)
WITH
(
    FILLFACTOR = 80, -- Sayfalar okuma aðýrlýk ise %80 ve  üzerinde tutmak performans saðlar, Ýlgili Sütun yazma aðýrlýklý ise %70-%80 bandýnda tutmak performans saðlar.
    MAXDOP = 4, -- Indeks oluþturma iþlemini 4 farklý çekirdek üzerind yap
    SORT_IN_TEMPDB = ON -- Index oluþturma iþlemlerinde TEMPDB üzerinde iþlem yap
);

-- REBUILD iþlemi için MaxDrop önemli bir seçenek.
-- Ýþlemin uzun süremesini kýsaltmak için birden fazla çekirdek üzerinden iþlemi çalýþýtýryoruz.

ALTER INDEX IX_Product_Name
ON Production.Product
REBUILD WITH
(
    MAXDOP = 4,
    FILLFACTOR = 80,
    SORT_IN_TEMPDB = ON
);
