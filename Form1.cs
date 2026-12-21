using System;
using System.Data;
using System.Windows.Forms;
using Microsoft.Data.SqlClient;

namespace magazaOtomasyonu
{
    public partial class Form1 : Form
    {
        private int? _selectedCustomerId;
        private int? _selectedProductId;

        public Form1()
        {
            InitializeComponent();
            Load += Form1_Load;
        }

        private void Form1_Load(object sender, EventArgs e)
        {
            RefreshAll();
        }

        private void RefreshAll()
        {
            LoadCustomers();
            LoadProducts();
            LoadSales();
            LoadReports();
        }

        // --- MÜŞTERİLER ---
        private void LoadCustomers()
        {
            DataTable dt = DbHelper.ExecuteTable("dbo.usp_Customer_List");
            dgvCustomers.DataSource = dt;

            cmbSaleCustomer.DisplayMember = "FullName";
            cmbSaleCustomer.ValueMember = "CustomerId";
            cmbSaleCustomer.DataSource = dt.Copy();
        }

        private void btnSaveCustomer_Click(object sender, EventArgs e)
        {
            object customerIdParam = _selectedCustomerId.HasValue
                ? (object)_selectedCustomerId.Value
                : DBNull.Value;

            object phoneParam = string.IsNullOrWhiteSpace(txtCustomerPhone.Text)
                ? (object)DBNull.Value
                : txtCustomerPhone.Text.Trim();

            DbHelper.ExecuteNonQuery(
                "dbo.usp_Customer_Save",
                new SqlParameter("@CustomerId", customerIdParam),
                new SqlParameter("@FullName", txtCustomerName.Text.Trim()),
                new SqlParameter("@Email", txtCustomerEmail.Text.Trim()),
                new SqlParameter("@Phone", phoneParam)
            );

            ClearCustomerForm();
            LoadCustomers();
        }

        private void btnDeleteCustomer_Click(object sender, EventArgs e)
        {
            if (!_selectedCustomerId.HasValue) return;

            DbHelper.ExecuteNonQuery(
                "dbo.usp_Customer_Delete",
                new SqlParameter("@CustomerId", _selectedCustomerId.Value)
            );

            ClearCustomerForm();
            LoadCustomers();
        }

        private void btnClearCustomer_Click(object sender, EventArgs e)
        {
            ClearCustomerForm();
        }

        private void dgvCustomers_CellClick(object sender, DataGridViewCellEventArgs e)
        {
            if (e.RowIndex < 0) return;
            DataGridViewRow row = dgvCustomers.Rows[e.RowIndex];

            _selectedCustomerId = Convert.ToInt32(row.Cells["CustomerId"].Value);
            txtCustomerName.Text = Convert.ToString(row.Cells["FullName"].Value);
            txtCustomerEmail.Text = Convert.ToString(row.Cells["Email"].Value);
            txtCustomerPhone.Text = Convert.ToString(row.Cells["Phone"].Value);
        }

        private void ClearCustomerForm()
        {
            _selectedCustomerId = null;
            txtCustomerName.Clear();
            txtCustomerEmail.Clear();
            txtCustomerPhone.Clear();
        }

        // --- ÜRÜNLER ---
        private void LoadProducts()
        {
            DataTable dt = DbHelper.ExecuteTable("dbo.usp_Product_List");
            dgvProducts.DataSource = dt;

            DataView activeView = new DataView(dt);
            activeView.RowFilter = "IsActive = True";
            cmbSaleProduct.DisplayMember = "Name";
            cmbSaleProduct.ValueMember = "ProductId";
            cmbSaleProduct.DataSource = activeView;
        }

        private void btnSaveProduct_Click(object sender, EventArgs e)
        {
            object productIdParam = _selectedProductId.HasValue
                ? (object)_selectedProductId.Value
                : DBNull.Value;

            DbHelper.ExecuteNonQuery(
                "dbo.usp_Product_Save",
                new SqlParameter("@ProductId", productIdParam),
                new SqlParameter("@Name", txtProductName.Text.Trim()),
                new SqlParameter("@UnitPrice", numProductPrice.Value),
                new SqlParameter("@Stock", (int)numProductStock.Value),
                new SqlParameter("@IsActive", chkProductActive.Checked)
            );

            ClearProductForm();
            LoadProducts();
        }

        private void btnDeleteProduct_Click(object sender, EventArgs e)
        {
            if (!_selectedProductId.HasValue) return;

            DbHelper.ExecuteNonQuery(
                "dbo.usp_Product_Delete",
                new SqlParameter("@ProductId", _selectedProductId.Value)
            );

            ClearProductForm();
            LoadProducts();
        }

        private void dgvProducts_CellClick(object sender, DataGridViewCellEventArgs e)
        {
            if (e.RowIndex < 0) return;
            DataGridViewRow row = dgvProducts.Rows[e.RowIndex];

            _selectedProductId = Convert.ToInt32(row.Cells["ProductId"].Value);
            txtProductName.Text = Convert.ToString(row.Cells["Name"].Value);
            numProductPrice.Value = Convert.ToDecimal(row.Cells["UnitPrice"].Value);
            numProductStock.Value = Convert.ToInt32(row.Cells["Stock"].Value);
            chkProductActive.Checked = Convert.ToBoolean(row.Cells["IsActive"].Value);
        }

        private void ClearProductForm()
        {
            _selectedProductId = null;
            txtProductName.Clear();
            numProductPrice.Value = 0;
            numProductStock.Value = 0;
            chkProductActive.Checked = true;
        }

        // --- SATIŞ ---
        private void btnCreateSale_Click(object sender, EventArgs e)
        {
            if (cmbSaleCustomer.SelectedValue == null || cmbSaleProduct.SelectedValue == null)
                return;

            try
            {
                object saleId = DbHelper.ExecuteScalar(
                    "dbo.usp_Sale_Create",
                    new SqlParameter("@CustomerId", Convert.ToInt32(cmbSaleCustomer.SelectedValue)),
                    new SqlParameter("@ProductId", Convert.ToInt32(cmbSaleProduct.SelectedValue)),
                    new SqlParameter("@Quantity", (int)numSaleQuantity.Value)
                );

                MessageBox.Show("Satış oluşturuldu. Satış No: " + saleId, "Başarılı",
                    MessageBoxButtons.OK, MessageBoxIcon.Information);

                RefreshAll();
            }
            catch (SqlException ex)
            {
                MessageBox.Show(ex.Message, "Satış Hatası",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        private void LoadSales()
        {
            dgvSales.DataSource = DbHelper.ExecuteTable("dbo.usp_Sale_List");
        }

        // --- RAPORLAR ---
        private void btnRefreshReports_Click(object sender, EventArgs e)
        {
            LoadReports();
        }

        private void LoadReports()
        {
            DataTable expensive = DbHelper.ExecuteTable("dbo.usp_Report_MostExpensiveProduct");
            lblMostExpensive.Text = expensive.Rows.Count > 0
                ? expensive.Rows[0]["Name"] + " - " + expensive.Rows[0]["UnitPrice"] + " TL (Stok: " + expensive.Rows[0]["Stock"] + ")"
                : "Kayıt yok";

            DataTable topCustomer = DbHelper.ExecuteTable("dbo.usp_Report_TopCustomerByUnits");
            lblTopCustomer.Text = topCustomer.Rows.Count > 0
                ? topCustomer.Rows[0]["FullName"] + " - " + topCustomer.Rows[0]["UnitsPurchased"] + " adet"
                : "Henüz satış yok";
        }

        private void txtProductName_TextChanged(object sender, EventArgs e)
        {

        }
    }
}
