mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Compute/disks/disk-unit"
      output = {
        properties = {
          customDnsConfigs = []
          networkInterfaces = [{
            id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/networkInterfaces/nic-unit"
          }]
        }
      }
    }
  }
  mock_data "azapi_resource" {
    defaults = { output = { private_ip_address = "10.0.0.4" } }
  }
  mock_data "azapi_resource_list" {
    defaults = {
      output = {
        results = [{
          id        = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/roleDefinitions/acdd72a7-3385-48ef-bd42-f606fba81ae7"
          role_name = "Reader"
        }]
      }
    }
  }
  mock_data "azapi_client_config" {
    defaults = {
      subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
    }
  }
}

mock_provider "random" {
  mock_resource "random_uuid" {
    defaults = { result = "22222222-2222-4222-8222-222222222222" }
  }
}

variables {
  create_option    = "Empty"
  location         = "uksouth"
  name             = "disk-unit"
  parent_id        = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit"
  sku_name         = "Standard_LRS"
  disk_size_gb     = 32
  disk_access_id   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Compute/diskAccesses/access-unit"
  enable_telemetry = false
}

run "omitted_endpoints" {
  command = apply

  assert {
    condition = (
      length(azapi_resource.private_endpoints) == 0 &&
      length(azapi_resource.private_endpoints_unmanaged_dns_zone_groups) == 0 &&
      length(azapi_resource.private_endpoint_locks) == 0 &&
      length(azapi_resource.private_endpoint_role_assignments) == 0 &&
      length(data.azapi_resource_list.role_definitions) == 0 &&
      azapi_resource.this.body.properties.creationData.createOption == "Empty" &&
      azapi_resource.this.body.properties.publicNetworkAccess == "Disabled" &&
      azapi_resource.this.body.properties.creationData.logicalSectorSize == null &&
      azapi_resource.this.body.zones == null
    )
    error_message = "An empty disk must use ARM property names, omit SKU-specific settings, and create no private endpoint extensions by default."
  }
}

run "null_endpoints" {
  command = apply
  variables {
    private_endpoints = null
  }
  assert {
    condition     = length(output.private_endpoints) == 0
    error_message = "Explicit null endpoints must retain the empty-map default."
  }
}

run "managed_defaults_and_nulls" {
  command = apply
  variables {
    lock = { kind = "CanNotDelete" }
    tags = { scenario = "unit" }
    private_endpoints = {
      endpoint = {
        name                          = null
        role_assignments              = null
        lock                          = null
        tags                          = null
        subnet_resource_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/virtualNetworks/vnet-unit/subnets/default"
        subresource_name              = null
        private_dns_zone_resource_ids = null
        ip_configurations = {
          static = { name = "static", private_ip_address = "10.0.0.4", member_name = null }
        }
      }
    }
  }
  assert {
    condition = (
      azapi_resource.private_endpoints["endpoint"].body.properties.privateLinkServiceConnections[0].properties.privateLinkServiceId == var.disk_access_id &&
      azapi_resource.private_endpoints["endpoint"].body.properties.privateLinkServiceConnections[0].properties.groupIds[0] == "disks" &&
      azapi_resource.private_endpoints["endpoint"].body.properties.ipConfigurations[0].properties.memberName == "disks" &&
      azapi_resource.private_endpoints["endpoint"].tags == var.tags &&
      azapi_resource.private_endpoint_locks["endpoint"].body.properties.level == "CanNotDelete" &&
      azapi_resource.lock[0].name == "lock-CanNotDelete" &&
      length(azapi_resource.private_dns_zone_groups) == 0 &&
      output.private_endpoints["endpoint"].private_service_connection[0].private_connection_resource_id == var.disk_access_id &&
      output.private_endpoints["endpoint"].private_service_connection[0].private_ip_address == "10.0.0.4"
    )
    error_message = "Private endpoints must target Disk Access, default to disks, inherit tags/locks and return the NIC private IP."
  }
}

