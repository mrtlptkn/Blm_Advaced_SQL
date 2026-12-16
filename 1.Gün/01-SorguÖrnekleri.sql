
-- Sorgu Örnekleri


SELECT 
sh.SalesOrderID AS OrderNumber,
SUM(sd.OrderQty * (1 - sd.UnitPriceDiscount) * sd.UnitPrice) AS LineTotal
FROM Sales.SalesOrderHeader AS sh
JOIN Sales.SalesOrderDetail AS sd
ON sh.SalesOrderID = sd.SalesOrderID
GROUP BY sh.SalesOrderID
-- computed columns kullanarak subTotal hesapladýðýmýzda aþaðýdaki gibi yazarýz
SELECT sh.SalesOrderID,sh.SubTotal FROM Sales.SalesOrderHeader sh 

-- 43659	20565,6206

-- XML sutunlardan veri okumamýzý saðlar.

GO
WITH XMLNAMESPACES
(
    'http://schemas.microsoft.com/sqlserver/2004/07/adventure-works/Resume' AS ns
)
SELECT
    JobCandidateID,
    Resume.value('(/ns:Resume/ns:Name/ns:Name.Prefix)[1]', 'NVARCHAR(20)') AS Prefix,
    Resume.value('(/ns:Resume/ns:Name/ns:Name.First)[1]', 'NVARCHAR(50)') AS FirstName,
    Resume.value('(/ns:Resume/ns:Name/ns:Name.Middle)[1]', 'NVARCHAR(50)') AS MiddleName,
    Resume.value('(/ns:Resume/ns:Name/ns:Name.Last)[1]', 'NVARCHAR(50)') AS LastName,
    Resume.value('(/ns:Resume/ns:Name/ns:Name.Suffix)[1]', 'NVARCHAR(20)') AS Suffix
FROM HumanResources.JobCandidate;


-- Computed Columns nasýl oluþtururuz

-- CREATE,DROP,ALTER DDL olarak geçer. Data Defination Language (Script)
-- Tablo, View, Proc, Trigger oluþturma, þema güncelleme, drop etme (kaldýrma) gibi
--durumlarda kullanýrýz.



CREATE TABLE ComputedTable(
ProductID INT IDENTITY(1,1) NOT NULL,
Quantity SMALLINT,
UnitPrice DECIMAL(16,2) NOT NULL,
LineTotal AS UnitPrice * Quantity -- Computed Columns -- IsPersisted No 
);

--IsPersisted deðeri sutun veri tabanýnda fiziki saklansýn mý yoksa select sorgusunda calculate edilsin mi deðeri. -- UnitPrice * Quantity Non Persist Select sorgusunda hesaplanýr. Ama veritabanýnda sutun olarak fiziki olarak saklanýyorsa, Insert ve Update iþleminde sutundan direkt güncelleniyorsa IsPersisted olur. Zaten select atarken hesaplanmýþ hali gelir Ama dbde veri olarak ayrýca yer kaplar.

-- IsPersist


INSERT INTO ComputedTable(Quantity,UnitPrice) VALUES(10,100)
SELECT * FROM ComputedTable

DROP TABLE ComputedTable

-- ISPersist yapmak istiyorum nasýl yaparým. 
ALTER TABLE ComputedTable
ADD LineTotalPersisted AS (UnitPrice * Quantity) PERSISTED

-- PERSISTED ÝLE NON PERSÝST ARASINDA SORGU MALÝYETÝ ANCAK MÝLYON VERÝLER SELECT EDÝLÝRKEN ORTA ÇIKAR
-- Eðer çok fazla veri yoksa tabloda Persisted yapmaya gerek yok.
-- Sorgulanan ve milyarlarca veriye sahip bir alan ise Persisted yapalým.

-- INSERT,UPDATE,DELETE DML -> Data manipulation Language



-- JOINLENEMEYEN TABLOLARDA KULLANILAN SORGU ELEMANLARI
-- INTERSECT, UNION, UNION ALL, EXCEPT
-- SUBQUERY
-- CROSS APPLY


