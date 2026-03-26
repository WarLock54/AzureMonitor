resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

resource "azurerm_resource_group" "rg" {
  name     = "${var.prefix}-rg-${random_string.suffix.result}"
  location = var.location
  tags     = var.tags
}

# ─────────────────────────────────────────────────────────────────────────────
# Log Analytics + Application Insights (root seviyesinde – döngü kırıcı)
# ─────────────────────────────────────────────────────────────────────────────
resource "azurerm_log_analytics_workspace" "law" {
  name                = "${var.prefix}-law-${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = var.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}

resource "azurerm_application_insights" "ai" {
  name                = "${var.prefix}-ai-${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = var.location
  workspace_id        = azurerm_log_analytics_workspace.law.id
  application_type    = "web"
  tags                = var.tags
}

# ─────────────────────────────────────────────
# TASK 1 + 2 – Web App
# ─────────────────────────────────────────────
module "webapp" {
  source              = "./modules/webapp"
  resource_group_name = azurerm_resource_group.rg.name
  location            = var.location
  prefix              = var.prefix
  suffix              = random_string.suffix.result
  tags                = var.tags

  sql_connection_string           = module.sql.connection_string
  appinsights_instrumentation_key = azurerm_application_insights.ai.instrumentation_key
}

# ─────────────────────────────────────────────
# TASK 1 – SQL
# sql_location ayrı tutulur; West Europe quota kısıtlı olabilir.
# ─────────────────────────────────────────────
module "sql" {
  source              = "./modules/sql"
  resource_group_name = azurerm_resource_group.rg.name
  location            = var.sql_location
  prefix              = var.prefix
  suffix              = random_string.suffix.result
  sql_admin_login     = var.sql_admin_login
  sql_admin_password  = var.sql_admin_password
  tags                = var.tags
}

# ─────────────────────────────────────────────
# TASK 3 – Monitoring
# ─────────────────────────────────────────────
module "monitoring" {
  source              = "./modules/monitoring"
  resource_group_name = azurerm_resource_group.rg.name
  location            = var.location
  prefix              = var.prefix
  suffix              = random_string.suffix.result
  tags                = var.tags

  app_insights_id            = azurerm_application_insights.ai.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.law.id

  webapp_id          = module.webapp.webapp_id
  webapp_name        = module.webapp.webapp_name
  webapp_url         = module.webapp.webapp_default_hostname
  service_plan_id    = module.webapp.service_plan_id
  action_group_email = var.alert_email
}
