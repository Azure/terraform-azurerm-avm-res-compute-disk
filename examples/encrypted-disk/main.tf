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
  name                   = "rg-disk-cmk-${random_string.suffix.result}"
  type                   = "Microsoft.Resources/resourceGroups@2024-03-01"
  response_export_values = []
  tags                   = local.tags
}

module "disk" {
  source = "../../"

  create_option    = "Empty"
  location         = var.location
  name             = "disk-cmk-${random_string.suffix.result}"
  parent_id        = azapi_resource.resource_group.id
  sku_name         = "Premium_LRS"
  disk_size_gb     = 32
  enable_telemetry = var.enable_telemetry
  encryption = {
    disk_encryption_set_id = azapi_resource.disk_encryption_set.id
    type                   = "EncryptionAtRestWithCustomerKey"
  }
  network_access_policy = "DenyAll"
  tags                  = local.tags
}
