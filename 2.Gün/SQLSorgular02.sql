-- Windows Functions

-- Bir sonuç kümesi üzerinde hesaplamalar yaparken, satırları gruplamadan veya tek bir satıra daraltmadan işlem yapmamızı sağlayan gelişmiş SQL fonkiyonları

-- Neler yapabiliriz. Belirli bir satır aralığındaki verilerin istatistiksel hesaplanması gibi analitik veri işlemleri yapabiliriz.

-- 1. 10 2.10 -> 1
-- 2. 12 12 12 -> 3  RANK
-- 1. 10 10 -> 1
-- 2  12 12 12 -> 2 DENSE RANK
-- 3. 10 1 10 2 -> 12 -> 3 12 -> 4 ROW_NUMBER 

-- Sıralama Fonkisyonları (ROW_NUMBER, RANK, DENSE_RANK)
-- Analitik Fonkisyonlar (FIRST_VALUE, LAST_VALUE,LEAD,LAG, PERCENT_RANK,CUME_DIST)
-- AGGERAGATE Fonkisyonlar (SUM,AVG,MAX,MIN)

-- PARTITION BY : Verilerin bölümlendirilmesi gruplanması için kullanılır
-- Sonuçları gruplara ayırmak için kullanılır

-- ORDER BY: Berlir bir penceredeki verileri sıralar

-- OVER : (Yukarıdaki fonkisyonlar üzerinde işlem yapmak için kullanırız)

-- ARALIK SEÇİM İŞLEMLERİ

-- ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW (Baştan mevcut satıra kadar olan kısımları işleme al)
-- ROWS BETWEEN UNBOUNDED PRECEDING AND FOLLOWING (Tüm satırları dikkate al)



-- Örnek GROUP BY

-- Deparman bazlı toplam satışlar

SELECT 
hd.Name,
SUM(ep.Rate) AS DeptTotalRate
FROM HumanResources.Employee e
JOIN HumanResources.EmployeeDepartmentHistory dh
ON dh.BusinessEntityID = e.BusinessEntityID
JOIN HumanResources.EmployeePayHistory ep
ON ep.BusinessEntityID = e.BusinessEntityID
JOIN HumanResources.Department hd
ON hd.DepartmentID = dh.DepartmentID
GROUP BY  hd.Name

-- Windows Function Grup üzerinde toplama işlemi yaparken verileri daratmadan group By kullanmadan işlem yapmamızı sağlar. Distinct vermemizin sebebi veri setinin daratmaması bu sebeple aynı departmana isimlerinden kurtulmak için distinct attık.

SELECT 
DISTINCT
hd.Name,
SUM(ep.Rate) OVER (PARTITION BY hd.Name ORDER BY hd.Name) AS DeptTotalRate
FROM HumanResources.Employee e
JOIN HumanResources.EmployeeDepartmentHistory dh
ON dh.BusinessEntityID = e.BusinessEntityID
JOIN HumanResources.EmployeePayHistory ep
ON ep.BusinessEntityID = e.BusinessEntityID
JOIN HumanResources.Department hd
ON hd.DepartmentID = dh.DepartmentID


-- ROW_NUMBER
-- Veritabanında bir satır numarası Identity değeri yok ama sizde raporda veriler ardışık idlere göstermek istiyorsunuz.

WITH Rapor AS (SELECT
s.SalesOrderID,
s.OrderDate,
s.CustomerID,
s.TotalDue,
ROW_NUMBER() OVER (PARTITION BY s.CustomerID ORDER BY OrderDate ASC) AS ORDER_NUMBER
FROM Sales.SalesOrderHeader s)
SELECT * FROM Rapor


-- 2013 yılına ait günlük satış toplamları ve kümülatif müşterilerin 2013 yılındaki harcamalarının toplamı

-- Ali 125.000 (Günlük Toplam) 2.500.000 (Yıllık Toplam)

SELECT * FROM Sales.SalesOrderHeader
GO
WITH CustomerTotals AS
(
    SELECT
        s.CustomerID,
        s.OrderDate,
        s.TotalDue,
        SUM(s.TotalDue) OVER (
            PARTITION BY s.CustomerID
        ) AS CustomerTotal
    FROM Sales.SalesOrderHeader s
    WHERE YEAR(s.OrderDate) = 2013
)
SELECT
    CustomerID,
    OrderDate,
    TotalDue,
    CustomerTotal,
    CustomerTotal / SUM(CustomerTotal) OVER () AS [Müşterinin Yaptığı Satışın Genel Toplama Oranı] 
