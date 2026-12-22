# Mağaza Otomasyonu

C# (Windows Forms) ve Microsoft SQL Server kullanılarak geliştirilmiş masaüstü mağaza yönetim ve satış takip uygulamasıdır. Tüm veritabanı işlemleri saklı yordamlar (Stored Procedures) ve tetikleyiciler (Triggers) aracılığıyla yönetilmektedir.

## Kullanılan Teknolojiler
* **Dil:** C# (.NET Framework / C# 7.3)
* **Arayüz:** Windows Forms (WinForms)
* **Veritabanı:** Microsoft SQL Server (`MagazaOtomasyonu`)
* **Veri Erişimi:** `Microsoft.Data.SqlClient`

## Proje Dosyaları
* `DpHelper.cs` — SQL Server bağlantı dizesi ve yardımcı metotlar (`Server=.` varsayılan örneğine göre ayarlanmıştır).
* `Form1.cs` — Müşteri, ürün, satış ve rapor sekmelerinin iş mantığı ve olay yöneticileri.
* `Form1.Designer.cs` — Windows Forms arayüz tasarımı.
* `Program.cs` — Uygulama başlangıç noktası.
  
## Veritabanı Mimarisi

### Tablolar
* **`dbo.Customers`** (`CustomerId`, `FullName`, `Email`, `Phone`, `CreatedAt`)
* **`dbo.Products`** (`ProductId`, `Name`, `UnitPrice`, `Stock`, `IsActive`)
* **`dbo.Sales`** (`SaleId`, `CustomerId`, `SaleDate`, `TotalAmount`)
* **`dbo.SaleItems`** (`SaleItemId`, `SaleId`, `ProductId`, `Quantity`, `UnitPrice`)

### Saklı Yordamlar (Stored Procedures)
* `dbo.usp_Customer_List`, `dbo.usp_Customer_Save`, `dbo.usp_Customer_Delete`
* `dbo.usp_Product_List`, `dbo.usp_Product_Save`, `dbo.usp_Product_Delete`
* `dbo.usp_Sale_List`, `dbo.usp_Sale_Create`
* `dbo.usp_Report_MostExpensiveProduct`, `dbo.usp_Report_TopCustomerByUnits`

### Dizinler ve Kısıtlamalar
* `dbo.Customers`: `PK_Customer_A4AE64D8F5D275BC` (Kümelenmiş), `UQ_Customer_A9D10534E0D7978F` (Benzersiz)
* `dbo.Products`: `PK_Products_B40CC6CDB875FEAB` (Kümelenmiş)
* `dbo.SaleItems`: `PK_SaleItem_C60594015C3C47E9` (Kümelenmiş), `IX_SaleItems_ProductId`, `IX_SaleItems_SaleId`
 ## Kurulum ve Çalıştırma
1. SQL Server’da `MagazaOtomasyonu` veritabanını, tabloları ve saklı yordamları oluşturun.
2. `DpHelper.cs` dosyasındaki `ConnectionString` alanını kendi SQL Server örneğinize göre kontrol edin:
   ```csharp
   Server=.;Database=MagazaOtomasyonu;Trusted_Connection=True;TrustServerCertificate=True; 
