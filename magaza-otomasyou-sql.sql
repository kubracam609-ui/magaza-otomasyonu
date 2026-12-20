IF DB_ID(N'MagazaOtomasyonu') IS NULL
    CREATE DATABASE MagazaOtomasyonu;
GO

USE MagazaOtomasyonu;
GO

CREATE TABLE Customers (
    CustomerId INT IDENTITY(1,1) PRIMARY KEY,
    FullName NVARCHAR(120) NOT NULL,
    Email NVARCHAR(254) NOT NULL UNIQUE,
    Phone NVARCHAR(30) NULL,
    CreatedAt DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);

CREATE TABLE Products (
    ProductId INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(120) NOT NULL,
    UnitPrice DECIMAL(12,2) NOT NULL CHECK (UnitPrice >= 0),
    Stock INT NOT NULL CHECK (Stock >= 0),
    IsActive BIT NOT NULL DEFAULT 1
);

CREATE TABLE Sales (
    SaleId INT IDENTITY(1,1) PRIMARY KEY,
    CustomerId INT NOT NULL
        FOREIGN KEY REFERENCES Customers(CustomerId),
    SaleDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    TotalAmount DECIMAL(14,2) NOT NULL DEFAULT 0
);

CREATE TABLE SaleItems (
    SaleItemId INT IDENTITY(1,1) PRIMARY KEY,
    SaleId INT NOT NULL
        FOREIGN KEY REFERENCES Sales(SaleId),
    ProductId INT NOT NULL
        FOREIGN KEY REFERENCES Products(ProductId),
    Quantity INT NOT NULL CHECK (Quantity > 0),
    UnitPrice DECIMAL(12,2) NOT NULL CHECK (UnitPrice >= 0)
);
GO

-- Müşteri listele
CREATE OR ALTER PROCEDURE dbo.usp_Customer_List
AS
BEGIN
    SET NOCOUNT ON;

    SELECT CustomerId, FullName, Email, Phone
    FROM Customers
    ORDER BY FullName;
END;
GO