FROM CustomerTotals;


-- Önceliklendirme RANK, DENSE_RANK, ROW_NUMBER
-- 3 arasındaki fark nedir ?
WITH RAPOR2 AS(
SELECT
sh.SalesOrderID,
ROW_NUMBER() OVER (PARTITION BY sd.SalesOrderID ORDER BY sd.OrderQty DESC) AS RowNumber,
DENSE_RANK() OVER (PARTITION BY sd.SalesOrderID ORDER BY sd.OrderQty DESC) AS DenseRank,
RANK() OVER (PARTITION BY sd.SalesOrderID ORDER BY sd.OrderQty DESC) AS [Rank],
sd.OrderQty
FROM Sales.SalesOrderHeader sh
JOIN Sales.SalesOrderDetail sd
ON sd.SalesOrderID = sh.SalesOrderID)
SELECT * FROM RAPOR2 WHERE DenseRank >=3

-- Farklı Sipariş Numaraları için en çok adet sipariş verilen siparişler. Dercelendirmes 3 ve üstü olanlar.



-- Çalışanlarımızın satış performans analizini bulan bir sorgu
-- Belirli değer aralığında veri seçimine göre analitik hesaplamalar yapmamızı sağlar

WITH SalesData AS
(SELECT 
soh.SalesPersonID AS [CalisanID], 
CONCAT(p.FirstName,' ', p.LastName) AS Kisi,
soh.TotalDue AS [Toplam Satış],
soh.OrderDate AS [Tarih],
MONTH(soh.OrderDate) [Ay],
st.Name AS [Bölge]
FROM Sales.SalesOrderHeader soh  -- satışlar
JOIN Sales.SalesTerritory st -- satış bölgesi
ON soh.TerritoryID = st.TerritoryID
JOIN HumanResources.Employee e -- satışı yapan çalışanlar
ON e.BusinessEntityID = soh.SalesPersonID
JOIN Person.Person p  -- Satışı yapan kişi bilgisi
ON p.BusinessEntityID = e.BusinessEntityID
WHERE soh.SalesPersonID IS NOT NULL AND YEAR(soh.OrderDate) = 2013
)
SELECT  
*,
FIRST_VALUE(sd.Tarih) OVER (PARTITION BY sd.[CalisanID] ORDER BY sd.Tarih) AS FirstSaleDate,
-- [CalisanID] çalışan sd.Tarih bazlı ilk satış kaydı ne zman
LAST_VALUE(sd.Tarih) OVER (PARTITION BY sd.[CalisanID] ORDER BY sd.Tarih ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING)   AS LastSaleDate, -- ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING şuanki satırdan en son satıra kadar olan satırları inceler ve en sonuncunun değeri LAST_VALUE ile alırız.

-- Bir önceki ve Bir sonraki satıştan elde edilen tutarları kıyaslamak için LAG,LEAD kullanılır
LAG(sd.[Toplam Satış]) OVER (PARTITION BY sd.[CalisanID] ORDER BY sd.Tarih) AS PreviosSalesAmount,
LEAD(sd.[Toplam Satış]) OVER (PARTITION BY sd.[CalisanID] ORDER BY sd.Tarih) AS NextSaleAmount,
-- LAG bir kayıt öncesine bakar, LEAD bir kayıt sonrasına bakar

-- bir önceki satış ile bir sonraki satış fiyatı arasındaki değişim
ISNULL(LEAD(sd.[Toplam Satış]) OVER (PARTITION BY sd.[CalisanID] ORDER BY sd.Tarih),0) - ISNULL(LAG(sd.[Toplam Satış]) OVER (PARTITION BY sd.[CalisanID] ORDER BY sd.Tarih),0) AS SalesChange,