-- INNER JOIN
-- Kategorisi olan tüm ürünlerin raporlamak istiyoruz
SELECT 
p.Name [Ürün Adý],
p.ListPrice [Fiyat],
pc.Name [Üst Kategori],
ps.Name [Alt Kategori]
FROM Production.Product p 
INNER JOIN Production.ProductSubcategory ps 
ON p.ProductSubcategoryID = ps.ProductSubcategoryID
INNER JOIN Production.ProductCategory pc
ON pc.ProductCategoryID = ps.ProductCategoryID


-- LEFT JOIN 
-- Tüm ürün listesini kategoriler olsada olmasada getir.

SELECT 
p.Name [Ürün Adý],
p.ListPrice [Fiyat],
ISNULL(pc.Name,'Kategori Yok')  [Üst Kategori],
ISNULL(ps.Name,'Üst Kategori Yok') [Alt Kategori]
FROM Production.Product p 
LEFT JOIN Production.ProductSubcategory ps 
ON p.ProductSubcategoryID = ps.ProductSubcategoryID
LEFT JOIN Production.ProductCategory pc
ON pc.ProductCategoryID = ps.ProductCategoryID


-- RIGHT JOIN (LEFT JOIN TERSÝ)
-- Artýk tüm kategoriler gelecek ama ürün atanmamýþ olabilir.

SELECT 
b.BusinessEntityID,
p.FirstName,
p.LastName,
CASE 
  WHEN p.BusinessEntityID IS NULL 
  THEN 'Person Bilgisi Yok' ELSE 'Person Bilgisi Mevcut'
  END AS PersonRecordExists
FROM Person.Person p
RIGHT JOIN Person.BusinessEntity b
ON p.BusinessEntityID = b.BusinessEntityID


SELECT COUNT(*) FROM Person.BusinessEntity


-- FULL JOIN
-- FULL JOIN Left JOINden farký en fazla kayýt sayýsýna sahip tablo kadar kayýt döndürür.
-- Ýki tablonun birleþimidir. 
-- Arama, Filtreleme gibi tüm kayýtlar üzerinde iþlem yapýlan senaryolarda, Yada elimizdeki
-- tüm kayýt bilgise göre veri analizi yapmamýz gereken durumlarda tercih edilir. 

SELECT 
p.Name [Ürün Adý],
p.ListPrice [Fiyat],
ISNULL(pc.Name,'Kategori Yok')  [Üst Kategori],
ISNULL(ps.Name,'Üst Kategori Yok') [Alt Kategori]
FROM Production.Product p 
FULL JOIN Production.ProductSubcategory ps 
ON p.ProductSubcategoryID = ps.ProductSubcategoryID
FULL JOIN Production.ProductCategory pc
ON pc.ProductCategoryID = ps.ProductCategoryID

-- Elimizdeki tüm verilerden kategorisi ve üst kategorisi olmayan tüm ürünlerin filtrelemesini yapar.

SELECT 
p.Name [Ürün Adý],
p.ListPrice [Fiyat],
ISNULL(pc.Name,'Kategori Yok')  [Üst Kategori],
ISNULL(ps.Name,'Üst Kategori Yok') [Alt Kategori]
FROM Production.Product p 
FULL JOIN Production.ProductSubcategory ps 
ON p.ProductSubcategoryID = ps.ProductSubcategoryID
FULL JOIN Production.ProductCategory pc
ON pc.ProductCategoryID = ps.ProductCategoryID
WHERE pc.ProductCategoryID IS NULL OR ps.ProductSubcategoryID IS NULL


-- Satýþ Detay tablosu ile Ürün tablosu arasýnda bir JOIN yapacaðým iliþki yok
-- Bu durumda ortak veri alanlarý üzerinden nasýl bir veri birleþtirme yaparým
-- City,Country,ProductName, Joinlenecek alanlarýn veri tiplerini ayný tip olmasý gerek.

