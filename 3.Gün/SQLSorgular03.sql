
-- TABLE VALUED FUNCTIONS

GO
SELECT * FROM dbo.vCustomerSpending WHERE CustomerID=22814
SELECT * FROM dbo.vCustomerSpending WHERE CustomerID=28387

-- var query = SELECT * FROM dbo.vCustomerSpending WHERE @CustomerId
-- var params = SqlParameters.add(@CustomerId,22814);
-- SqlCommand.execute(query,params);

-- SELECT * FROM dbo.vCustomerSpending + '@CustomerId' +  -> SQL Injection açýk
-- Store Procedure ve Funtions parametrik çalýþýr SQL Injection karþý korumalýdýr. 

-- Inline Table-Valued Function (iTVF)

GO
CREATE OR ALTER FUNCTION ufnGetCustomerSpending(@CustomerID INT)
RETURNS TABLE
	RETURN SELECT * FROM dbo.vCustomerSpending WHERE CustomerID=@CustomerID

SELECT * FROM ufnGetCustomerSpending(22814)
SELECT * FROM ufnGetCustomerSpending(28387)

-- Eðer sonuc bir SELECt iþlemi ise ve parametrik çalýþacaksa Table Valued Function öneririz


-- Table Valued Genelde Birden fazla tablonun joinlendiði ve aramak filtrelemek amaçlý
-- kullanýldýðý durumlarda sýklýkla tercih edilir.

-- [HumanResources].[Employee] -- Çalýþan
-- [Person].[Person] -- Kiþi Özlük bilgileri
-- [Purchasing].[Vendor] -- Tedarikçi
-- [Person].[BusinessEntityContact] -- Çalýþan kiþi veya tedarikçiye ait iletiþim bilgileri, Maðaza
-- [Sales].[Store] -- Maðaza
-- [Person].ContactType -- Ýletiþim Tipi --Assistant Sales Agent, -- Accounting Manager
-- BussinessEntityID

-- Bir kiþini BussinessEntityID göre O kiþini BussinessEntity Type, FirstName, LastName, JobTitle rapor olarak görüntülemek isityoruz.
-- Sorun þu: Genelleþtirme yapýldýðý bir çok tablodan bunu sorgulamamýz lazým
-- Çýktý olarak ise ufnGetBussinessContactInfo(BussinessEntityID:10110);

-- Multi-Statement Table-Valued Function (MSTVF)

GO
CREATE OR ALTER FUNCTION dbo.ufnGetBussinessContactInfo(@BussinessEntityID INT)
RETURNS @table TABLE (
[BussinessEntityID] INT NOT NULL,
[FirstName] NVARCHAR(50) NULL,
[LastName] NVARCHAR(50) NULL,
[JobTitle] NVARCHAR(50) NULL,
[BussinessEntityType] NVARCHAR(50) NULL
)
WITH SCHEMABINDING
AS
BEGIN

   IF @BussinessEntityID IS NOT NULL
     BEGIN
	    -- Sorgu sonucu
		-- Kayýt Bulundu

		-- Bu bir çalýþan mý ? 
		IF EXISTS(SELECT * FROM HumanResources.Employee e WHERE e.BusinessEntityID = @BussinessEntityID) 
		BEGIN
		  INSERT INTO @table SELECT 
		  e.BusinessEntityID,
		  p.FirstName,
		  p.LastName,
		  e.JobTitle, 
		 'Çalýþan' 
		  FROM HumanResources.Employee e 
		  INNER JOIN Person.Person p 
		  ON e.BusinessEntityID = p.BusinessEntityID
		  WHERE e.BusinessEntityID = @BussinessEntityID 
		END
		-- Sales.Store Contact
		ELSE IF EXISTS(SELECT * FROM Sales.Store s 
		INNER JOIN Person.BusinessEntityContact be
		ON be.BusinessEntityID = s.BusinessEntityID
		WHERE be.BusinessEntityID = @BussinessEntityID
		)
		BEGIN
		   INSERT INTO @table SELECT 
		  pe.BusinessEntityID,
		  p.FirstName,
		  p.LastName,
		  pc.Name,  -- Contact Name
		 'Maðaza Kontaðý' 
		  FROM Person.BusinessEntityContact pe 
		  INNER JOIN Person.Person p 
		  ON pe.PersonID = p.BusinessEntityID
		  INNER JOIN Person.ContactType pc
		  ON pc.ContactTypeID =  pe.ContactTypeID
		  WHERE pe.BusinessEntityID = @BussinessEntityID

		END

	 END
   

   RETURN;

