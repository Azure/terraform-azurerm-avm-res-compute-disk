data "azapi_client_config" "current" {}

resource "azapi_resource" "identity" {
  location               = var.location
  name                   = "id-disk-cmk-${random_string.suffix.result}"
  parent_id              = azapi_resource.resource_group.id
  type                   = "Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30"
  response_export_values = ["properties.principalId"]
  tags                   = local.tags
}

resource "azapi_resource" "key_vault" {
  location  = var.location
  name      = "kv-disk-${random_string.suffix.result}"
  parent_id = azapi_resource.resource_group.id
  type      = "Microsoft.KeyVault/vaults@2024-11-01"
  body = {
    properties = {
      tenantId = data.azapi_client_config.current.tenant_id
      sku = {
        family = "A"
        name   = "standard"
      }
      accessPolicies            = []
      enableRbacAuthorization   = true
      enableSoftDelete          = true
      softDeleteRetentionInDays = 7
      enablePurgeProtection     = true
      publicNetworkAccess       = "Disabled"
      networkAcls = {
        bypass        = "AzureServices"
        defaultAction = "Deny"
      }
    }
  }
  response_export_values = []
  tags                   = local.tags
}

resource "azapi_resource" "key" {
  name      = "disk-encryption"
  parent_id = azapi_resource.key_vault.id
  type      = "Microsoft.KeyVault/vaults/keys@2024-11-01"
  body = {
    properties = {
      kty        = "RSA"
      keySize    = 2048
      keyOps     = ["wrapKey", "unwrapKey"]
      attributes = { enabled = true }
      rotationPolicy = {
        attributes = { expiryTime = "P1Y" }
        lifetimeActions = [{
          trigger = { timeAfterCreate = "P90D" }
          action  = { type = "rotate" }
        }]
      }
    }
  }
  response_export_values = ["properties.keyUriWithVersion"]
  tags                   = local.tags
}

resource "random_uuid" "key_access" {}

resource "azapi_resource" "key_access" {
  name      = random_uuid.key_access.result
  parent_id = azapi_resource.key_vault.id
  type      = "Microsoft.Authorization/roleAssignments@2022-04-01"
  body = {
    properties = {
      principalId      = azapi_resource.identity.output.properties.principalId
      principalType    = "ServicePrincipal"
      roleDefinitionId = "${data.azapi_client_config.current.subscription_resource_id}/providers/Microsoft.Authorization/roleDefinitions/e147488a-f6f5-4113-8e2d-b22465e65bf6"
    }
  }
  response_export_values = []
}

resource "azapi_resource" "disk_encryption_set" {
  location  = var.location
  name      = "des-${random_string.suffix.result}"
  parent_id = azapi_resource.resource_group.id
  type      = "Microsoft.Compute/diskEncryptionSets@2025-01-02"
  body = {
    properties = {
      activeKey = {
        keyUrl      = azapi_resource.key.output.properties.keyUriWithVersion
        sourceVault = { id = azapi_resource.key_vault.id }
      }
      encryptionType                    = "EncryptionAtRestWithCustomerKey"
      rotationToLatestKeyVersionEnabled = true
    }
  }
  response_export_values = []
  retry = {
    error_message_regex = ["KeyVaultAccessForbidden", "KeyVaultAccessDenied"]
  }
  tags = local.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azapi_resource.identity.id]
  }

  timeouts {
    create = "15m"
  }

  depends_on = [azapi_resource.key_access]
}