-- İstatistiksel Fonkisyonlar
-- Kişisel Satış Yüzdelik Dilimi Yüzdelik derecelendirme yapar
PERCENT_RANK() OVER (PARTITION BY sd.[CalisanID] ORDER BY sd.[Toplam Satış]) AS PersonalSalesPercent,
-- 0 ile 1 arasında bir değer veri 0.15 -> genel olarak diğer çalışanlara göre %15 bir satış performansı mevcut
-- 0 en düşük satış tutarına sahip olan 
-- 1 ise en yüksek satış tutarına sahip olan kayıtları yansıtır.

CUME_DIST() OVER (PARTITION BY sd.[Bölge],sd.[Ay] ORDER BY sd.[Toplam Satış]) As MonthlyTerritory,
-- Aynı bölgeada ve aynı ayda yapılan satışları sıralayı, o ay ilgili bölgedeki toplam satışların o satırdaki toplam satış miktarına olan oranını verir. 
-- Mevcut satış tutarına eşit veya daha düşük tutarlı satışların, ilgili gruptaki tüm satışlara oranını hesaplar.

-- Belirli bir aralığı bulma
-- Satış Hareketlerini görüntülemek için kullanılabilir.
AVG(sd.[Toplam Satış]) OVER (PARTITION BY sd.[CalisanID] ORDER BY sd.[Toplam Satış] ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) --> Önceki 2 satırdaki bu çalışana ait kaydı ve şuanki kaydı dikkate alarak yap. Son 3 satışın ortalama satış tutarını bul

FROM SalesData sd
ORDER BY sd.CalisanID, sd.Tarih


-- Bazen veriler JSOn veya XML formatında sorgulanıp çıktı istenebilir.

-- JSON ÇIKTI
SELECT 
    ProductID,
    Name,
    Color,
    ListPrice
FROM Production.Product
FOR JSON PATH;


-- XML Çıktı
SELECT 
    ProductID AS "@ID",
    Name,
    Color,
    ListPrice
FROM Production.Product
FOR XML PATH('Product'), ROOT('Products');

--<Products><Product><Name>Ali</Name></Product> </Products>

-- Cografi veri Sorgulama

-- 3. parametre GPS üzerinden sorgulamak için yazıldı.

--4326 → WGS 84 (GPS)
--3857 → Web Mercator

-- 1kmden küçük yakındaki adres bilgilerini enlem boylam cinsinden sorgulamak için kullanılır.
-- Spatial Data 
SELECT 
    a.AddressID,
    a.SpatialLocation.Lat AS Latitude,
    a.SpatialLocation.Long AS Longitude,
	a.SpatialLocation.Z AS Altitude
FROM Person.Address a
WHERE a.SpatialLocation.STDistance(geography::Point(47.608013, -122.335167, 4326)) < 10000;


SELECT * FROM Person.Address

-- Spatial Veri girişi

INSERT INTO Person.Address
(
    SpatialLocation,
	AddressLine1,
	City,
	StateProvinceID,
	PostalCode,
	rowguid,
	ModifiedDate
)
VALUES
(

    geography::Point(41.0082, 28.9784, 4326),
   'Üsküdar',
   'İstanbul',
   79,
   98011,
   NEWID(),
   GETDATE()
);


SELECT 
    a.AddressID,
	a.City,
    a.SpatialLocation.Lat AS Latitude,
    a.SpatialLocation.Long AS Longitude,
	a.SpatialLocation.Z AS Altitude
FROM Person.Address a
WHERE a.SpatialLocation.STDistance(geography::Point(41.0082, 28.9784, 4326)) < 10000;


SELECT 
    a.AddressID,
    a.SpatialLocation
FROM Person.Address a


GO
WITH 
-- 1. Aşama: Müşteri bazında toplam satışlar
CustomerSales AS (
    SELECT 
        c.CustomerID,
        p.FirstName + ' ' + p.LastName AS CustomerName,
        SUM(soh.TotalDue) AS TotalSpent,
        COUNT(DISTINCT soh.SalesOrderID) AS OrderCount
    FROM Sales.Customer c
    JOIN Person.Person p ON c.PersonID = p.BusinessEntityID
    JOIN Sales.SalesOrderHeader soh ON c.CustomerID = soh.CustomerID
    GROUP BY c.CustomerID, p.FirstName, p.LastName
),

