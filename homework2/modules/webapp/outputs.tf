output "webapp_id" {
  description = "Resource ID of the Web App"
  value       = azurerm_windows_web_app.app.id
}

output "webapp_name" {
  description = "Name of the Web App"
  value       = azurerm_windows_web_app.app.name
}

output "webapp_default_hostname" {
  description = "Default hostname of the Web App (without https://)"
  value       = azurerm_windows_web_app.app.default_hostname
}

output "service_plan_id" {
  description = "Resource ID of the App Service Plan"
  value       = azurerm_service_plan.plan.id
}