END

-- Vendor ve Person tablolarýndan da contact bilgisini arýyabilirdik eklemedik.
-- Homerwork: Bu iki tabloyuda ayný kod standartýnda ekleyelim.

GO
SELECT * FROM dbo.ufnGetBussinessContactInfo(296) -- Sales Contact
SELECT * FROM dbo.ufnGetBussinessContactInfo(1) -- Employee Contact

SELECT * FROM Person.ContactType

SELECT * FROM Sales.Store s 
		INNER JOIN Person.BusinessEntityContact be
		ON be.BusinessEntityID = s.BusinessEntityID
		WHERE be.BusinessEntityID = 296



-- STORE PROCEDURE ---
-- Parametrik çalýþmasý select sorgularýnda da tercih edilmesi, SQL Injection kapalý olmasý gibi durumlarda functionlar ile benzerlik gösterir. Ama Store Procure içerisinde sadece SELECT iþlemleri yapýlmaz. Kontrollü bir þekilde INSERT, UPDATE,DELETE iþlemleri içinde kullanýrýz. VE Eðer iþlem bir bütün olarak birden fazla tabloya kayýt almamýzý gerektirse TRANSACTION ile birlikte kullanýrýz.

-- NORMAL IN MEMORY Versiyonda Native Compile olmayan store procedurelerda SCHEMABINDING desteði view ve functionlardaki gibi yok.

GO
CREATE OR ALTER PROCEDURE dbo.spGetBussinessContactInfo(@BussinessEntityID INT)
AS
BEGIN

 SET NOCOUNT ON; -- Eðer procedure içinde select yapýlacaksa kaç adet kayýt döndürðünü hesaplamasýna gerek yok

 DECLARE @table TABLE(
 [BussinessEntityID] INT NOT NULL,
 [FirstName] NVARCHAR(50) NULL,
 [LastName] NVARCHAR(50) NULL,
 [JobTitle] NVARCHAR(50) NULL,
 [BussinessEntityType] NVARCHAR(50) NULL
 )


 IF @BussinessEntityID IS NOT NULL
 BEGIN

		IF EXISTS(SELECT * FROM HumanResources.Employee e WHERE e.BusinessEntityID = @BussinessEntityID) 
		BEGIN
		  INSERT INTO @table SELECT 
		  e.BusinessEntityID,
		  p.FirstName,
		  p.LastName,
		  e.JobTitle, 
		 'Çalýþan' 
		  FROM HumanResources.Employee e 
		  INNER JOIN Person.Person p 
		  ON e.BusinessEntityID = p.BusinessEntityID
		  WHERE e.BusinessEntityID = @BussinessEntityID 
		END
		-- Sales.Store Contact
		ELSE IF EXISTS(SELECT * FROM Sales.Store s 
		INNER JOIN Person.BusinessEntityContact be
		ON be.BusinessEntityID = s.BusinessEntityID
		WHERE be.BusinessEntityID = @BussinessEntityID
		)
		BEGIN
		   INSERT INTO @table SELECT 
		  pe.BusinessEntityID,
		  p.FirstName,
		  p.LastName,
		  pc.Name,  -- Contact Name
		 'Maðaza Kontaðý' 
		  FROM Person.BusinessEntityContact pe 
		  INNER JOIN Person.Person p 
		  ON pe.PersonID = p.BusinessEntityID
		  INNER JOIN Person.ContactType pc
		  ON pc.ContactTypeID =  pe.ContactTypeID
		  WHERE pe.BusinessEntityID = @BussinessEntityID
		END
 END

 -- RESULT DÖNDÜRME
 SELECT * FROM @table

END

-- Store Procedure çaðýrma þekli