SELECT 
p.ProductID AS [Ürün ID], 
p.ListPrice AS [Fiyat],
'Ürün Tablosu' AS Tablo
FROM Production.Product p
UNION ALL
SELECT 
s.ProductID AS [Ürün ID], 
s.UnitPrice * (1-s.UnitPriceDiscount) AS [Fiyat],
'Satýþ Tablosu' AS Tablo
FROM Sales.SalesOrderDetail s 

SELECT ListPrice FROM Production.Product WHERE ProductID=859 -- Satýþ 24.49  Sipariþ Fiyatý 14.694


-- UNION ALL ile UNION arasýndaki fark
-- UNION birleþtirilen her iki tablodaki tüm kayýtlarý listeler. Ayný ID sahip veriler UNION ALL kullandýðýmýzda olabilir


SELECT 
p.ProductID AS [Ürün ID], 
p.ListPrice AS [Fiyat],
'Ürün Tablosu' AS Tablo
FROM Production.Product p
UNION
SELECT 
s.ProductID AS [Ürün ID], 
s.UnitPrice * (1-s.UnitPriceDiscount) AS [Fiyat],
'Satýþ Tablosu' AS Tablo
FROM Sales.SalesOrderDetail s 

SELECT ListPrice FROM Production.Product WHERE ProductID=859 -- Satýþ 24.49  Sipariþ Fiyatý 14.694


-- COMMON TABLE EXPRESSION
-- Tek seferde hesaplanacak bir sorgu yazýlamadýðý durumlarda kullanýlýr
-- UNION'lý ifadeler bu duruma direkt girer
WITH CTE AS(SELECT 
p.ProductID AS [Ürün ID], 
p.ListPrice AS [Fiyat],
'Ürün Tablosu' AS Tablo
FROM Production.Product p
UNION
SELECT 
s.ProductID AS [Ürün ID], 
s.UnitPrice * (1-s.UnitPriceDiscount) AS [Fiyat],
'Satýþ Tablosu' AS Tablo
FROM Sales.SalesOrderDetail s)
SELECT * FROM CTE  WHERE [Ürün ID]=722


WITH CTE2 AS(SELECT 
p.ProductID AS [Ürün ID], 
p.ListPrice AS [Fiyat],
'Ürün Tablosu' AS Tablo
FROM Production.Product p
UNION ALL
SELECT 
s.ProductID AS [Ürün ID], 
s.UnitPrice * (1-s.UnitPriceDiscount) AS [Fiyat],
'Satýþ Tablosu' AS Tablo
FROM Sales.SalesOrderDetail s)
SELECT * FROM CTE2  WHERE [Ürün ID]=722


-- Satýþý olan ürünleri görmek istiyorum
-- 266 ürün sipariþi verilmiþ

-- Product tablosunda sipariþ tablosunda geçen ürünlerin listesini ver.
SELECT * FROM  Production.Product p1 WHERE p1.ProductID 
IN 
(SELECT p.ProductID FROM Production.Product p
INTERSECT
SELECT sd.ProductID FROM Sales.SalesOrderDetail sd)


-- Aþaðýdaki sorgu ile p1.* sorgusu ayný result döndürmez ikinci ifadede sadece ürünlerin listesini görmek istiyoruz. 1.sorgu hem ürün hem sipariþlerin join verir.

SELECT DISTINCT * FROM Production.Product p
INNER JOIN Sales.SalesOrderDetail sd -- INTERSECT
ON p.ProductID = sd.ProductID

SELECT DISTINCT p1.*
FROM Production.Product p1
INNER JOIN Sales.SalesOrderDetail sd
    ON p1.ProductID = sd.ProductID;


SELECT * FROM  Production.Product p1 WHERE p1.ProductID 
IN 
(SELECT p.ProductID FROM Production.Product p
INTERSECT
SELECT sd.ProductID FROM Sales.SalesOrderDetail sd)


