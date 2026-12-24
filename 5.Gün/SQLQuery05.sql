-- SQL STATISTICS
-- Sutuna göre istatistik üret.
CREATE STATISTICS ST_Orders_CustomerId
    ON Sales.SalesOrderHeader(CustomerId);

-- Aşağıdaki komut ile tablodaki ilgili alanın istatistiklerini görüntüleyebiliriz
-- Bu sütun için tabloda sql nasıl bir veri dağılımı yapmıi
-- Bu sutuna bir where sorgusu atılınca yaklaşık tahmin kaç kayıt üzerinden işlem yapacağını
-- aşağıdaki bilgileri yorumlayarak karar verir. 
DBCC SHOW_STATISTICS ('Sales.SalesOrderHeader', 'ST_Orders_CustomerId');

-- İstatitikler Indexler sonucunda bozulmuş, güncelliğini kaybetmiş olabilir
-- İstatistikleri sıfırlamak için WITH FULLSCAN ile sıfırdan aynı rebuild işlemi gibi oluşturuyoruz.
-- WITH FULLSCAN; yazmak istatistiklerdeki bozulmaları düzeltiyor Sampling modda çalışıyor. 
UPDATE STATISTICS Sales.SalesOrderHeader (ST_Orders_CustomerId)
    WITH FULLSCAN;

-- Verinin %50 örneği üzerinde güncelle
UPDATE STATISTICS Sales.SalesOrderHeader (ST_Orders_CustomerId)
    WITH SAMPLE 50 PERCENT;

-- Tablodaki tüm istatistikleri günceller
UPDATE STATISTICS Sales.SalesOrderHeader;

-- EXECUTION PLAN AÇISINDA FIZIKSEL JOIN İŞLEMLERİNİN SEÇİMİNE ÖRNEK
-- 1.Örnek Indeksiz tablolar üretim HASH JOIN yapılmasını test edeceğiz.
SELECT *
INTO   TEST_PRODUCT
FROM   Production.Product;

SELECT *
INTO   TEST_CATEGORY
FROM   Production.ProductCategory;

SELECT *
INTO   TEST_SUB_CATEGORY
FROM   Production.ProductSubcategory;

SELECT *
INTO   TEST_SALES_ORDERDETAİL
FROM   Sales.SalesOrderDetail;

-- Örnek Indeksiz veri tabloları ile iilgili sorgu incelmesi
SET STATISTICS TIME ON;

SET STATISTICS IO ON;

SELECT tp.Name AS [Ürün],
       tsc.Name AS [Alt Kategori],
       tc.Name AS [Kategori]
FROM   TEST_PRODUCT AS tp
       INNER JOIN
       TEST_SUB_CATEGORY AS tsc
       ON tp.ProductSubcategoryID = tsc.ProductSubcategoryID
       INNER JOIN
       TEST_CATEGORY AS tc
       ON tc.ProductCategoryID = tsc.ProductCategoryID
       INNER JOIN
       TEST_SALES_ORDERDETAİL AS sd
       ON sd.ProductID = tp.ProductID;

SET STATISTICS TIME OFF;

SET STATISTICS IO OFF;

-- Indeksli Tablolara göre JOIN Operatör seçimi ne ? 
-- NESTED LOOP JOIN
SET STATISTICS TIME ON;

SET STATISTICS IO ON;

SELECT tp.Name AS [Ürün],
       tsc.Name AS [Alt Kategori],
       tc.Name AS [Kategori]
FROM   Production.Product AS tp
       INNER JOIN
       Production.ProductSubcategory AS tsc
       ON tp.ProductSubcategoryID = tsc.ProductSubcategoryID
       INNER JOIN
       Production.ProductCategory AS tc
       ON tc.ProductCategoryID = tsc.ProductCategoryID
       INNER JOIN
       Sales.SalesOrderDetail AS sd
       ON sd.ProductID = tp.ProductID;