EXECUTE dbo.spGetBussinessContactInfo 296
EXEC dbo.spGetBussinessContactInfo @BussinessEntityID=1
SELECT * FROM dbo.ufnGetBussinessContactInfo(296) --INNER JOIN  -- JOIN ile kullanýlabilir


-- STORE PROC içerisinde veritabaný ile ilgili belirli hesaplamalar yapýp bunu baþka bir store procedure içererisine çýktý olarak OUTPUT olarak gönderebiliriz.

-- Senaryo: Bir ürünün Þimdiye kadar olan toplam satýþ adetini ve Bu satýþlardan elde edilen toplam tutarlarý
-- hesaplayan bir store procedure yapalým.
-- Baþka bir store Procedure ise bu hazýrladýðýmýz procedure çaðýrarak belirli bir kontrol iþlemi yapsýn.


GO
CREATE OR ALTER PROC dbo.spGetProductSalesInfo(
@ProductID INT,
@TotalQuantity INT OUTPUT, -- Toplam kaç adet satýlmýþ
@TotalRevenue DECIMAL(16,2) OUTPUT) -- Ne kadar hasýlat olmuþ
AS
BEGIN
    SELECT 
	@TotalQuantity =  SUM(sd.OrderQty),
	@TotalRevenue = SUM(sd.UnitPrice) 
	FROM Sales.SalesOrderDetail sd WHERE sd.ProductID = @ProductID

	PRINT @TotalQuantity
	PRINT @TotalRevenue

END


DROP TABLE IF EXISTS ProductSalesReport

GO
CREATE TABLE ProductSalesReport(
 ID INT IDENTITY(1,1) PRIMARY KEY, 
 ProductID INT NOT NULL,
 CreatedAt DATE NOT NULL  DEFAULT GETDATE(),
 TotalQuantity DECIMAL(16,2) NOT NULL,
 TotalRevenue DECIMAL(16,2) NOT NULL,
)


-- Rapor olarak eski kaydý güncelle yeni varsa tabloya ekle
GO
CREATE OR ALTER PROC dbo.spProductSalesReport(@ProductID INT)
AS
BEGIN
-- 2.aþama store procedure içindeki deðerleri dýþarý çýkararak, baþka bir store procedure ile süreci devam ettireceðiz.
DECLARE @TQ INT
DECLARE @TR DECIMAL(16,2)

-- FIND edip ilgili rapor bilgilerini getiren store proc 
EXEC dbo.spGetProductSalesInfo @ProductID,@TQ OUTPUT,@TR OUTPUT
SELECT @TQ,@TR

IF(@TQ IS NULL OR @TR IS NULL) -- Satýþý olmayan ürün
BEGIN
 PRINT 'Satýþý olmayan ürün' + CAST(@ProductID AS VARCHAR(10))
 RETURN;
END

IF NOT EXISTS(SELECT * FROM ProductSalesReport WHERE ProductID=@ProductID) 
BEGIN
   PRINT 'INSERT' 
   -- Kayýt yok
   INSERT INTO ProductSalesReport(ProductID,TotalQuantity,TotalRevenue) VALUES(@ProductID,@TQ,@TR)
END
ELSE
BEGIN
   -- Kayýt varsa 
   PRINT 'UPDATE'
   UPDATE ProductSalesReport SET TotalQuantity=@TQ,TotalRevenue=@TR WHERE ProductID=@ProductID
END
END


EXEC dbo.spProductSalesReport 767
SELECT * FROM ProductSalesReport

SELECT * FROM Sales.SalesOrderDetail sd


---- STORE PROC WITH TRANSACTION

-- Senaryo: Bir sipariþ sürecini ele almak istiyoruz
-- Sepetteki ürünleri sipariþe dönüþtüreceðiz

-- Bu senaryoda etkilenecek olan tablolar.
-- 1  Sales.ShoppingCartItem tablosuna sipariþ edilen ürünleri almamýz lazým
-- 2. Sales.SalesOrderHeader tablosuna kayýt atmamýz lazým
-- 3. Sales.SalesOrderDetail tablosuna kayýt atmamýz lazým
-- 4. Ürünün stok bilgileri için Production.ProductInventory tablosunda envanter adeti düþürmemiz lazým
-- 5. Ýþlem sonrasý Sepeti silmemiz lazým