run "managed_explicit_settings" {
  command = apply
  variables {
    private_endpoints = {
      endpoint = {
        name                            = "pep-custom"
        location                        = "ukwest"
        resource_group_name             = "rg-endpoint"
        subnet_resource_id              = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/virtualNetworks/vnet-unit/subnets/default"
        subresource_name                = "custom-subresource"
        network_interface_name          = "nic-custom"
        private_service_connection_name = "connection-custom"
        private_dns_zone_group_name     = "dns-custom"
        private_dns_zone_resource_ids   = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net"]
        tags                            = {}
        ip_configurations = {
          static = { name = "ip-custom", private_ip_address = "10.0.0.6", member_name = "custom-member" }
        }
        lock = { kind = "ReadOnly", name = "lock-custom", notes = "Keep this endpoint." }
        application_security_group_associations = {
          app = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/applicationSecurityGroups/asg-unit"
        }
        role_assignments = {
          named = {
            name                             = "33333333-3333-4333-8333-333333333333"
            role_definition_id_or_name       = "rEaDeR"
            principal_id                     = "11111111-1111-4111-8111-111111111111"
            skip_service_principal_aad_check = true
            description                      = "Endpoint reader."
          }
        }
      }
    }
  }
  assert {
    condition = (
      azapi_resource.private_endpoints["endpoint"].parent_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-endpoint" &&
      azapi_resource.private_endpoints["endpoint"].body.properties.customNetworkInterfaceName == "nic-custom" &&
      azapi_resource.private_endpoints["endpoint"].body.properties.ipConfigurations[0].properties.memberName == "custom-member" &&
      azapi_resource.private_endpoints["endpoint"].body.properties.applicationSecurityGroups[0].id == var.private_endpoints["endpoint"].application_security_group_associations.app &&
      length(azapi_resource.private_endpoints["endpoint"].tags) == 0 &&
      azapi_resource.private_dns_zone_groups["endpoint"].name == "dns-custom" &&
      azapi_resource.private_dns_zone_groups["endpoint"].body.properties.privateDnsZoneConfigs[0].properties.privateDnsZoneId == one(var.private_endpoints["endpoint"].private_dns_zone_resource_ids) &&
      azapi_resource.private_endpoint_locks["endpoint"].body.properties.notes == "Keep this endpoint." &&
      azapi_resource.private_endpoint_role_assignments[jsonencode(["endpoint", "named"])].name == "33333333-3333-4333-8333-333333333333" &&
      azapi_resource.private_endpoint_role_assignments[jsonencode(["endpoint", "named"])].body.properties.principalType == "ServicePrincipal" &&
      endswith(azapi_resource.private_endpoint_role_assignments[jsonencode(["endpoint", "named"])].body.properties.roleDefinitionId, "/acdd72a7-3385-48ef-bd42-f606fba81ae7") &&
      output.private_endpoints["endpoint"].network_interface[0].name == "nic-unit"
    )
    error_message = "Explicit endpoint fields, DNS, ASGs, empty tags, notes, named assignments and case-insensitive role resolution must be preserved."
  }
}

run "unmanaged_dns_and_disabled_lock" {
  command = apply
  variables {
    private_endpoints_manage_dns_zone_group = false
    lock                                    = { kind = "CanNotDelete" }
    private_endpoints = {
      endpoint = {
        subnet_resource_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/virtualNetworks/vnet-unit/subnets/default"
        private_dns_zone_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net"]
        lock                          = { kind = "None" }
      }
    }
  }
  assert {
    condition = (
      length(azapi_resource.private_endpoints) == 0 &&
      length(azapi_resource.private_endpoints_unmanaged_dns_zone_groups) == 1 &&
      length(azapi_resource.private_dns_zone_groups) == 0 &&
      length(azapi_resource.private_endpoint_locks) == 0 &&
      length(output.private_endpoints["endpoint"].private_dns_zone_group) == 0 &&
      output.private_endpoints["endpoint"].id == azapi_resource.private_endpoints_unmanaged_dns_zone_groups["endpoint"].id
    )
    error_message = "Unmanaged DNS must select the existing unmanaged endpoint address without creating DNS groups; None disables inherited endpoint locks."
  }
}

run "root_roles_and_controls" {
  command = apply
  variables {
    retry = {
      error_message_regex  = ["ScopeLocked"]
      interval_seconds     = 10
      max_interval_seconds = 30
    }
    timeouts = { create = "30m", read = "5m", update = "20m", delete = "10m" }
    ignore_body_changes = {
      compute_disks                  = ["properties.tier"]
      authorization_role_assignments = ["properties.description"]
    }
    resource_types = { compute_disks = "Microsoft.Compute/disks@2025-01-02" }
    role_assignments = {
      reader = {
        name                       = "33333333-3333-4333-8333-333333333333"
        role_definition_id_or_name = "/providers/Microsoft.Authorization/roleDefinitions/acdd72a7-3385-48ef-bd42-f606fba81ae7"
        principal_id               = "11111111-1111-4111-8111-111111111111"
        condition                  = "@Resource[Microsoft.Storage/storageAccounts/blobServices/containers:name] StringEquals 'example'"
      }
    }
    public_network_access_enabled = true
    supported_capabilities        = { accelerated_network = true }
    encryption                    = {}
    security_profile              = {}
  }
  assert {
    condition = (
      azapi_resource.this.type == var.resource_types.compute_disks &&
      azapi_resource.this.retry.interval_seconds == 10 &&
      azapi_resource.this.timeouts.create == "30m" &&
      azapi_resource.role_assignments["reader"].timeouts.update == "20m" &&
      azapi_resource.role_assignments["reader"].name == "33333333-3333-4333-8333-333333333333" &&
      azapi_resource.role_assignments["reader"].body.properties.conditionVersion == "2.0" &&
      startswith(azapi_resource.role_assignments["reader"].body.properties.roleDefinitionId, "/subscriptions/00000000-0000-0000-0000-000000000000/") &&
      azapi_resource.this.body.properties.publicNetworkAccess == "Enabled" &&
      azapi_resource.this.body.properties.supportedCapabilities.acceleratedNetwork
    )
    error_message = "The migrated disk must forward AzAPI controls, encode public access as an ARM enum, accept omitted nested options and qualify role IDs."
  }
}