-- Satýþý olmayan ürünleri bulalým 
-- 238 tane satýlmayan ürünümüz var.
SET STATISTICS TIME ON
SELECT * FROM  Production.Product p1 WHERE p1.ProductID 
IN 
(SELECT p.ProductID FROM Production.Product p
EXCEPT -- HARIÇ TUT
SELECT sd.ProductID FROM Sales.SalesOrderDetail sd)
SET STATISTICS TIME OFF

SET STATISTICS TIME ON
-- Eðer bu sorguyu JOIN ile yazmak istersek
SELECT DISTINCT p.* FROM Production.Product p
LEFT OUTER JOIN Sales.SalesOrderDetail sd 
ON sd.ProductID = p.ProductID
WHERE sd.ProductID IS NULL -- Sipariþ tablosundaki eþleþmeyen ürünleri çýkarmak istiyorum
SET STATISTICS TIME OFF

-- CROSS APPLY
-- Bazen sorgunun ekstra bir sutun o sorguyu ile birlikte hesaplayý döndürmemiz gerekbilir.
-- Her satýr ile eþleyecek bir harici sutun hesaplamalarýnda daha sýk tercih edilir. 


-- Sorgu: Çalýþanlarýn þuan bulunduklarý departman ile bu departmana en son hangi tarihte geçtiklerini bulan bir sorgu yazalým


-- Kullanýlacak Tablolar HumanResource.Employee
-- Person.Person özlük bilgileri
-- Person.BussinessEntity BussinessEntityID iliþkisi için
-- HumanResource.Department

SELECT  
CONCAT(p.FirstName,' ',p.LastName) [Ad Soyad],
d.Name AS [Birim],
deptHistory.StartDate AS [Son Geçiþ Tarihi]
FROM HumanResources.Employee e
JOIN Person.Person p 
ON p.BusinessEntityID = e.BusinessEntityID
CROSS APPLY( -- son çalýþýlan departman bilgisini getirecek bir sorgu
SELECT TOP 1 * FROM HumanResources.EmployeeDepartmentHistory edh
WHERE edh.BusinessEntityID = e.BusinessEntityID
ORDER BY edh.StartDate DESC
) deptHistory
JOIN HumanResources.Department d ON 
d.DepartmentID = deptHistory.DepartmentID


-- SUB QUERY VERSÝYONU

SELECT
    CONCAT(p.FirstName, ' ', p.LastName) AS [Ad Soyad],
    d.Name AS [Birim],
    deptHistory.StartDate AS [Son Geçiþ Tarihi]
FROM HumanResources.Employee e
JOIN Person.Person p
    ON p.BusinessEntityID = e.BusinessEntityID
JOIN HumanResources.EmployeeDepartmentHistory deptHistory
    ON deptHistory.BusinessEntityID = e.BusinessEntityID
    AND deptHistory.StartDate = ( -- Bazen JOIN yaparken belirli bir koþula göre JOIN yapmak için AND ifadelerinden yararlanýrýz.
        SELECT MAX(edh.StartDate)
        FROM HumanResources.EmployeeDepartmentHistory edh
        WHERE edh.BusinessEntityID = e.BusinessEntityID
    )
JOIN HumanResources.Department d
    ON d.DepartmentID = deptHistory.DepartmentID;



-- SUBQUERY'lerde ANY, EXISTS, IN, >, <, NOT IN


SELECT * FROM  Production.Product p1 WHERE p1.ProductID 
IN 
(SELECT p.ProductID FROM Production.Product p
EXCEPT -- HARIÇ TUT
SELECT sd.ProductID FROM Sales.SalesOrderDetail sd)


-- Yukarý sorgunun benzeri bu kadar uzun tutmadan NOT IN mantýðý ile SUBQuery ile de yazýlabilir.
-- salesda olmayan ürünleri getir.
SELECT * FROM Production.Product WHERE ProductID NOT IN (SELECT ProductID FROM Sales.SalesOrderDetail)