-- 20621 Örnek olmasý açýsýnda bu cartId kullanalým.

-- Store Proc Hazýrlýðý

GO
CREATE TABLE Products(
ID INT IDENTITY(1,1) PRIMARY KEY NOT NULL,
ProductName NVARCHAR(50) NOT NULL,
UnitPrice DECIMAL(16,2) NOT NULL,
Stock INT NOT NULL -- Stok güncellleme yapacaðýz sipariþ sonrasý
)

GO
INSERT INTO Products (ProductName, UnitPrice, Stock)
VALUES
(N'Laptop', 35000.00, 25),
(N'Mouse', 450.00, 100),
(N'Keyboard', 1200.00, 75),
(N'Monitor', 8500.00, 30),
(N'Headset', 1800.00, 60),
(N'Webcam', 2200.00, 40),
(N'USB Flash Disk', 350.00, 150),
(N'External SSD', 4500.00, 35),
(N'Gaming Chair', 9500.00, 15),
(N'Mechanical Keyboard', 2800.00, 45);

SELECT * FROM Products

GO
CREATE TABLE ShoppingOrders(
OrderID INT IDENTITY(1000,100) PRIMARY KEY NOT NULL,
OrderDate DATE NOT NULL DEFAULT GETDATE(),
Customer NVARCHAR(20) NOT NULL,
SubTotal DECIMAL(16,2) 
)

DROP TABLE IF EXISTS ShoppingOrderLines

GO
CREATE TABLE ShoppingOrderLines(
ID INT IDENTITY(1,1) PRIMARY KEY NOT NULL,
OrderID INT NOT NULL,
Quantity INT NOT NULL,
Price DECIMAL(16,2) NOT NULL,
LineTotal AS (Quantity * Price), -- Computed Columns
ProductID INT NOT NULL,
ShoppingCartID NVARCHAR(50) NOT NULL
)



-- Tablolar arasýnda 1 to N iliþki tanýmý
GO
ALTER TABLE ShoppingOrderLines
ADD CONSTRAINT FK_ShoppingOrderLines_ShoppingOrders
FOREIGN KEY (OrderID)
REFERENCES ShoppingOrders(OrderID);


-- ALÝ 18.12.2026 Fiþ Tutar (Sub Total) 170
-- 1 nolu üründen 3 adet adet baþý 15 liradan toplam 45 liralýk iþlem yaptý
-- 2 nolu üründen 5 adet adet baþý 25 liradan toplam 125 liralýk iþlem yaptý

-- CARTID: 20621 Test için

-- NOT: Kodda TRY CATCH Bloklarý kullanýlmadýðýnda RAISEERROR hata verir ama alt satýrdaki kodalara ait transactionlarý kesmez

GO
CREATE OR ALTER PROC dbo.spSubmitOrder(@CartID INT, @Customer NVARCHAR(50))
AS
BEGIN
-- MSSQL de siz iþlem bazlý belirlemediðiniz sürece TRANSACTION ISOLATION LEVEL READ COMMITED olarak kullanýlýr
-- COMMITLENMEDEN Transaction bitmeden okumayý SQL sýraya alýr bir bloke olma durumu oluþur. Bunun sebebi ise eþ zamanlýlýk gerektiren iþlemlerde Dirty Read kirli okuma durumunun ortadan kaldýrýlmasýdýr. Bu iþlem için READ COMMITED býrakmamýzýn sebebi bazý eþ zamanlýlýk sorunlarýna yol açmaya müsait olmasýdýr. 

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE; -- Eþ zamanlý iþlemlerde bu store proc içerisindeki transaction boyunca kilitli olan kayýtlarý diðer eþ zamanlý isteklere ait transactionlar beklesin diyoruz. Performans noktasýnda bu iþlemi yapmak sql iþlemleri kuyruklamasýna sebebiyet verir ama herhangi bir hatalý okuma, commitlenmeyen kayýtlara ulaþma, update conflict gibi hata durumlarý ile karþýlaþma ihtimalimiz olmaz.