-- 2. Aşama: Ürün kategorisi bazında satışlar
CategorySales AS (
    SELECT 
        pc.ProductCategoryID,
        pc.Name AS CategoryName,
        SUM(sod.LineTotal) AS CategoryRevenue,
        COUNT(DISTINCT soh.CustomerID) AS UniqueCustomers
    FROM Production.ProductCategory pc
    JOIN Production.ProductSubcategory ps ON pc.ProductCategoryID = ps.ProductCategoryID
    JOIN Production.Product p ON ps.ProductSubcategoryID = p.ProductSubcategoryID
    JOIN Sales.SalesOrderDetail sod ON p.ProductID = sod.ProductID
    JOIN Sales.SalesOrderHeader soh ON sod.SalesOrderID = soh.SalesOrderID
    GROUP BY pc.ProductCategoryID, pc.Name
),

-- 3. Aşama: Bölgesel satış performansı
RegionalPerformance AS (
    SELECT 
        st.TerritoryID,
        st.Name AS TerritoryName,
        SUM(soh.TotalDue) AS TerritoryRevenue,
        COUNT(DISTINCT soh.SalesOrderID) AS OrderCount
    FROM Sales.SalesTerritory st
    JOIN Sales.SalesOrderHeader soh ON st.TerritoryID = soh.TerritoryID
    GROUP BY st.TerritoryID, st.Name
)

-- Ana sorgu: Tüm metrikleri birleştirerek genel rapor
SELECT 
    'Customer Analysis' AS ReportSection,
    CustomerID,
    CustomerName,
    TotalSpent,
    OrderCount,
    NULL AS CategoryName,
    NULL AS TerritoryName
FROM CustomerSales
WHERE TotalSpent > 10000

UNION ALL

SELECT 
    'Category Analysis' AS ReportSection,
    NULL AS CustomerID,
    NULL AS CustomerName,
    CategoryRevenue AS TotalSpent,
    NULL AS OrderCount,
    CategoryName,
    NULL AS TerritoryName
FROM CategorySales
WHERE CategoryRevenue > 50000

UNION ALL

SELECT 
	TOP 100 
    'Regional Analysis' AS ReportSection,
    NULL AS CustomerID,
    NULL AS CustomerName,
    TerritoryRevenue AS TotalSpent,
    OrderCount,
    NULL AS CategoryName,
    TerritoryName
FROM RegionalPerformance
WHERE TerritoryRevenue > 100000
ORDER BY ReportSection, TotalSpent DESC;



-- PİVOT TABLE (Özet Tablo) -> Çok fazla satırdan oluşan kayıtların sutun bazlı raporlanması için kullanılan bir veri özetleme tekniği

-- Yıllık satışlarımız raporlayalım
SELECT YEAR(s.OrderDate) AS OrderYear, 
SUM(TotalDue) AS Total 
FROM Sales.SalesOrderHeader s
GROUP BY YEAR(s.OrderDate)

GO
SELECT [2013],[2014],[2015] FROM (
SELECT YEAR(s.OrderDate) AS OrderYear, 
TotalDue AS Total 
FROM Sales.SalesOrderHeader s) AS SourceTable
PIVOT(
SUM(Total) FOR OrderYear IN ([2013],[2014],[2015])
) AS PIVOTTABLE;



SELECT
    Metric,
    [2013],
    [2014],
    [2015],
    [2016]
FROM
(
    SELECT
        YEAR(OrderDate) AS OrderYear,
        TotalDue,
        SubTotal,
        TaxAmt,
        Freight
    FROM Sales.SalesOrderHeader
) AS SourceTable
UNPIVOT
(
    MetricValue FOR Metric IN
    (
        TotalDue,
        SubTotal,
        TaxAmt,
        Freight
    )
) AS UnpivotTable
PIVOT
(
    SUM(MetricValue)
    FOR OrderYear IN ([2013], [2014], [2015], [2016])
) AS PivotTable;



-- Dinamik Pivot Sorgusu

DECLARE @columns NVARCHAR(MAX), @sql NVARCHAR(MAX);

SELECT @columns = STRING_AGG(QUOTENAME(Year), ',')
FROM (
    SELECT DISTINCT YEAR(OrderDate) AS Year
    FROM Sales.SalesOrderHeader
) AS Years; -- [2013],[2014]

