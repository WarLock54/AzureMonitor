# Terraform remote state backend (Azure Storage)
# backend.tf – uncomment and fill in before running terraform init
# ──────────────────────────────────────────────────────────────────
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "rg-tfstate"
#     storage_account_name = "tfstateXXXXXX"
#     container_name       = "tfstate"
#     key                  = "azure-monitor-lab.tfstate"
#   }
# }
#
# Create the backend storage with:
#   az group create -n rg-tfstate -l westeurope
#   az storage account create -n tfstateXXXXXX -g rg-tfstate --sku Standard_LRS
#   az storage container create -n tfstate --account-name tfstateXXXXXX