BEGIN TRY -- HATANIN Algýlanýp iþlemin kesilmesi için methodda çýkmak için kullanýlýr.
BEGIN TRANSACTION
  
   DECLARE @OrderID INT

   -- Order Insert
   INSERT INTO ShoppingOrders(Customer) VALUES(@Customer)
   SET @OrderID= @@IDENTITY -- Order tablosuna yapýlan son ID deðerini okumak için @@Identity function ile sistemin ürettiði ID deðerini otomatik okuruz.
   -- Otomatik sistem tarafýndan girildiði için okuduðumu ise ShoppingOrderLines OrderID olarak ekletmem lazým
   -- Sepet Bilgilerini getir.


   -- Sepetteki verilerin toplu insertü 
    INSERT INTO ShoppingOrderLines(OrderID,Quantity,Price) SELECT @OrderID,s.Quantity,p.UnitPrice  
	FROM Sales.ShoppingCartItem s 
	JOIN Products -- Ürüne ait fiyat bilgisi sepette olmadýðý için bunu products tablomuza joinleyerek yaptýk
	p ON p.ID = s.ProductID 
	WHERE ShoppingCartID=@CartID

	-- RAISERROR('Hata oluþtu!', 16, 1); -- Çalýþma anýnda runtime kullanýcý kaynaklý sistem kaynaklý beklemedik bir hata store proc iþini kesebilir. Burada kod artýk catch bloðuna düþer.

   -- Ürünün stoðunu güncelle
   -- Sepetteki ürünlerin adetleri kadar güncelleme yaptýk
   UPDATE P SET P.Stock = P.Stock - SCI.Quantity FROM Products P INNER JOIN Sales.ShoppingCartItem SCI
    ON P.ID = SCI.ProductID WHERE SCI.ShoppingCartID = @CartID;

	-- Sepet Bilgilerini temizle
	DELETE FROM Sales.ShoppingCartItem WHERE ShoppingCartID=@CartID

	COMMIT TRANSACTION -- Hata yoksa tüm iþlemleri commitler
END TRY
BEGIN CATCH

  IF @@TRANCOUNT > 0 -- açýk kalan commitlenmiþ transactionlar var
  BEGIN
   PRINT 'Hata meydana geldi'
   ROLLBACK TRANSACTION
  END

END CATCH
END

SELECT * FROM Sales.ShoppingCartItem -- Quantity ->   3 (22), 4 (96), 7 (68)  
SELECT * FROM Products  WHERE ID IN (1,2,3) -- Stok -> 25, 100, 75 
EXEC dbo.spSubmitOrder @CartID=20621,@Customer='Ali';


-- CASE için Sipariþ girildi ama Stoklardan düþülmedi ve Sepet Silinmedi.
-- 2 adet sýkýntý var. Müþteri sepetini görüyor birde sipariþini listeyebiliyor nedenini anlayamadý
-- Asýl sýkýntý bir ürünü sattýk ama stok güncellemediðimizden dolayý stok fazlalýðý var gibi duruyor.
-- Bu senaryonun doðru çýktýsý tüm iþlemini ya commit yada rollback olmasýydý.

EXEC dbo.spSubmitOrder @CartID=1006,@Customer='Zeynep';

SELECt * FROM ShoppingOrders
SELECT * FROM ShoppingOrderLines
SELECT * FROM Products  WHERE ID IN (1,2,3) -- Stok -> 25, 100, 75 
SELECT * FROM Sales.ShoppingCartItem



-- TRIGGER 3 farklý Trigger var
-- Table Trigger -> Bir tabloya Insert,Update,Delete sonrasý çalýþýr
-- Aþaðýdaki 2 seviye System Admin yetkisi seviyesinde ele alýnýr
-- Database Trigger -> Bir databasede ALTER,DROp,CREATE yapýldýktan sonra bunlarý genelde loglamak için kullanýlýr.
-- LOGON TRIGGER -> SQL Server Giriþ Çýkýþ Durumlarýnýn loglayan yöneten triggerlar 