run "encryption_settings_mapping" {
  command = apply
  variables {
    encryption_settings = {
      disk_encryption_key = {
        secret_url      = "https://vault-unit.vault.azure.net/secrets/disk-key/version"
        source_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.KeyVault/vaults/vault-unit"
      }
      encryption_settings_version = "1.1"
    }
  }
  assert {
    condition = (
      length(azapi_resource.this.body.properties.encryptionSettingsCollection.encryptionSettings) == 1 &&
      azapi_resource.this.body.properties.encryptionSettingsCollection.enabled &&
      azapi_resource.this.body.properties.encryptionSettingsCollection.encryptionSettings[0].diskEncryptionKey.secretUrl == var.encryption_settings.disk_encryption_key.secret_url &&
      azapi_resource.this.body.properties.encryptionSettingsCollection.encryptionSettings[0].diskEncryptionKey.sourceVault.id == var.encryption_settings.disk_encryption_key.source_vault_id &&
      azapi_resource.this.body.properties.encryptionSettingsCollection.encryptionSettings[0].keyEncryptionKey == null &&
      azapi_resource.this.body.properties.encryptionSettingsCollection.encryptionSettingsVersion == "1.1"
    )
    error_message = "The encryption settings object must map into a one-item ARM array, keeping absent keys null."
  }
}

run "disabled_encryption_settings" {
  command = apply
  variables {
    encryption_settings = { enabled = false }
  }
  assert {
    condition = (
      !azapi_resource.this.body.properties.encryptionSettingsCollection.enabled &&
      length(azapi_resource.this.body.properties.encryptionSettingsCollection.encryptionSettings) == 0
    )
    error_message = "Disabling Azure Disk Encryption without keys must not emit an empty key object."
  }
}

run "elastic_san_snapshot" {
  command = apply
  variables {
    create_option           = "CopyFromSanSnapshot"
    elastic_san_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.ElasticSan/elasticSans/san-unit/volumeGroups/group-unit/snapshots/snapshot-unit"
  }
  assert {
    condition     = azapi_resource.this.body.properties.creationData.elasticSanResourceId == var.elastic_san_resource_id
    error_message = "A volume-group snapshot ID must be accepted and forwarded to ARM."
  }
}

run "reject_missing_disk_access" {
  command = plan
  variables {
    disk_access_id = null
    private_endpoints = {
      endpoint = {
        subnet_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/virtualNetworks/vnet-unit/subnets/default"
      }
    }
  }
  expect_failures = [azapi_resource.this]
}

run "reject_missing_empty_disk_size" {
  command = plan
  variables {
    disk_size_gb = null
  }
  expect_failures = [azapi_resource.this]
}

run "reject_invalid_subnet" {
  command = plan
  variables {
    private_endpoints = { endpoint = { subnet_resource_id = "not-a-subnet-id" } }
  }
  expect_failures = [var.private_endpoints]
}

run "reject_invalid_dns_zone" {
  command = plan
  variables {
    private_endpoints = {
      endpoint = {
        subnet_resource_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/virtualNetworks/vnet-unit/subnets/default"
        private_dns_zone_resource_ids = ["not-a-dns-zone-id"]
      }
    }
  }
  expect_failures = [var.private_endpoints]
}

run "reject_invalid_security_group" {
  command = plan
  variables {
    private_endpoints = {
      endpoint = {
        subnet_resource_id                      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-unit/providers/Microsoft.Network/virtualNetworks/vnet-unit/subnets/default"
        application_security_group_associations = { app = "not-an-asg-id" }
      }
    }
  }
  expect_failures = [var.private_endpoints]
}

run "reject_invalid_delegated_identity" {
  command = plan
  variables {
    role_assignments = {
      reader = {
        role_definition_id_or_name             = "Reader"
        principal_id                           = "11111111-1111-4111-8111-111111111111"
        delegated_managed_identity_resource_id = "not-an-identity-id"
      }
    }
  }
  expect_failures = [var.role_assignments]
}

run "reject_condition_version_without_condition" {
  command = plan
  variables {
    role_assignments = {
      reader = {
        role_definition_id_or_name = "Reader"
        principal_id               = "11111111-1111-4111-8111-111111111111"
        condition_version          = "2.0"
      }
    }
  }
  expect_failures = [azapi_resource.role_assignments]
}
