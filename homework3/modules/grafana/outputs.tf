output "grafana_id" {
  value = azurerm_dashboard_grafana.main.id
}

output "grafana_endpoint" {
  value = azurerm_dashboard_grafana.main.endpoint
}

output "grafana_principal_id" {
  value = azurerm_dashboard_grafana.main.identity[0].principal_id
}