GO
CREATE OR ALTER PROC dbo.spSubmitOrderV2(@CartID INT, @Customer NVARCHAR(50))
AS
BEGIN
-- MSSQL de siz iþlem bazlý belirlemediðiniz sürece TRANSACTION ISOLATION LEVEL READ COMMITED olarak kullanýlýr
-- COMMITLENMEDEN Transaction bitmeden okumayý SQL sýraya alýr bir bloke olma durumu oluþur. Bunun sebebi ise eþ zamanlýlýk gerektiren iþlemlerde Dirty Read kirli okuma durumunun ortadan kaldýrýlmasýdýr. Bu iþlem için READ COMMITED býrakmamýzýn sebebi bazý eþ zamanlýlýk sorunlarýna yol açmaya müsait olmasýdýr. 

SET TRANSACTION ISOLATION LEVEL SERIALIZABLE; -- Eþ zamanlý iþlemlerde bu store proc içerisindeki transaction boyunca kilitli olan kayýtlarý diðer eþ zamanlý isteklere ait transactionlar beklesin diyoruz. Performans noktasýnda bu iþlemi yapmak sql iþlemleri kuyruklamasýna sebebiyet verir ama herhangi bir hatalý okuma, commitlenmeyen kayýtlara ulaþma, update conflict gibi hata durumlarý ile karþýlaþma ihtimalimiz olmaz.

BEGIN TRY -- HATANIN Algýlanýp iþlemin kesilmesi için methodda çýkmak için kullanýlýr.
BEGIN TRANSACTION
  
   DECLARE @OrderID INT

   -- Order Insert
   INSERT INTO ShoppingOrders(Customer) VALUES(@Customer)
   SET @OrderID= @@IDENTITY -- Order tablosuna yapýlan son ID deðerini okumak için @@Identity function ile sistemin ürettiði ID deðerini otomatik okuruz.
   -- Otomatik sistem tarafýndan girildiði için okuduðumu ise ShoppingOrderLines OrderID olarak ekletmem lazým
   -- Sepet Bilgilerini getir.


   -- Sepetteki verilerin toplu insertü 
    INSERT INTO ShoppingOrderLines(OrderID,Quantity,Price,ProductID,ShoppingCartID) SELECT @OrderID,s.Quantity,p.UnitPrice,p.ID,@CartID  
	FROM Sales.ShoppingCartItem s 
	JOIN Products -- Ürüne ait fiyat bilgisi sepette olmadýðý için bunu products tablomuza joinleyerek yaptýk
	p ON p.ID = s.ProductID 
	WHERE ShoppingCartID=@CartID


	COMMIT TRANSACTION -- Hata yoksa tüm iþlemleri commitler
END TRY
BEGIN CATCH

  IF @@TRANCOUNT > 0 -- açýk kalan commitlenmiþ transactionlar var
  BEGIN
   PRINT 'Hata meydana geldi'
   ROLLBACK TRANSACTION
  END

END CATCH
END


EXEC  dbo.spSubmitOrderV2 1005,'Halil'


SELECt * FROM ShoppingOrders
SELECT * FROM ShoppingOrderLines
SELECT * FROM Products  WHERE ID IN (1,2,3) -- Stok -> 25, 100, 75 
SELECT * FROM Sales.ShoppingCartItem


-- TRIGGER ÖRNEÐÝ
-- Veritabaný tablo eventleridir. Tabloya giriþ olduðunda otomatik tetiklenir. 

DROP TRIGGER IF EXISTS dbo.TgInsteadOfSubmitOrderTrigger

GO
CREATE OR ALTER TRIGGER dbo.TgInsteadOfSubmitOrderTrigger ON ShoppingOrderLines
INSTEAD OF INSERT -- ROLLBACK TRIGGER Diye geçerler. Eðer bir store proc da bir hata olduðunu düþünüyorsa trigger içerisinde bunu rollback edebiliriz. -- AFTER INSERT,DELETE,UPDATE bunda rollback yok.
AS
BEGIN
  SELECT * FROM inserted

  ROLLBACK TRANSACTION

  PRINT 'Sipariþ giriþi oldu' 
END

-- Bir tablo üzerinden iþlem yapýlýrken ya Silme, ya güncelleme (Sutun), yada Insert meydana gelir

