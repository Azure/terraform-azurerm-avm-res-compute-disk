provider "azapi" {}

data "azapi_client_config" "current" {}

resource "random_string" "suffix" {
  length  = 8
  lower   = true
  numeric = true
  special = false
  upper   = false
}

resource "azapi_resource" "resource_group" {
  location               = var.location
  name                   = "rg-disk-public-${random_string.suffix.result}"
  type                   = "Microsoft.Resources/resourceGroups@2024-03-01"
  response_export_values = []
  tags                   = local.tags
}

module "disk" {
  source = "../../"

  create_option                 = "Empty"
  location                      = var.location
  name                          = "disk-public-${random_string.suffix.result}"
  parent_id                     = azapi_resource.resource_group.id
  sku_name                      = "Premium_LRS"
  data_access_auth_mode         = "AzureActiveDirectory"
  disk_size_gb                  = 32
  enable_telemetry              = var.enable_telemetry
  network_access_policy         = "AllowAll"
  public_network_access_enabled = true
  role_assignments = {
    reader = {
      principal_id               = data.azapi_client_config.current.object_id
      role_definition_id_or_name = "Reader"
      description                = "Read-only management access for the deployment identity."
    }
  }
  tags = local.tags
}
