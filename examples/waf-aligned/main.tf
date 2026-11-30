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
  name                   = "rg-disk-waf-${random_string.suffix.result}"
  type                   = "Microsoft.Resources/resourceGroups@2024-03-01"
  response_export_values = []
  tags                   = local.tags
}

resource "azapi_resource" "virtual_network" {
  location  = var.location
  name      = "vnet-disk-${random_string.suffix.result}"
  parent_id = azapi_resource.resource_group.id
  type      = "Microsoft.Network/virtualNetworks@2025-05-01"
  body = {
    properties = {
      addressSpace = { addressPrefixes = ["192.168.0.0/24"] }
    }
  }
  response_export_values = []
  tags                   = local.tags
}

resource "azapi_resource" "subnet" {
  name      = "private-endpoints"
  parent_id = azapi_resource.virtual_network.id
  type      = "Microsoft.Network/virtualNetworks/subnets@2025-05-01"
  body = {
    properties = {
      addressPrefix                  = "192.168.0.0/24"
      privateEndpointNetworkPolicies = "Disabled"
    }
  }
  response_export_values = []
}

resource "azapi_resource" "private_dns_zone" {
  location               = "global"
  name                   = "privatelink.blob.core.windows.net"
  parent_id              = azapi_resource.resource_group.id
  type                   = "Microsoft.Network/privateDnsZones@2024-06-01"
  response_export_values = []
  retry = {
    error_message_regex  = ["(?s)CannotDeleteResource.*virtualNetworkLinks"]
    interval_seconds     = 5
    max_interval_seconds = 30
  }
  tags = local.tags

  timeouts {
    delete = "3m"
  }
}

resource "azapi_resource" "dns_link" {
  location  = "global"
  name      = "disk-vnet"
  parent_id = azapi_resource.private_dns_zone.id
  type      = "Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01"
  body = {
    properties = {
      registrationEnabled = false
      virtualNetwork      = { id = azapi_resource.virtual_network.id }
    }
  }
  response_export_values = []
  tags                   = local.tags
}

resource "azapi_resource" "disk_access" {
  location               = var.location
  name                   = "da-waf-${random_string.suffix.result}"
  parent_id              = azapi_resource.resource_group.id
  type                   = "Microsoft.Compute/diskAccesses@2025-01-02"
  body                   = { properties = {} }
  response_export_values = []
  tags                   = local.tags
}

module "disk" {
  source = "../../"

  create_option         = "Empty"
  location              = var.location
  name                  = "disk-waf-${random_string.suffix.result}"
  parent_id             = azapi_resource.resource_group.id
  sku_name              = "Premium_ZRS"
  data_access_auth_mode = "AzureActiveDirectory"
  disk_access_id        = azapi_resource.disk_access.id
  disk_size_gb          = 32
  enable_telemetry      = var.enable_telemetry
  lock = {
    kind = "CanNotDelete"
  }
  private_endpoints = {
    primary = {
      subnet_resource_id            = azapi_resource.subnet.id
      private_dns_zone_resource_ids = [azapi_resource.private_dns_zone.id]
    }
  }
  tags = local.tags
}