-- AFTER INSERT (inserted tablosuna düþer)
-- AFTER UPDATe (Update(Name)) -> alanýn güncel deðerini verir updated tablosu yoktur.
-- AFTER DELETE (deleted da silinen kopyasýný verir)

DROP TRIGGER IF EXISTS dbo.TgSubmitOrderTrigger

GO
CREATE OR ALTER TRIGGER dbo.TgSubmitOrderTrigger
ON ShoppingOrderLines
AFTER INSERT
-- ROLLBACK TRIGGER diye geçerler.
-- Eðer bir stored procedure içerisinde hata olduðunu düþünüyorsak,
-- trigger içerisinde ROLLBACK yapabiliriz.
-- AFTER INSERT, DELETE, UPDATE trigger'larýnda INSTEAD OF gibi
-- varsayýlan bir iþlem engelleme davranýþý yoktur.
AS
BEGIN

   --  ShoppingOrderLines tablosuna gönderilen ShoppingCartID lerden biri alýndý. Zaten 3 adet ürün de alýnýyor olsa ayný sipariþ idsini kullanacak.

    DECLARE @CartID INT
	SELECT TOP 1 @CartID=I.ShoppingCartID FROM inserted I;

    SELECT * FROM inserted;


	PRINT CAST(@CartID AS NVARCHAR(20))

	-- Çoklu update için

	UPDATE P
	SET P.Stock = P.Stock - I.Quantity
	FROM Products P
	INNER JOIN inserted I
    ON P.ID = I.ProductID
	WHERE I.ShoppingCartID = @CartID;

    -- Sepet bilgilerini temizle
    -- inserted sanal tablosu doðrudan DELETE edilemez.
	-- Sepet bilgilerini temizle
	DELETE s
	FROM Sales.ShoppingCartItem s
	INNER JOIN inserted I
    ON I.ShoppingCartID = s.ShoppingCartID;


    PRINT 'Sipariþ giriþi oldu';

END;


DELETE  FROM ShoppingOrders
DELETE  FROM ShoppingOrderLines

SELECt * FROM ShoppingOrders
SELECT * FROM ShoppingOrderLines
SELECT * FROM Products  WHERE ID IN (1,2) -- Stok -> 0 -> 66 
SELECT * FROM Sales.ShoppingCartItem

-- Procedure sadece sipariþ görevini yaptý. 
-- Trigger ise sipariþ sonrasý stok güncelleme ve sepet temizleme iþlemini üstlendi. 
EXEC  dbo.spSubmitOrderV2 1030,'Aslý'



-- Tabloya yapýlan iþlemin iþlem takibi açýsýndan hangi tipte bir iþlem olduðunu auditleyelim
-- Triggerlar vasýtasý ile IF Update gibi yapýlar kullanarak, tablodaki bir sutunun update olduðunu yakalayabiliriz

GO
CREATE TABLE Products_History(
ID INT IDENTITY(1,1) PRIMARY KEY  NOT NULL,
Aciklama NVARCHAR(200) NOT NULL,
ÝslemTipi NVARCHAR(20) NOT NULL, -- Ýþlem Tipi Delete, Update, Insert
DegisenAlanlar NVARCHAR(200) NOT NULL, -- Son güncellenen alanlar ({oldPrice:50}, {oldStock:5})
UrunId INT NOT NULL, -- Hangi ürüne ait olduðu
)