SET @sql = N'
SELECT *
FROM (
    SELECT 
        TerritoryID,
        YEAR(OrderDate) AS Year,
        TotalDue
    FROM Sales.SalesOrderHeader
) AS SourceTable
PIVOT (
    SUM(TotalDue)
    FOR Year IN (' + @columns + ')
) AS PivotTable;';

EXEC sp_executesql @sql;


-- View Oluşturma
GO
CREATE OR ALTER VIEW vMetricBasedSalesReport
AS
SELECT
    Metric,
    [2013],
    [2014]
FROM
(
    SELECT
        YEAR(OrderDate) AS OrderYear,
        TotalDue,
        SubTotal,
        TaxAmt,
        Freight
    FROM Sales.SalesOrderHeader
) AS SourceTable
UNPIVOT
(
    MetricValue FOR Metric IN
    (
        TotalDue,
        SubTotal,
        TaxAmt,
        Freight
    )
) AS UnpivotTable
PIVOT
(
    SUM(MetricValue)
    FOR OrderYear IN ([2013], [2014])
) AS PivotTable;


GO
CREATE OR ALTER VIEW vSalesAnalysis
AS
WITH 
-- 1. Aşama: Müşteri bazında toplam satışlar
CustomerSales AS (
    SELECT 
        c.CustomerID,
        p.FirstName + ' ' + p.LastName AS CustomerName,
        SUM(soh.TotalDue) AS TotalSpent,
        COUNT(DISTINCT soh.SalesOrderID) AS OrderCount
    FROM Sales.Customer c
    JOIN Person.Person p ON c.PersonID = p.BusinessEntityID
    JOIN Sales.SalesOrderHeader soh ON c.CustomerID = soh.CustomerID
    GROUP BY c.CustomerID, p.FirstName, p.LastName
),

-- 2. Aşama: Ürün kategorisi bazında satışlar
CategorySales AS (
    SELECT 
        pc.ProductCategoryID,
        pc.Name AS CategoryName,
        SUM(sod.LineTotal) AS CategoryRevenue,
        COUNT(DISTINCT soh.CustomerID) AS UniqueCustomers
    FROM Production.ProductCategory pc
    JOIN Production.ProductSubcategory ps ON pc.ProductCategoryID = ps.ProductCategoryID
    JOIN Production.Product p ON ps.ProductSubcategoryID = p.ProductSubcategoryID
    JOIN Sales.SalesOrderDetail sod ON p.ProductID = sod.ProductID
    JOIN Sales.SalesOrderHeader soh ON sod.SalesOrderID = soh.SalesOrderID
    GROUP BY pc.ProductCategoryID, pc.Name
),

-- 3. Aşama: Bölgesel satış performansı
RegionalPerformance AS (
    SELECT 
        st.TerritoryID,
        st.Name AS TerritoryName,
        SUM(soh.TotalDue) AS TerritoryRevenue,
        COUNT(DISTINCT soh.SalesOrderID) AS OrderCount
    FROM Sales.SalesTerritory st
    JOIN Sales.SalesOrderHeader soh ON st.TerritoryID = soh.TerritoryID
    GROUP BY st.TerritoryID, st.Name
)

-- Ana sorgu: Tüm metrikleri birleştirerek genel rapor
SELECT 
    'Customer Analysis' AS ReportSection,
    CustomerID,
    CustomerName,
    TotalSpent,
    OrderCount,
    NULL AS CategoryName,
    NULL AS TerritoryName
FROM CustomerSales
WHERE TotalSpent > 10000

UNION ALL

SELECT 
    'Category Analysis' AS ReportSection,
    NULL AS CustomerID,
    NULL AS CustomerName,
    CategoryRevenue AS TotalSpent,
    NULL AS OrderCount,
    CategoryName,
    NULL AS TerritoryName
FROM CategorySales
WHERE CategoryRevenue > 50000

UNION ALL

SELECT 
	TOP 100 
    'Regional Analysis' AS ReportSection,
    NULL AS CustomerID,
    NULL AS CustomerName,
    TerritoryRevenue AS TotalSpent,
    OrderCount,
    NULL AS CategoryName,
    TerritoryName
FROM RegionalPerformance
WHERE TerritoryRevenue > 100000
ORDER BY ReportSection, TotalSpent DESC;

SELECT * FROm vSalesAnalysis


