provider "azapi" {}

resource "random_string" "suffix" {
  length  = 8
  lower   = true
  numeric = true
  special = false
  upper   = false
}

resource "azapi_resource" "resource_group" {
  location               = var.location
  name                   = "rg-disk-defaults-${random_string.suffix.result}"
  type                   = "Microsoft.Resources/resourceGroups@2024-03-01"
  response_export_values = []
}

resource "azapi_resource" "disk_access" {
  location               = var.location
  name                   = "da-defaults-${random_string.suffix.result}"
  parent_id              = azapi_resource.resource_group.id
  type                   = "Microsoft.Compute/diskAccesses@2025-01-02"
  body                   = { properties = {} }
  response_export_values = []
}

module "disk" {
  source = "../../"

  create_option    = "Empty"
  location         = var.location
  name             = "disk-defaults-${random_string.suffix.result}"
  parent_id        = azapi_resource.resource_group.id
  sku_name         = "Premium_LRS"
  disk_access_id   = azapi_resource.disk_access.id
  disk_size_gb     = 32
  enable_telemetry = var.enable_telemetry
}
