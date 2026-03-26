# ─────────────────────────────────────────
# TASK 3.3 – Azure Dashboard
# ─────────────────────────────────────────
resource "azurerm_portal_dashboard" "main" {
  name                = "${var.prefix}-dashboard"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags = merge(var.tags, {
    "hidden-title" = "VM Performance Dashboard"
  })

  dashboard_properties = templatefile("${path.module}/dashboard.tpl.json", {
    subscription_id     = var.subscription_id
    resource_group_name = azurerm_resource_group.main.name
    law_id              = azurerm_log_analytics_workspace.main.id
    law_resource_id     = azurerm_log_analytics_workspace.main.id
    win_vm_id           = azurerm_windows_virtual_machine.main.id
    linux_vm_id         = azurerm_linux_virtual_machine.main.id
    win_vm_name         = azurerm_windows_virtual_machine.main.name
    linux_vm_name       = azurerm_linux_virtual_machine.main.name
    location            = var.location
  })
}