-- WITH ENCRYPTION -> Viewlerin başkası tarafından değişmesini engellemek için view kilit atma işlemi

-- Bu özellik ile Viewlerin içindeki kodu scprit olarak generate edemeyiz düzenleyemeyiz.
-- Sadece drop etme iznimiz var.
-- Sabit oturmuş değişmeyecek bir view

GO
CREATE OR ALTER VIEW dbo.EncryptedEmployeeInfo
WITH ENCRYPTION
AS
SELECT 
e.BusinessEntityID,
p.FirstName,
p.LastName
FROM HumanResources.Employee e
JOIN Person.Person p 
ON e.BusinessEntityID=p.BusinessEntityID

SELECT * FROM dbo.EncryptedEmployeeInfo

-- WITH SCHEMABINDING -> View Tablolardan beslendiği için, Eğer ki view de kullanılan sutunlarda
-- fiziki olarak bir güncelleme (ALTER) column gibi durumlarda karşı view korumak için yapılır.

GO
CREATE OR ALTER VIEW dbo.NoSchemaBinding
AS
SELECT 
e.BusinessEntityID,
p.FirstName,
p.LastName -- Surname yapmak istiyoruz.
FROM HumanResources.Employee e
JOIN Person.Person p 
ON e.BusinessEntityID=p.BusinessEntityID

SELECT * FROM dbo.NoSchemaBinding

-- WITH SCHEMABINDIG ile doğru korumalı yazım şekli

GO
CREATE OR ALTER VIEW dbo.EmployeeWithSchemaBinding
WITH SCHEMABINDING
AS
SELECT 
e.BusinessEntityID,
p.FirstName,
p.LastName -- Surname yapmak istiyoruz.
FROM HumanResources.Employee e
JOIN Person.Person p 
ON e.BusinessEntityID=p.BusinessEntityID

SELECT * FROM dbo.EmployeeWithSchemaBinding


-- Script üzerinden şemayı güncellemeye kalkarsak hata alıyoruz.

ALTER TABLE Person.Person
ALTER COLUMN LastName VARCHAR(200)


-- WITH CHECK OPTIONS
-- View üzerinden kayıt girişini doğru bulmayız fakat viewler buna kapalı değil
-- View üzerinden bir insert yaptığımızda eğer tabloya kayıt girilebiliyorsa hata almadan kayıt girebiliriz.

CREATE TABLE TEST_TABLE(
ID  INT PRIMARY KEY IDENTITY(1,1) NOT NULL,
FirstName NVARCHAR(20) NOT NULL,
LastName NVARCHAR(20) NOT NULL
)

SELECT * FROM TEST_TABLE

ALTER TABLE TEST_TABLE
ADD City NVARCHAR(50)

GO
CREATE OR ALTER VIEW dbo.vTEST_TABLE
AS
SELECT 
e.FirstName,
e.LastName -- Surname yapmak istiyoruz.
FROM TEST_TABLE e


GO
CREATE OR ALTER VIEW dbo.vTEST_TABLE_WITH_CHECKOPTIONS
AS
SELECT 
e.FirstName,
e.LastName, -- Surname yapmak istiyoruz.
e.City
FROM TEST_TABLE e
WHERE e.City = 'İstanbul' -- Sadece İstanbul kaydına ait kayıtlar city olarak bu viewden kaydetmek için gönderilebilir.
WITH CHECK OPTION


INSERT INTO dbo.vTEST_TABLE_WITH_CHECKOPTIONS(FirstName,LastName,City)
VALUES('Ahmet','Can','İstanbul')

-- Yanlış veri girişi -> with check optionsa uymuyor
INSERT INTO dbo.vTEST_TABLE_WITH_CHECKOPTIONS(FirstName,LastName,City)
VALUES('Selim','Can','Isparta')

SELECT * FROM dbo.vTEST_TABLE_WITH_CHECKOPTIONS
SELECt * FROM dbo.TEST_TABLE

INSERT INTO dbo.TEST_TABLE(FirstName,LastName,City)
VALUES('Ahmet','Can','Ankara')

SELECT USER_NAME()

