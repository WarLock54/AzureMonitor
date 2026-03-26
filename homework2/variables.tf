variable "prefix" {
  description = "Short prefix used in all resource names"
  type        = string
  default     = "partsunlimited"
}

variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "West Europe"
}

variable "sql_location" {
  description = "Azure region for SQL Server (may differ from main location due to quota restrictions)"
  type        = string
  default     = "North Europe"
}

variable "sql_admin_login" {
  description = "SQL Server administrator login"
  type        = string
  default     = "sqladmin"
}

variable "sql_admin_password" {
  description = "SQL Server administrator password"
  type        = string
  sensitive   = true
}

variable "alert_email" {
  description = "E-mail address for alert notifications"
  type        = string
}

variable "tags" {
  description = "Common tags applied to all resources"
  type        = map(string)
  default = {
    project     = "PartsUnlimited"
    environment = "dev"
    managed_by  = "terraform"
  }
}
