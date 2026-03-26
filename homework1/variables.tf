variable "prefix" {
  description = "Prefix for all resource names"
  type        = string
  default     = "azmon"
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-azure-monitor-lab"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "westeurope"
}

variable "tags" {
  description = "Tags applied to all resources"
  type        = map(string)
  default = {
    project     = "azure-monitor-lab"
    environment = "lab"
    managed_by  = "terraform"
  }
}

# ─── Networking ───────────────────────────
variable "vnet_address_space" {
  type    = list(string)
  default = ["10.0.0.0/16"]
}

variable "subnet_prefix" {
  type    = list(string)
  default = ["10.0.1.0/24"]
}

# ─── VM common ────────────────────────────
variable "vm_size" {
  description = "SKU for both VMs"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "win_vm_size" {
  description = "SKU override for Windows VM (optional)"
  type        = string
  default     = ""
}

variable "linux_vm_size" {
  description = "SKU override for Linux VM (optional)"
  type        = string
  default     = ""
}

variable "admin_username" {
  description = "Local administrator / SSH user"
  type        = string
  default     = "azureadmin"
}

variable "admin_password" {
  description = "Password for Windows VM (and Linux fallback)"
  type        = string
  sensitive   = true
}

# ─── Alert / Action Group ─────────────────
variable "alert_email" {
  description = "Email address that receives alert notifications"
  type        = string
}

# ─── Role Assignment (Trainer) ────────────
variable "trainer_object_id" {
  description = "Azure AD Object ID of the Trainer principal (for Contributor role)"
  type        = string
  default     = ""
}

variable "subscription_id" {
  description = "Azure Subscription ID (used for role assignment scope)"
  type        = string
}