GO
CREATE OR ALTER TRIGGER TG_Products_Audit ON Products
AFTER INSERT,DELETE,UPDATE
AS
BEGIN

  DECLARE @UpdatedPrice DECIMAL(16,2)
  DECLARE @UpdatedStock INT
  DECLARE @UrunId INT

  -- En güncel deðer Inserted tablosundadýr
  SELECT @UrunId=i.ID,@UpdatedPrice=i.UnitPrice,@UpdatedStock=i.Stock FROM inserted i -- yeni güncellenmiþ veriler


  DECLARE @OldPrice DECIMAL(16,2)
  DECLARE @OldStock INT

  SELECT @UrunId=i.ID,@OldPrice=i.UnitPrice,@OldStock=i.Stock FROM deleted i -- eski güncel olmayan bilgiler

  IF EXISTS(SELECT * from inserted) AND EXISTS(Select * from deleted)
  BEGIN
	 PRINT 'Bu bir Update iþlemi'


	 IF UPDATE(UnitPrice) AND UPDATE(Stock) 
	 BEGIN
	    INSERT INTO Products_History(Aciklama,ÝslemTipi,DegisenAlanlar,UrunId) VALUES('Ürün Fiyat ve Stok Deðiþimi','UPDATE','{"UpdatedPrice":"'+CAST(@UpdatedPrice AS nvarchar(20))+'","UpdatedStock":"'+CAST(@UpdatedStock AS nvarchar(20))+'"},"OldStock":"'+CAST(@OldStock AS nvarchar(20))+'","OldPrice":"'+CAST(@OldPrice AS nvarchar(20))+'"}',@UrunId)
	 END
	 ELSE
	 BEGIN
     IF UPDATE(UnitPrice)  -- Fiyat güncelleme
	 BEGIN
		INSERT INTO Products_History(Aciklama,ÝslemTipi,DegisenAlanlar,UrunId) VALUES('Ürün Fiyat Deðiþimi','UPDATE','{"UpdatedPrice":"'+CAST(@UpdatedPrice AS nvarchar(20))+'","OldPrice":"'+CAST(@OldPrice AS nvarchar(20))+'"}',@UrunId)
	 END


	 IF UPDATE(Stock) -- Stock güncelleme
	 BEGIN
		INSERT INTO Products_History(Aciklama,ÝslemTipi,DegisenAlanlar,UrunId) VALUES('Ürün Stok Deðiþimi','UPDATE','{"UpdatedStock":"'+CAST(@UpdatedStock AS nvarchar(20))+'","OldStock":"'+CAST(@OldStock AS nvarchar(20))+'"}',@UrunId)
	  END
	END
   
  END
  ELSE IF EXISTS (SELECT * FROM inserted)
  BEGIN
    PRINT 'Bu bir insert iþlemidir'
	
	DECLARE @Json NVARCHAR(MAX);

	SELECT @Json = (
		SELECT *
		FROM inserted
		FOR JSON PATH
	);


	INSERT INTO Products_History(Aciklama,ÝslemTipi,DegisenAlanlar,UrunId) VALUES('Yeni Kayýt Giriþi','INSERT',@Json,@UrunId)
  END
  ELSE 
  BEGIN
    PRINT 'Bu bir delete iþlemidir'

	DECLARE @DeletedJson NVARCHAR(MAX);

	SELECT @DeletedJson = (
		SELECT *
		FROM deleted
		FOR JSON PATH
	);

	INSERT INTO Products_History(Aciklama,ÝslemTipi,DegisenAlanlar,UrunId) VALUES('Kayýt Silindi','DELETE',@DeletedJson,@UrunId)

  END
END

-- TEST CASE

INSERT INTO Products(ProductName,UnitPrice,Stock) VALUES('Filtre Kahve 250gr',125,500) -- düzgün çalýþtý
DELETE FROM Products WHERE ProductName LIKE 'Filtre Kahve%' -- delete düzgün çalýþtý
UPDATE Products SET Stock+=5 WHERE ID = 10 -- update iþleminde doðru yakalýyor.


-- AUDIT TABLOSU Products_History
SELECT * FROM Products


-- TEST CASELERÝ

-- Stock Update durumu
UPDATE Products SET Stock-=15 WHERE ID = 10 -- update iþleminde doðru yakalýyor.
-- Fiyat Update durumu
UPDATE Products SET UnitPrice+=50 WHERE ID = 10 -- update iþleminde doðru yakalýyor.
-- Price, Stock Update durumu
UPDATE Products SET UnitPrice+=50,Stock-=20 WHERE ID = 10 -- update iþleminde doðru yakalýyor.
-- Silme
DELETE FROM Products WHERE ID=10
-- Kayýt Giriþ Testi
INSERT INTO Products(ProductName,UnitPrice,Stock) VALUES('Filtre Kahve 250gr',125,500) -- düzgün çalýþtý

DELETE  FROM Products_History
SELECT * FROM Products WHERE ID=10
SELECT * FROM Products_History

SELECT * FROM Products FOR JSON PATH

