variable "resource_group_name" {
  description = "Name of the Azure Resource Group"
  type        = string
}

variable "location" {
  description = "Azure region for all resources"
  type        = string
}

variable "prefix" {
  description = "Short prefix used in resource names"
  type        = string
}

variable "suffix" {
  description = "Random suffix to ensure globally unique names"
  type        = string
}

variable "tags" {
  description = "Common tags applied to all resources"
  type        = map(string)
}

variable "sql_admin_login" {
  description = "SQL Server administrator login username"
  type        = string
}

variable "sql_admin_password" {
  description = "SQL Server administrator password"
  type        = string
  sensitive   = true
}