# ─────────────────────────────────────────
# TASK 1 – Linux Virtual Machine
# ─────────────────────────────────────────
resource "azurerm_public_ip" "linux" {
  name                = "${var.prefix}-pip-linux"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_network_interface" "linux" {
  name                = "${var.prefix}-nic-linux"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.main.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.linux.id
  }
}

resource "azurerm_linux_virtual_machine" "main" {
  name                            = "${var.prefix}-vm-linux"
  resource_group_name             = azurerm_resource_group.main.name
  location                        = azurerm_resource_group.main.location
  size                            = var.linux_vm_size != "" ? var.linux_vm_size : var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = false
  admin_password                  = var.admin_password
  tags                            = var.tags

  network_interface_ids = [azurerm_network_interface.linux.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  identity {
    type = "SystemAssigned"
  }
}

# ─── TASK 2 – VM Insights Extension (Azure Monitor Agent) ───
resource "azurerm_virtual_machine_extension" "ama_linux" {
  name                       = "AzureMonitorLinuxAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.main.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorLinuxAgent"
  type_handler_version       = "1.29"
  auto_upgrade_minor_version = true
  automatic_upgrade_enabled  = true
  tags                       = var.tags
}

# NOT: DependencyAgentLinux, Ubuntu 22.04'ü desteklemiyor (exit code 51).
# VM Insights için AMA (AzureMonitorLinuxAgent) tek başına yeterlidir.
# ServiceMap / bağımlılık haritası gerekiyorsa Ubuntu 20.04 veya
# RHEL/CentOS tabanlı bir distro kullanılmalıdır.