SET STATISTICS TIME OFF;

SET STATISTICS IO OFF;

-- Product, ProductCategory, ProductSubcategory INNER JOIN tabloları az kayda sahip fakat 
-- SalesOrderDetail tablosu çok kayda sahip SQL tercihi NESTED LOOP Operatörü
SELECT *
FROM   Sales.SalesOrderDetail;

-- MERGE JOIN
SET STATISTICS IO ON;

SET STATISTICS TIME ON;

SELECT   soh.SalesOrderID,
         soh.OrderDate,
         sod.ProductID,
         sod.OrderQty,
         sod.UnitPrice
FROM     Sales.SalesOrderHeader AS soh
         INNER JOIN
         Sales.SalesOrderDetail AS sod
         ON soh.SalesOrderID = sod.SalesOrderID
ORDER BY soh.SalesOrderID; -- Join kolonuyla aynı sırada sonuç istiyoruz

SET STATISTICS IO OFF;

SET STATISTICS TIME OFF;

SELECT *
FROM   Sales.SalesOrderHeader; -- 31,465 kayıt

SELECT *
FROM   Sales.SalesOrderDetail; -- 121.317 kayıt

-- İkiside 10000 üzeri kayda sahip iki tabloyu birleştirerken bu sefer operatör seçimi 
-- küçük büyük tablo ayrımına giremeyip MERGE JOIN tercih eder.
-- Senaryo aynı veri seti üzerinde where koşulu top gibi veri seçim koşulu yaparsak
-- SQL merge join yerine, join seçimini nested loop yapar
SET STATISTICS IO ON;

SET STATISTICS TIME ON;

SELECT   TOP 10 soh.SalesOrderID,
                soh.OrderDate,
                sod.ProductID,
                sod.OrderQty,
                sod.UnitPrice
FROM     Sales.SalesOrderHeader AS soh
         INNER JOIN
         Sales.SalesOrderDetail AS sod
         ON soh.SalesOrderID = sod.SalesOrderID
ORDER BY soh.SalesOrderID; -- Join kolonuyla aynı sırada sonuç istiyoruz

SET STATISTICS IO OFF;

SET STATISTICS TIME OFF;

-- SORGULARI YAZARKEN SARGABLE olması için -> Tablo üzerindeki indekleri köreltmeden optimize sorgular yazmamız gerekir.
-- Buna SarGABLE SORGU NEDİR.
-- NON SARGABLE SORGU ÖRNEKLERİ
-- 1. Koşul WHERE ifadesinde sonra bir Function çalıştırma sorgu maliyetini artırır. Kullanmamaya özen gösterelim
SELECT FirstName,
       LastName
FROM   Person.Person
WHERE  UPPER(LastName) = 'Abercrombie';

SELECT FirstName,
       LastName
FROM   Person.Person
WHERE  LastName = 'Abercrombie';

-- 2 Örnek
SELECT *
FROM   Sales.SalesOrderHeader AS s
WHERE  YEAR(s.OrderDate) = 2011;

SELECT *
FROM   Sales.SalesOrderHeader AS s
WHERE  OrderDate BETWEEN '2011-01-01' AND '2011-12-31';

SELECT *
FROM   Sales.SalesOrderHeader AS s
WHERE  OrderDate BETWEEN '20110101' AND '20111231';

-- AND veya BETWEEN aynı planı döndürür
SELECT *
FROM   Sales.SalesOrderHeader
WHERE  OrderDate >= '20110101'
       AND OrderDate < '20120101';

-- IMPLICIT CONVERSION
-- SELECT * Ifadelerde genel olarak implicit conversion uyarısı alarız neden SicilNo, TcNo, OrderNumber gibi alanlar. Select * from sorgularında CHAR tipinde değil INT,BIGINT tiplerdeymiş işlem yapılabiliyor bu sebeple bu uyarı oluşuyor
-- WHERE ifadesinden sonra sorgulanacak alan eğer NVARCHAR gibi metinsel tipte bir alan ise N'İfade' şeklinde sorgulamaya özen gösterelim.
SELECT *
FROM   HumanResources.Employee
WHERE  NationalIDNumber = 811994146;

