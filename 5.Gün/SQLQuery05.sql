-- SQL STATISTICS



-- Sutuna göre istatistik üret.
CREATE STATISTICS ST_Orders_CustomerId
ON Sales.SalesOrderHeader (CustomerId)


-- Aþaðýdaki komut ile tablodaki ilgili alanýn istatistiklerini görüntüleyebiliriz
-- Bu sütun için tabloda sql nasýl bir veri daðýlýmý yapmýi
-- Bu sutuna bir where sorgusu atýlýnca yaklaþýk tahmin kaç kayýt üzerinden iþlem yapacaðýný
-- aþaðýdaki bilgileri yorumlayarak karar verir. 

DBCC SHOW_STATISTICS
(
    'Sales.SalesOrderHeader',
    'ST_Orders_CustomerId'
);

-- Ýstatitikler Indexler sonucunda bozulmuþ, güncelliðini kaybetmiþ olabilir
-- Ýstatistikleri sýfýrlamak için WITH FULLSCAN ile sýfýrdan ayný rebuild iþlemi gibi oluþturuyoruz.
-- WITH FULLSCAN; yazmak istatistiklerdeki bozulmalarý düzeltiyor Sampling modda çalýþýyor. 
UPDATE STATISTICS Sales.SalesOrderHeader ST_Orders_CustomerId
WITH FULLSCAN;

-- Verinin %50 örneði üzerinde güncelle
UPDATE STATISTICS Sales.SalesOrderHeader ST_Orders_CustomerId
WITH SAMPLE 50 PERCENT;

-- Tablodaki tüm istatistikleri günceller
UPDATE STATISTICS Sales.SalesOrderHeader;


-- EXECUTION PLAN AÇISINDA FIZIKSEL JOIN ÝÞLEMLERÝNÝN SEÇÝMÝNE ÖRNEK

-- 1.Örnek Indeksiz tablolar üretim HASH JOIN yapýlmasýný test edeceðiz.
SELECT * INTO TEST_PRODUCT FROM Production.Product
SELECT * INTO TEST_CATEGORY FROM Production.ProductCategory
SELECT * INTO TEST_SUB_CATEGORY FROM Production.ProductSubcategory
SELECT * INTO TEST_SALES_ORDERDETAÝL FROM Sales.SalesOrderDetail


-- Örnek Indeksiz veri tablolarý ile iilgili sorgu incelmesi


SET STATISTICS TIME ON
SET STATISTICS IO ON
SELECT 
tp.Name [Ürün]
,tsc.Name [Alt Kategori],
tc.Name [Kategori] 
FROM TEST_PRODUCT tp 
INNER JOIN TEST_SUB_CATEGORY tsc 
ON tp.ProductSubcategoryID = tsc.ProductSubcategoryID
INNER JOIN TEST_CATEGORY tc
ON tc.ProductCategoryID = tsc.ProductCategoryID
INNER JOIN TEST_SALES_ORDERDETAÝL sd 
ON sd.ProductID = tp.ProductID
SET STATISTICS TIME OFF
SET STATISTICS IO OFF


-- Indeksli Tablolara göre JOIN Operatör seçimi ne ? 
SET STATISTICS TIME ON
SET STATISTICS IO ON
SELECT 
tp.Name [Ürün]
,tsc.Name [Alt Kategori],
tc.Name [Kategori] 
FROM Production.Product tp 
INNER JOIN Production.ProductSubcategory tsc 
ON tp.ProductSubcategoryID = tsc.ProductSubcategoryID
INNER JOIN Production.ProductCategory tc
ON tc.ProductCategoryID = tsc.ProductCategoryID
INNER JOIN Sales.SalesOrderDetail sd 
ON sd.ProductID = tp.ProductID
SET STATISTICS TIME OFF
SET STATISTICS IO OFF