-- Eğer view sadece select yetkisi vermek istersek bu durumda DCL komutu kullanmalıyız
GRANT SELECT ON OBJECT::dbo.vTEST_TABLE_WITH_CHECKOPTIONS TO joe;
-- REVOKE --> Yetkiyi tersine çevirme -> Verilmiş bir yetkiyi geri alma , Revoke Deny olanı Grant yapar, Grant olanı Deny yapar.
-- GRANT --> Yetki verme
-- DENY -> Yetkiyi kısıtlama
-- View üzerinden joe kısıtla
DENY INSERT,UPDATE,DELETE ON OBJECT::dbo.vTEST_TABLE_WITH_CHECKOPTIONS TO joe;

-- 4.Özellikli Indexed View, Materialized View 2 tane isim ile anılır. Milyon kaydın sorgulandığı viewlerde sorgu maliyetini düşürüp hızlı sonuç döndürmek amaçlı tercih edilir.
-- Index konusunda buna bir örnek yapılacak.


-- T-SQL

-- Değişken Tanımlama -- DECLARE
-- Değişken değerine erişme -- SET 
-- Karar yapıları --> IF ELSE IF EXIST(Sorgu)
-- Döngüler -- WHILE DÖNGÜSÜ


DECLARE @Sayac INT -- Değişken tanımlama bloğu @DegiskenAdi INT -> Değişken tipi
SET @Sayac = 1 -- Bu değişkenin başlangıç değeri

PRINT @Sayac -- Ekrana değişken değeri yazdır

IF @Sayac > 0  -- EVET DURUMU (AND OR ifadeleri olabilir)
BEGIN 
   PRINT 'Sayaç 0 dan büyük'
END
ELSE
BEGIN
  PRINT 'Sayaç sıfırdan küçük'
END


WHILE @Sayac < 10 -- Koşul sağlanan kadar WHILE içindeki komutlar tekrar tekrar çalıştırılır
BEGIN
  -- Tekrarlı çalışacak olan kod
  SET @Sayac = @Sayac + 1 
  PRINT @Sayac
END

-- Döngüden çıkılınca yapılan işlem.


-- SORGU ÜZERİNDE BİR KOŞUL VARSA IF EXITS KULLANIRIZ
-- AND ile iki sorguda sonucu true olmalıdır
IF EXISTS(SELECT * FROM Production.Product WHERE ProductID=1) AND EXISTS(SELECT * FROM Production.Product WHERE ListPrice > 100)
BEGIN
  PRINT 'Böyle bir ürün var'
END


-- SORGU ÜZERİNDE BİR KOŞUL VARSA IF EXITS KULLANIRIZ
-- İki sorgudan birisi sağlasa bile kabul
IF EXISTS(SELECT * FROM Production.Product WHERE ProductID=1) OR EXISTS(SELECT * FROM Production.Product WHERE ListPrice > 500000)
BEGIN
  PRINT 'Böyle bir ürün var'
END


-- DROP ile bir tablo bir object silerken 
DROP TABLE IF EXISTS Production.Product

-- Kontrollü tablo üretme
-- CREATE TABLE
IF NOT EXISTS (
    SELECT 1
    FROM sys.tables
    WHERE name = 'Product'
      AND schema_id = SCHEMA_ID('Production')
)
BEGIN
    CREATE TABLE Production.Product
    (
        ProductID INT,
        ProductName NVARCHAR(100)
    );
END;

SELECT * FROM sys.tables -- sistem ile ilgili bilgi sunmak için yeşil yazılı sys şeması altında view, proc, function, table, index, statictics gibi özel inceleme tabloları var.



-- FUNCTIONS

-- 2 ye ayrılır. Skalar Valued Function, 

-- SKALAR Valued Functions -> Bir hesaplama sonucu döndürür. Dışarıdan alına bir parametreye göre işlem yapmamızı sağlar. Parametre tanımları genelde sutun değerleridir. 
-- Table Valued Functions -> tabloya yapılan bir select işlemini parametrik yapmamızı sağlar.


-- Verilen bir ürünün ID sine göre 
-- Ürün raporlama yapacağız, Select sorgusunun için envantede kaç adet ürün olduğunuda göstermek istiyoruz. Bunuda fonksiyon ile hesaplatacağız