SELECT *
FROM   HumanResources.Employee
WHERE  NationalIDNumber = N'811994146';

-- Aşağıdaki istisna ID alanları Identity veya INT,BIGINT gibi sayısal veri tipleri ile tanımlanınca implicit conversion uyarısı almayız.
SELECT s.SalesOrderID,
       s.OrderDate
FROM   Sales.SalesOrderHeader AS s
WHERE  SalesOrderID = 43659;

-- 3. Senaryo Sutun üzerinde kriterli bir hesaplama işlemi yaptırmak (Nadir durumlarda başvuruluyor)
-- WHERE ifadesinde sutunda hesaplama yaparak sorgu yapmak sorgu performansına olumsuz etkisi olur.
-- HESAPLAMA SUTUN üzerindeki alana göre yapılmamalı
SELECT *
FROM   Sales.SalesOrderDetail AS sd
WHERE  sd.OrderQty + 10 > 50;

-- DOĞRU KULLANIM
-- STORE PROC içerisinde genel bu tarz sorguları kullanırız
DECLARE @MinStockThresh AS INT;

SET @MinStockThresh = 50;

SELECT *
FROM   Sales.SalesOrderDetail AS sd
WHERE  sd.OrderQty > @MinStockThresh - 10;

-- İkinci Örnek (Yanlış Kullanım) ->  UnitPrice * OrderQty çarpımından kriter uygulanmış
SELECT *
FROM   Sales.SalesOrderDetail
WHERE  UnitPrice * OrderQty > 1000;

-- Yukarıda CTE üzerinde hesaplayı
-- aşağıda where ile sorgulayabiliriz
WITH   RAPOR
AS     (SELECT *,
               s.UnitPrice * s.OrderQty AS [BirimFiyat]
        FROM   Sales.SalesOrderDetail AS s)
SELECT *
FROM   RAPOR AS r
WHERE  r.[BirimFiyat] > 1000;

-- OR ve UNION ALL Karşılaştırması
-- Mantık nereden geliyor OR ifadesinden dolayı hem CustomerID SalesPersonID gibi iki farklı alana göre where sorgusu çalıştığı için indekleri köreltiyor ama union ayrı ayrı hem customerID hemde SalesPersonID için ayrı sorgu sonucu döndürüp birlşetirdiği için, concetanation işlemleri her zaman filtere sort işlemlerinde daha az maliyetli olduğu için daha performaslı bir sorgu oluştu.
-- OR %70 maliyetin 
-- UNION ALL %30 maliyet çıktısı oldu.
-- NON SARGABLE SORGU
WITH   Rapor1
AS     (SELECT *
        FROM   Sales.SalesOrderHeader
        WHERE  CustomerID = 11000
               OR SalesPersonID = 276)
SELECT *
FROM   Rapor1;


GO
-- SARGABLE SORGU
WITH   Rapor2
AS     (SELECT SalesOrderID,
               CustomerID
        FROM   Sales.SalesOrderHeader
        WHERE  CustomerID = 11000
        UNION ALL
        SELECT SalesOrderID,
               CustomerID
        FROM   Sales.SalesOrderHeader
        WHERE  SalesPersonID = 276)
SELECT *
FROM   Rapor2;

-- SQL Serverda oluşan kilitleri sorgulamak için kullanılan bir sistem view
SELECT   request_session_id, -- Kilidi alan session
         resource_type, -- Kilitlenen nesne türü (ROW,Page,Database,Table (OBJECT))
         resource_description,
         request_mode, -- Kilit modu (S, X, U, IS, IX, SIX...)
         request_status -- GRANT veya WAIT
FROM     sys.dm_tran_locks
ORDER BY request_session_id;