-- Ortalama Fiyatýn üstündeki ürünleri bul
-- 136 tane ortalama fiyat üstü ürün var.
SELECT * FROM Production.Product WHERE ListPrice > (SELECT AVG(p1.ListPrice) FROM Production.Product p1)

-- EN SIK KULLANILAN DÝÐER BÝR KULLANIM ÞEKLÝ ÝSE Bir tablodan dönen kayýt sonucunu baz alarak
-- rapor çalýþtýrmamýz gerekirse kullanýrýz (EXISTS)

-- Satýþ yapan çalýþanlarý ve toplam satýþ mikatýný raporlayan sorgu

SELECT
e.BusinessEntityID,
p.FirstName,
p.LastName,
(SELECT SUM(TotalDue) FROM Sales.SalesOrderHeader WHERE SalesPersonID=e.BusinessEntityID) AS Total -- Bu önerdiðimiz bir kullaným deðil bunun yerine cross apply tercih edilebilir yada JOIN ile SalesOrderHeader tablosuna baðlanýlarak totalDue okunabilir. JOIN daha mantýklýdýr.
FROM HumanResources.Employee e 
JOIN Person.Person p 
ON e.BusinessEntityID = p.BusinessEntityID
WHERE EXISTS (SELECT 1 FROM Sales.SalesOrderHeader WHERE SalesPersonID=e.BusinessEntityID) -- Bir sub query ile Joinlenmiþ sorgunun sonucunu filtreleybiliriz
-- Kullandýðýmýz bir case
ORDER BY Total DESC

-- JOIN VERSÝYONU

SELECT
    e.BusinessEntityID,
    p.FirstName,
    p.LastName,
    SUM(soh.TotalDue) AS Total
FROM HumanResources.Employee e
JOIN Person.Person p
    ON e.BusinessEntityID = p.BusinessEntityID
JOIN Sales.SalesOrderHeader soh
    ON soh.SalesPersonID = e.BusinessEntityID
GROUP BY
    e.BusinessEntityID,
    p.FirstName,
    p.LastName
HAVING SUM(soh.TotalDue) > 5080000 
-- HAVING TotalDue > 5080000
ORDER BY Total DESC;


-- KEY -> BusinessEntityID -> Her bir Kiþi için Toplam Satýþ Tutarý: 145.000
-- KEY, VALUE (SUM,COUNT,AVG)
-- HAVING kullanýrsak gruplanmýþ bir ifadenin filtrelemesi gerekir.

WITH RAPOR AS(
SELECT
    e.BusinessEntityID,
    p.FirstName,
    p.LastName,
    SUM(soh.TotalDue) AS Total
FROM HumanResources.Employee e
JOIN Person.Person p
    ON e.BusinessEntityID = p.BusinessEntityID
JOIN Sales.SalesOrderHeader soh
    ON soh.SalesPersonID = e.BusinessEntityID
GROUP BY
    e.BusinessEntityID,
    p.FirstName,
    p.LastName
)
SELECT * FROM RAPOR WHERE Total > 5080000 -- Ýkinci ifade artýk Gruplanmýþ veri üzerinden bir filreleme yapýlabilir.


-- Birden fazla duruma göre veriyi gruplamak istersek
SELECT
    e.BusinessEntityID,
    p.FirstName,
    p.LastName,
    SUM(soh.TotalDue) AS Total
FROM HumanResources.Employee e
JOIN Person.Person p
    ON e.BusinessEntityID = p.BusinessEntityID
JOIN Sales.SalesOrderHeader soh
    ON soh.SalesPersonID = e.BusinessEntityID
GROUP BY GROUPING SETS((p.FirstName,p.LastName),(e.BusinessEntityID))



-- Gruplama yaparken bazen gruplanan verilerin ara toplamlarýnada ihtiyaç var.
-- Gruplama iþlemleri yaparken ROLL UP ve CUBE gibi yapýlardan yararlanýrýz.