GO
CREATE OR ALTER FUNCTION dbo.ufnGetProductInventoryQuantity(@ProductID INT)
RETURNS INT -- Envanter sayısı değeri INT
WITH SCHEMABINDING -- Fonksiyonda kullanılan tablonun değişmemesini garanti altına aldık
AS
BEGIN
DECLARE @TotalQuantity INT


 SET @TotalQuantity =  (SELECT SUM(p.Quantity) FROM Production.ProductInventory p WHERE p.ProductID=@ProductID)

 RETURN @TotalQuantity

END


SELECT * FROM Production.Product

SELECT name, compatibility_level
FROM sys.databases
WHERE name = DB_NAME()


SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT 
p1.Name AS [Ürün],
p1.ListPrice AS [Fiyat],
dbo.ufnGetProductInventoryQuantity(p1.ProductID) AS [Toplam Adet]  
FROM Production.Product p1

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT 
p1.Name AS [Ürün],
p1.ListPrice AS [Fiyat],
(SELECT SUM(p.Quantity) FROM Production.ProductInventory p WHERE p.ProductID=p1.ProductID) AS [Toplam Adet] 
FROM Production.Product p1

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;


-- SKALAR VALUED FUNCTIONS İÇERİSİNDE @ProductID ilgili parametreye göre hesaplama yapmak için her bir satır için ayrıca SQL sorgusu attığından SUBQUERY versiyonu daha performasnlı çıktı verdi. 


-- Hiç veritabanındaki tabloyu sorgulamadan bir Skalar Valued Function yapalım
-- Çalışanların isimleri ve Yaşlarını raporlamak istediğimizi dülşünelim.

SELECT 
p.FirstName, 
p.LastName,
DATEDIFF(YEAR,e.BirthDate,GETDATE()) AS Age 
FROM HumanResources.Employee e 
JOIN Person.Person p 
ON p.BusinessEntityID = e.BusinessEntityID

-- Sorgulamadan hesaplama yapan bir skalar function

GO
CREATE OR ALTER FUNCTION ufnGetAge(@BirthDate DATE)
RETURNS INT
AS
BEGIN
   RETURN DATEDIFF(YEAR,@BirthDate,GETDATE())
END


SELECT 
p.FirstName, 
p.LastName,
DATEDIFF(YEAR,e.BirthDate,GETDATE()) AS Age 
FROM HumanResources.Employee e 
JOIN Person.Person p 
ON p.BusinessEntityID = e.BusinessEntityID

GO
SELECT 
p.FirstName, 
p.LastName,
dbo.ufnGetAge(e.BirthDate) AS Age
FROM HumanResources.Employee e 
JOIN Person.Person p 
ON p.BusinessEntityID = e.BusinessEntityID


-- Müşterilerin harcama alışkanlıklarına göre müşteri segmentini bulan bir user Defined skalar function örneği.

GO
CREATE OR ALTER FUNCTION dbo.ufn_GetCustomerSegment
(
    @TotalAmount DECIMAL(18,2) -- Hesaplanmış Değer
)
RETURNS NVARCHAR(20)
AS
BEGIN
    DECLARE @Segment NVARCHAR(20);

    SET @Segment =
        CASE
            WHEN @TotalAmount >= 100000 -- Birden fazla koşul olduğundan CASE WHEN ile hesapladık.
                 AND @TotalAmount <= 500000 THEN 'Premium'

            WHEN @TotalAmount > 500000 THEN 'VIP'

            ELSE 'Standard'
        END;

    RETURN @Segment;
END;

GO
CREATE OR ALTER VIEW dbo.vCustomerSpending
AS
WITH CustomerSpending AS -- CTE ile önce müşteri bazlı harcama toplamını hesaplayacağız. Hesaplanmış toplam üzerinden müşteri segmentini bulmak için ise function yararlanacağız.
(
    SELECT
        c.CustomerID,
        SUM(so.TotalDue) AS TotalSpending
    FROM Sales.Customer c
    INNER JOIN Sales.SalesOrderHeader so
        ON c.CustomerID = so.CustomerID
    GROUP BY c.CustomerID
)
SELECT
    CustomerID,
    TotalSpending,
    dbo.ufn_GetCustomerSegment(TotalSpending) AS CustomerSegment
FROM CustomerSpending
-- ORDER BY TotalSpending DESC;


SELECT * FROM dbo.vCustomerSpending ORDER BY TotalSpending DESC;