-- BLOCKING VE DEADLOCK ÖRNEKLERİ
ALTER DATABASE AdventureWorks2019
    SET READ_COMMITTED_SNAPSHOT OFF 
    WITH ROLLBACK IMMEDIATE;

SELECT name AS DatabaseName,
       is_read_committed_snapshot_on AS RCSI_Status
FROM   sys.databases
WHERE  name = 'AdventureWorks2019';

-- Yukarıdaki script ile veritabanının normal default çalışma seviyesine dönmesi sağlandı. 
-- Default transaction seviyesi READ COMMITED olduğu için S, bir X değerinin COMMIT yada ROLLBACK olmasını bekler
-- Eğer SELECT sorgularında WITH NO LOCK atarsak bu durumda S, X beklemez ama yanlış okuma DIRTY READ yapabilir.
-- SESSION A
-- Aşağıdaki kodu çalıştırdıktan sonra SESSION B çalışıtır. Commitlenmemiş veri okunacak. SONRA SESSION A için 
-- rolback yap -> yanlış veri okuduğunu göreceksin.
-- Deneme yaparken 2 farklı pencerede test edelim.
BEGIN TRANSACTION;

UPDATE Production.Product
SET    ListPrice = 450 -- Fiyatı yanlışlıkla 1 dolara düşürdü!
WHERE  ProductID = 707;

-- DİKKAT: COMMIT veya ROLLBACK yapmadık. 
-- Bu veri şu an sadece bu işlemin "hafızasında" ve loglarda. 
-- Veritabanına kalıcı olarak yazılmadı.
WAITFOR DELAY '00:00:10'; -- 10 saniye vaktin var!

