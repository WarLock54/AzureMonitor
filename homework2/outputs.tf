output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.rg.name
}

output "webapp_url" {
  description = "Public URL of the Web App"
  value       = "https://${module.webapp.webapp_default_hostname}"
}

output "sql_server_fqdn" {
  description = "Fully qualified domain name of the SQL Server"
  value       = module.sql.sql_server_fqdn
}

output "appinsights_instrumentation_key" {
  description = "Application Insights instrumentation key"
  value       = azurerm_application_insights.ai.instrumentation_key
  sensitive   = true
}

output "dashboard_url" {
  description = "Azure Portal link to the shared dashboard"
  value       = "https://portal.azure.com/#@/dashboard/arm${module.monitoring.dashboard_id}"
}
