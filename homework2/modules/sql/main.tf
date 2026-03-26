# TASK 1 – SQL Server + Database

resource "azurerm_mssql_server" "sql" {
  name                         = "${var.prefix}-sql-${var.suffix}"
  resource_group_name          = var.resource_group_name
  location                     = var.location
  version                      = "12.0"
  administrator_login          = var.sql_admin_login
  administrator_login_password = var.sql_admin_password

  # Allow Azure AD auth alongside SQL auth
  minimum_tls_version = "1.2"

  tags = var.tags
}

resource "azurerm_mssql_database" "db" {
  name         = "${var.prefix}-db"
  server_id    = azurerm_mssql_server.sql.id
  collation    = "SQL_Latin1_General_CP1_CI_AS"
  license_type = "LicenseIncluded"
  sku_name     = "S1" # Standard S1

  # Wait for the server to be fully ready before creating the DB
  depends_on = [azurerm_mssql_server.sql]

  tags = var.tags
}

# TASK 1 – "Allow Azure services and resources to access this server"
# This is the special rule with start/end IP 0.0.0.0 that the portal sets.
resource "azurerm_mssql_firewall_rule" "allow_azure_services" {
  name             = "AllowAllWindowsAzureIps"
  server_id        = azurerm_mssql_server.sql.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}