-- Çalýþanlarýmýzýn satýþ performanslarýný gösteren bir rapor hazýrlayacaðýmýz varsayalým
-- Her bölge için tüm kategorideki ürünlerin toplam satýþ miktarý (1.grup)
-- Her kategori için tüm yýllarýn toplamý
-- Tüm bölgelerin kategorileri ve tüm yýllarýn genel toplamý

-- SalesOrderHeader
--SalesOrderDetail
--Production.Product
-- Prouction.ProductCategory
-- Sales.SalesTerritor
-- ProductSubcategory

SELECT  
COALESCE(st.Name,'All Territories') AS Territories,
COALESCE(pc.Name,'All Categories') AS Categories,
COALESCE(CAST(YEAR(s.OrderDate) AS VARCHAR(4)),'All Years') AS Years, -- 2012-2013-2014
--st.Name,
--pc.Name,
--CAST(YEAR(s.OrderDate) AS VARCHAR(4)),
FORMAT(SUM(sd.LineTotal),'N2') AS TotalSales,
FORMAT(AVG(sd.LineTotal),'N2') AS AvgSalesPerOrder,
--FORMAT(s.OrderDate,'dd/MM/yyyy'),
COUNT(s.SalesOrderID) AS NumberOfOrder
FROM Sales.SalesOrderHeader s
JOIN Sales.SalesOrderDetail sd
ON s.SalesOrderID = sd.SalesOrderID
JOIN Production.Product p 
ON p.ProductID = sd.ProductID
JOIN Production.ProductSubcategory ps
ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc 
ON pc.ProductCategoryID =ps.ProductCategoryID
JOIN Sales.SalesTerritory st 
ON st.TerritoryID = s.TerritoryID
WHERE s.OrderDate BETWEEN '2012-01-01' AND '2014-12-31'
GROUP BY ROLLUP(st.Name,pc.Name,YEAR(s.OrderDate)) -- Her bir group için ara toplam alacak.

-- FORMAT(s.OrderDate,'dd/MM/yyyy')


--CREATE NONCLUSTERED INDEX IX_TEST
--ON [Sales].[SalesOrderHeader] ([OrderDate])
--INCLUDE ([TerritoryID])


-- ROLLUP OLMADAN YAZMAK ÝÇÝN aþaðýdaki gibi UNION ALL yapýsý kullanýrýz



-- 1. Territory + Category + Year
SELECT
    COALESCE(st.Name, 'All Territories') AS Territories,
    COALESCE(pc.Name, 'All Categories') AS Categories,
    CAST(YEAR(s.OrderDate) AS VARCHAR(4)) AS Years,
    FORMAT(SUM(sd.LineTotal), 'N2') AS TotalSales,
    FORMAT(AVG(sd.LineTotal), 'N2') AS AvgSalesPerOrder,
    COUNT(s.SalesOrderID) AS NumberOfOrder
FROM Sales.SalesOrderHeader s
JOIN Sales.SalesOrderDetail sd
    ON s.SalesOrderID = sd.SalesOrderID
JOIN Production.Product p
    ON p.ProductID = sd.ProductID
JOIN Production.ProductSubcategory ps
    ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc
    ON pc.ProductCategoryID = ps.ProductCategoryID
JOIN Sales.SalesTerritory st
    ON st.TerritoryID = s.TerritoryID
WHERE s.OrderDate >= '20120101' -- sayýsal olarak rakam gibide yazýlabilir.
  AND s.OrderDate < '20150101'
GROUP BY st.Name, pc.Name, YEAR(s.OrderDate)

UNION ALL

-- 2. Territory + Category
SELECT
    st.Name,
    pc.Name,
    'All Years',
    FORMAT(SUM(sd.LineTotal), 'N2'),
    FORMAT(AVG(sd.LineTotal), 'N2'),
    COUNT(s.SalesOrderID)
