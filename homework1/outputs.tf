# ─────────────────────────────────────────
# REPORTING – Contributor role for Trainer
# ─────────────────────────────────────────
resource "azurerm_role_assignment" "trainer_contributor" {
  count                = var.trainer_object_id != "" ? 1 : 0
  scope                = "/subscriptions/${var.subscription_id}"
  role_definition_name = "Contributor"
  principal_id         = var.trainer_object_id
}

# ─────────────────────────────────────────
# Outputs
# ─────────────────────────────────────────
output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "log_analytics_workspace_id" {
  value = azurerm_log_analytics_workspace.main.id
}

output "log_analytics_workspace_name" {
  value = azurerm_log_analytics_workspace.main.name
}

output "windows_vm_public_ip" {
  value = azurerm_public_ip.windows.ip_address
}

output "linux_vm_public_ip" {
  value = azurerm_public_ip.linux.ip_address
}

output "windows_vm_id" {
  value = azurerm_windows_virtual_machine.main.id
}

output "linux_vm_id" {
  value = azurerm_linux_virtual_machine.main.id
}

output "dashboard_id" {
  value = azurerm_portal_dashboard.main.id
}

output "workbook_id" {
  value = azurerm_application_insights_workbook.main.id
}

output "action_group_id" {
  value = azurerm_monitor_action_group.main.id
}