-- COMMIT TRAN -- (Okuma işlemi X lock beklemesini sebebi transaction açık kaldı 10 sn'lik bu durumda okuma için bekledik)
ROLLBACK;

-- Deafult olarak veri tabanında RCSI özelliği kapalıdır. 
-- AdventureWorks2019 backup alırken peformans amaçlı bu özelliği açık bırakarak, okuma işlemlerinde bloklama durumlarını
-- ortadan kaldırmışlar.
-- Not: Birçok E-Ticaret veritabanında bu RCSI özelliği açık bırakılıyor. 
-- SESSION B
SELECT *
FROM   Production.Product
--WITH (NOLOCK)
WHERE  ProductID = 707;

-- READ UNCOMMITED BİR SORGU ÖRNEĞİ
-- Burada ilgili kayıt üzerinde X kilidi olsa dahi bekleme yapılmaz.
-- Başımıza gelecek olay eğer ilgili X lock rollback olursa bizim okuduğumuz ListPrice değeri yanlış olur. (Dirty Read) yapmış oluruz.
SELECT *
FROM   Production.Product WITH (NOLOCK) -- Kilitlerden bağımsız select yapmak istiyorum -- READ UNCOMMITED Seviyesine alır.
WHERE  ProductID = 707;

-- Transaction başında update edilen değer 450 iken transaction rollback sonrasında aslında 350 değerini okumamız gerekirdi
-- ama biz  o an transaction bitmesini beklemek için with no lock yazdığımız için 350 yerine 450 okuduk.
--- DEAD LOCK Örneği
-- SESSION A Bu Session kurban seçilebilir yada işlemi sadece bu gerçekleştirebilir
SELECT *
FROM   Production.Product
WHERE  ProductID = 1;

BEGIN TRANSACTION;

-- Önce ProductID = 1 kaydını kilitle
UPDATE Production.Product
SET    ListPrice = ListPrice + 1
WHERE  ProductID = 1;

WAITFOR DELAY '00:00:10';

-- Sonra ProductID = 2 kaydını güncelle
UPDATE Production.Product
SET    ListPrice = ListPrice + 1
WHERE  ProductID = 2;

COMMIT TRANSACTION;

-- SESSION B -- Bu Session kurban seçilebilir yada işlemi sadece bu gerçekleştirebilir
BEGIN TRANSACTION;

-- Önce ProductID = 2 kaydını kilitle
UPDATE Production.Product
SET    ListPrice = ListPrice + 2
WHERE  ProductID = 2;

WAITFOR DELAY '00:00:10';

-- Sonra ProductID = 1 kaydını güncelle
UPDATE Production.Product
SET    ListPrice = ListPrice + 2
WHERE  ProductID = 1;

COMMIT TRANSACTION;

-- Deadlock durumlarında Deadlock olan sorguları yakalamak için EXTENDED EVENT kullanırız
SELECT   XEvent.value('(event/@timestamp)[1]', 'DATETIME2') AS DeadlockDate,
         XEvent.value('(event/data/value/deadlock/process-list/process/@spid)[1]', 'INT') AS VictimSPID,
         XEvent.query('(event/data/value/deadlock)[1]') AS DeadlockGraph
FROM     (SELECT CAST (event_data AS XML) AS XEvent
          FROM   sys.fn_xe_file_target_read_file('system_health*.xel', NULL, NULL, NULL)) AS XE
WHERE    XEvent.value('(event/@name)[1]', 'VARCHAR(100)') = 'xml_deadlock_report'
ORDER BY DeadlockDate DESC;

-- RCSI Özellğini açtık (READ COMMITED SNAPSHOT ISOLATION)
-- RCSI Database seviyesinde açılır. Diğer izolasyon seviyerleri process seviyesin SET TRANSACTION ISOLATION LEVEL (SNAPSHOT,READ COMMITED, READ UNCOMMITED, REPEATABLE READ, SERIALIZABLE)
ALTER DATABASE AdventureWorks2019
    SET READ_COMMITTED_SNAPSHOT ON 
    WITH ROLLBACK IMMEDIATE;

-- Açıktan sonra test edelim aktif mi
SELECT name AS DatabaseName,
       is_read_committed_snapshot_on AS RCSI_Status
FROM   sys.databases
WHERE  name = 'AdventureWorks2019';

--SESSION A
SELECT ListPrice
FROM   Production.Product
WHERE  ProductID = 707;

BEGIN TRANSACTION;

UPDATE Production.Product
SET    ListPrice = 450 -- Fiyatı yanlışlıkla 1 dolara düşürdü!
WHERE  ProductID = 707;

-- DİKKAT: COMMIT veya ROLLBACK yapmadık. 
-- Bu veri şu an sadece bu işlemin "hafızasında" ve loglarda. 
-- Veritabanına kalıcı olarak yazılmadı.
WAITFOR DELAY '00:00:10'; -- 10 saniye vaktin var!

-- COMMIT TRAN -- (Okuma işlemi X lock beklemesini sebebi transaction açık kaldı 10 sn'lik bu durumda okuma için bekledik)
COMMIT TRANSACTION;

SELECT *
FROM   Production.Product
--WITH (NOLOCK)
WHERE  ProductID = 707;

-- SNAPSHOT ISOLATION VERİTABANI DÜZEYİNDE AÇMAK İÇİN SCRİPT
ALTER DATABASE AdventureWorks2022
    SET ALLOW_SNAPSHOT_ISOLATION ON;

-- Önerilerin işlem düzeyinde yapmak
-- Önerilen Örnek bir kod
--SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
-- BEGIN TRANSACTION;
--SELECT Balance FROM Accounts WHERE AccountId = 100;
-- WAITFOR DELAY '00:00:10';
-- SELECT Balance FROM Accounts WHERE AccountId = 100;
--COMMIT;
-- ROW VERSION nerede saklanıyor
SELECT   DB_NAME(database_id) AS DatabaseName,
         reserved_page_count,
         reserved_space_kb
FROM     sys.dm_tran_version_store_space_usage
ORDER BY reserved_space_kb DESC;