FROM Sales.SalesOrderHeader s
JOIN Sales.SalesOrderDetail sd
    ON s.SalesOrderID = sd.SalesOrderID
JOIN Production.Product p
    ON p.ProductID = sd.ProductID
JOIN Production.ProductSubcategory ps
    ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc
    ON pc.ProductCategoryID = ps.ProductCategoryID
JOIN Sales.SalesTerritory st
    ON st.TerritoryID = s.TerritoryID
WHERE s.OrderDate >= '20120101'
  AND s.OrderDate < '20150101'
GROUP BY st.Name, pc.Name

UNION ALL

-- 3. Territory
SELECT
    st.Name,
    'All Categories',
    'All Years',
    FORMAT(SUM(sd.LineTotal), 'N2'),
    FORMAT(AVG(sd.LineTotal), 'N2'),
    COUNT(s.SalesOrderID)
FROM Sales.SalesOrderHeader s
JOIN Sales.SalesOrderDetail sd
    ON s.SalesOrderID = sd.SalesOrderID
JOIN Production.Product p
    ON p.ProductID = sd.ProductID
JOIN Production.ProductSubcategory ps
    ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc
    ON pc.ProductCategoryID = ps.ProductCategoryID
JOIN Sales.SalesTerritory st
    ON st.TerritoryID = s.TerritoryID
WHERE s.OrderDate >= '20120101'
  AND s.OrderDate < '20150101'
GROUP BY st.Name

UNION ALL

-- 4. Genel toplam
SELECT
    'All Territories',
    'All Categories',
    'All Years',
    FORMAT(SUM(sd.LineTotal), 'N2'),
    FORMAT(AVG(sd.LineTotal), 'N2'),
    COUNT(s.SalesOrderID)
FROM Sales.SalesOrderHeader s
JOIN Sales.SalesOrderDetail sd
    ON s.SalesOrderID = sd.SalesOrderID
JOIN Production.Product p
    ON p.ProductID = sd.ProductID
JOIN Production.ProductSubcategory ps
    ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc
    ON pc.ProductCategoryID = ps.ProductCategoryID
JOIN Sales.SalesTerritory st
    ON st.TerritoryID = s.TerritoryID
WHERE s.OrderDate >= '20120101'
  AND s.OrderDate < '20150101';




  -- CUBE


  SELECT  
COALESCE(st.Name,'All Territories') AS Territories,
COALESCE(pc.Name,'All Categories') AS Categories,
COALESCE(CAST(YEAR(s.OrderDate) AS VARCHAR(4)),'All Years') AS Years, -- 2012-2013-2014
--st.Name,
--pc.Name,
--CAST(YEAR(s.OrderDate) AS VARCHAR(4)),
FORMAT(SUM(sd.LineTotal),'N2') AS TotalSales,
FORMAT(AVG(sd.LineTotal),'N2') AS AvgSalesPerOrder,
--FORMAT(s.OrderDate,'dd/MM/yyyy'),
COUNT(s.SalesOrderID) AS NumberOfOrder
FROM Sales.SalesOrderHeader s
JOIN Sales.SalesOrderDetail sd
ON s.SalesOrderID = sd.SalesOrderID
JOIN Production.Product p 
ON p.ProductID = sd.ProductID
JOIN Production.ProductSubcategory ps
ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc 
ON pc.ProductCategoryID =ps.ProductCategoryID
JOIN Sales.SalesTerritory st 
ON st.TerritoryID = s.TerritoryID
WHERE s.OrderDate BETWEEN '2012-01-01' AND '2014-12-31'
GROUP BY CUBE(st.Name,pc.Name,YEAR(s.OrderDate)) -- Her bir group için ara toplam alacak.

-- Cube daha detaylý ara toplam almanýzý saðlar.

-- Sadece Bölge
-- Sadece Kategori
-- Bölge Kategori
-- Bölge Yýl
-- Kategori Yýl
-- Bölge Kategori Yýl Toplamý

-- Not: Rolup Cube göre daha az maliyetlidir.