-- Müşteri ekle veya düzenle
CREATE OR ALTER PROCEDURE dbo.usp_Customer_Save
    @CustomerId INT = NULL,
    @FullName NVARCHAR(120),
    @Email NVARCHAR(254),
    @Phone NVARCHAR(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @CustomerId IS NULL
    BEGIN
        INSERT INTO Customers (FullName, Email, Phone)
        VALUES (@FullName, @Email, @Phone);
    END
    ELSE
    BEGIN
        UPDATE Customers
        SET FullName = @FullName,
            Email = @Email,
            Phone = @Phone
        WHERE CustomerId = @CustomerId;
    END
END;
GO

-- Müşteri sil
CREATE OR ALTER PROCEDURE dbo.usp_Customer_Delete
    @CustomerId INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM Customers
    WHERE CustomerId = @CustomerId;
END;
GO

-- Ürün listele
CREATE OR ALTER PROCEDURE dbo.usp_Product_List
AS
BEGIN
    SET NOCOUNT ON;

    SELECT ProductId, Name, UnitPrice, Stock, IsActive
    FROM Products
    ORDER BY Name;
END;
GO

-- Ürün ekle veya düzenle
CREATE OR ALTER PROCEDURE dbo.usp_Product_Save
    @ProductId INT = NULL,
    @Name NVARCHAR(120),
    @UnitPrice DECIMAL(12,2),
    @Stock INT,
    @IsActive BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF @ProductId IS NULL
    BEGIN
        INSERT INTO Products (Name, UnitPrice, Stock, IsActive)
        VALUES (@Name, @UnitPrice, @Stock, @IsActive);
    END
    ELSE
    BEGIN
        UPDATE Products
        SET Name = @Name,
            UnitPrice = @UnitPrice,
            Stock = @Stock,
            IsActive = @IsActive
        WHERE ProductId = @ProductId;
    END
END;
GO

-- Ürün sil
CREATE OR ALTER PROCEDURE dbo.usp_Product_Delete
    @ProductId INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM Products
    WHERE ProductId = @ProductId;
END;
GO

-- Satış oluştur ve stoktan düş
CREATE OR ALTER PROCEDURE dbo.usp_Sale_Create
    @CustomerId INT,
    @ProductId INT,
    @Quantity INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Quantity <= 0
        THROW 50001, 'Adet sıfırdan büyük olmalıdır.', 1;

    BEGIN TRANSACTION;

    DECLARE @Price DECIMAL(12,2);
    DECLARE @Stock INT;

    SELECT @Price = UnitPrice, @Stock = Stock
    FROM Products WITH (UPDLOCK, HOLDLOCK)
    WHERE ProductId = @ProductId
      AND IsActive = 1;

    IF @Price IS NULL
        THROW 50002, 'Ürün bulunamadı veya satışa kapalı.', 1;

    IF @Stock < @Quantity
        THROW 50003, 'Stok yetersiz.', 1;

    INSERT INTO Sales (CustomerId)
    VALUES (@CustomerId);

    DECLARE @SaleId INT = SCOPE_IDENTITY();

    INSERT INTO SaleItems (SaleId, ProductId, Quantity, UnitPrice)
    VALUES (@SaleId, @ProductId, @Quantity, @Price);

    UPDATE Products
    SET Stock = Stock - @Quantity
    WHERE ProductId = @ProductId;

    COMMIT TRANSACTION;

    SELECT @SaleId AS SaleId;
END;
GO

-- Satışları listele
CREATE OR ALTER PROCEDURE dbo.usp_Sale_List
AS
BEGIN
    SET NOCOUNT ON;

    SELECT s.SaleId, s.SaleDate, c.FullName, s.TotalAmount
    FROM Sales s
    INNER JOIN Customers c ON c.CustomerId = s.CustomerId
    ORDER BY s.SaleDate DESC;
END;
GO

-- Satış kalemleri değişince toplamı yeniden hesapla
CREATE OR ALTER TRIGGER dbo.tr_SaleItems_RecalculateTotal
ON SaleItems
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH ChangedSales AS (
        SELECT SaleId FROM inserted
        UNION
        SELECT SaleId FROM deleted
    )
    UPDATE s
    SET TotalAmount = ISNULL(t.Amount, 0)
    FROM Sales s
    INNER JOIN ChangedSales c ON c.SaleId = s.SaleId
    OUTER APPLY (
        SELECT SUM(i.Quantity * i.UnitPrice) AS Amount
        FROM SaleItems i
        WHERE i.SaleId = s.SaleId
    ) t;
END;
GO

-- Sorguların hızlanması için indeksler
CREATE INDEX IX_Sales_CustomerId_SaleDate
ON Sales(CustomerId, SaleDate);

CREATE INDEX IX_SaleItems_SaleId
ON SaleItems(SaleId);

CREATE INDEX IX_SaleItems_ProductId
ON SaleItems(ProductId);
GO

-- En pahalı ürün raporu
CREATE OR ALTER PROCEDURE dbo.usp_Report_MostExpensiveProduct
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 1 ProductId, Name, UnitPrice, Stock
    FROM Products
    WHERE IsActive = 1
    ORDER BY UnitPrice DESC;
END;
GO

-- En çok adet ürün satın alan müşteri
CREATE OR ALTER PROCEDURE dbo.usp_Report_TopCustomerByUnits
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 1
        c.CustomerId,
        c.FullName,
        SUM(i.Quantity) AS UnitsPurchased
    FROM Customers c
    INNER JOIN Sales s ON s.CustomerId = c.CustomerId
    INNER JOIN SaleItems i ON i.SaleId = s.SaleId
    GROUP BY c.CustomerId, c.FullName
    ORDER BY SUM(i.Quantity) DESC;
END;
GO

-- Örnek kayıtlar
INSERT INTO Customers (FullName, Email, Phone)
VALUES
(N'Ayşe Yılmaz', N'ayse@example.com', N'555 000 0001'),
(N'Mert Kaya', N'mert@example.com', N'555 000 0002');

INSERT INTO Products (Name, UnitPrice, Stock)
VALUES
(N'Klavye', 850, 25),
(N'Fare', 450, 40),
(N'Monitör', 6200, 8);
GO