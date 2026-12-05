# Role definitions are resolved here, case-insensitively as the AzureRM provider did, rather than by
# the interfaces module, whose lookup is case-sensitive. They are listed in the resource group rather
# than on the disk, so the lookup does not wait for pending changes to the disk
# and a role name that does not exist fails during plan.
data "azapi_resource_list" "role_definitions" {
  count = length(local.all_role_assignments) > 0 ? 1 : 0

  parent_id = var.parent_id
  type      = "Microsoft.Authorization/roleDefinitions@2022-04-01"
  response_export_values = {
    results = "value[].{id: id, role_name: properties.roleName}"
  }
}

module "avm_interfaces" {
  source  = "Azure/avm-utl-interfaces/azure"
  version = "0.9.0"

  location                                  = var.location
  enable_telemetry                          = var.enable_telemetry
  role_assignment_definition_lookup_enabled = false
  role_assignments                          = local.role_assignments
}

resource "azapi_resource" "role_assignments" {
  for_each = var.role_assignments

  name                 = module.avm_interfaces.role_assignments_azapi[jsonencode(["root", each.key])].name
  parent_id            = azapi_resource.this.id
  type                 = var.resource_types.authorization_role_assignments
  body                 = module.avm_interfaces.role_assignments_azapi[jsonencode(["root", each.key])].body
  ignore_body_changes  = length(var.ignore_body_changes.authorization_role_assignments) > 0 ? var.ignore_body_changes.authorization_role_assignments : null
  ignore_casing        = true
  ignore_null_property = true
  # The AzureRM provider replaced a role assignment whenever one of its inputs changed. The inputs are
  # compared, rather than body paths or the resolved role definition ID: Azure normalises role
  # definition IDs, and the role definition lookup is deferred to apply whenever the resource group is
  # not yet known. While the prior value is null, as it is straight after upgrading from AzureRM,
  # nothing is replaced.
  replace_triggers_external_values = {
    condition                              = each.value.condition
    condition_version                      = each.value.condition_version
    delegated_managed_identity_resource_id = each.value.delegated_managed_identity_resource_id
    description                            = each.value.description
    principal_id                           = lower(each.value.principal_id)
    principal_type                         = local.role_assignments[jsonencode(["root", each.key])].principal_type
    role_definition_id_or_name             = lower(each.value.role_definition_id_or_name)
  }
  response_export_values = []
  retry                  = var.retry

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }

  lifecycle {
    # Upgraded assignments keep the GUID azurerm generated, while the interfaces module generates a
    # new one. Replacing the assignment would fail with ScopeLocked under a CanNotDelete lock.
    ignore_changes = [name]

    precondition {
      condition     = strcontains(lower(local.role_assignments[jsonencode(["root", each.key])].role_definition_id_or_name), local.role_definition_resource_substring)
      error_message = "The role definition `${each.value.role_definition_id_or_name}` was not found in the resource group. Use the name of a role definition that can be assigned there, or the role definition's resource ID."
    }
    precondition {
      condition     = each.value.condition != null || each.value.condition_version == null
      error_message = "`condition_version` requires a non-null role assignment `condition`."
    }
  }
}

moved {
  from = azurerm_role_assignment.this
  to   = azapi_resource.role_assignments
}

resource "azapi_resource" "lock" {
  count = var.lock != null ? 1 : 0

  name      = coalesce(var.lock.name, "lock-${var.lock.kind}")
  parent_id = azapi_resource.this.id
  type      = var.resource_types.authorization_locks
  body = {
    properties = merge(
      { level = var.lock.kind },
      { notes = coalesce(var.lock.notes, var.lock.kind == "CanNotDelete" ? "Cannot delete the resource or its child resources." : "Cannot delete or modify the resource or its child resources.") },
    )
  }
  ignore_body_changes    = length(var.ignore_body_changes.authorization_locks) > 0 ? var.ignore_body_changes.authorization_locks : null
  response_export_values = []
  retry                  = var.retry

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }

  # Create the lock last and remove it first. A ReadOnly lock blocks changes to the child resources.
  depends_on = [
    azapi_resource.this,
    azapi_resource.role_assignments,
  ]
}

moved {
  from = azurerm_management_lock.this
  to   = azapi_resource.lock
}

resource "azapi_resource" "this" {
  location  = var.location
  name      = var.name
  parent_id = var.parent_id
  type      = var.resource_types.compute_disks
  body = {
    extendedLocation = var.extended_location != null ? {
      name = var.extended_location.name
      type = var.extended_location.type
    } : null
    properties = {
      availabilityPolicy = var.availability_policy != null ? {
        actionOnDiskDelay = var.availability_policy.action_on_disk_delay
      } : null
      burstingEnabled   = var.on_demand_bursting_enabled
      completionPercent = var.completion_percent
      creationData = {
        createOption         = var.create_option
        elasticSanResourceId = var.elastic_san_resource_id
        galleryImageReference = var.gallery_image_reference != null ? {
          communityGalleryImageId = var.gallery_image_reference.community_gallery_image_id
          id                      = var.gallery_image_reference.id
          lun                     = var.gallery_image_reference.lun
          sharedGalleryImageId    = var.gallery_image_reference.shared_gallery_image_id
        } : null
        imageReference = var.image_reference != null ? {
          communityGalleryImageId = var.image_reference.community_gallery_image_id
          id                      = var.image_reference.id
          lun                     = var.image_reference.lun
          sharedGalleryImageId    = var.image_reference.shared_gallery_image_id
        } : null
        instantAccessDurationMinutes  = var.instant_access_duration_minutes
        logicalSectorSize             = var.logical_sector_size
        performancePlus               = var.performance_plus_enabled
        provisionedBandwidthCopySpeed = var.provisioned_bandwidth_copy_speed
        securityDataUri               = var.security_data_uri
        securityMetadataUri           = var.security_metadata_uri
        sourceResourceId              = var.source_resource_id
        sourceUri                     = var.source_uri
        storageAccountId              = var.storage_account_id
        uploadSizeBytes               = var.upload_size_bytes
      }
      dataAccessAuthMode = var.data_access_auth_mode
      diskAccessId       = var.disk_access_id
      diskIOPSReadOnly   = var.disk_iops_read_only
      diskIOPSReadWrite  = var.disk_iops_read_write
      diskMBpsReadOnly   = var.disk_mbps_read_only
      diskMBpsReadWrite  = var.disk_mbps_read_write
      diskSizeGB         = var.disk_size_gb
      encryption = var.encryption != null ? {
        diskEncryptionSetId = var.encryption.disk_encryption_set_id
        type                = var.encryption.type
      } : null
      encryptionSettingsCollection = var.encryption_settings != null ? {
        enabled = var.encryption_settings.enabled
        encryptionSettings = var.encryption_settings.disk_encryption_key == null && var.encryption_settings.key_encryption_key == null ? [] : [
          for encryption_setting in [var.encryption_settings] : {
            diskEncryptionKey = encryption_setting.disk_encryption_key != null ? {
              secretUrl = encryption_setting.disk_encryption_key.secret_url
              sourceVault = {
                id = encryption_setting.disk_encryption_key.source_vault_id
              }
            } : null
            keyEncryptionKey = encryption_setting.key_encryption_key != null ? {
              keyUrl = encryption_setting.key_encryption_key.key_url
              sourceVault = {
                id = encryption_setting.key_encryption_key.source_vault_id
              }
            } : null
          }
        ]
        encryptionSettingsVersion = var.encryption_settings.encryption_settings_version
      } : null
      hyperVGeneration           = var.hyper_v_generation
      maxShares                  = var.max_shares
      networkAccessPolicy        = var.network_access_policy
      optimizedForFrequentAttach = var.optimized_frequent_attach_enabled
      osType                     = var.os_type
      publicNetworkAccess        = var.public_network_access_enabled ? "Enabled" : "Disabled"
      purchasePlan = var.purchase_plan != null ? {
        name          = var.purchase_plan.name
        product       = var.purchase_plan.product
        promotionCode = var.purchase_plan.promotion_code
        publisher     = var.purchase_plan.publisher
      } : null
      securityProfile = var.security_profile != null ? {
        secureVMDiskEncryptionSetId = var.security_profile.secure_vm_disk_encryption_set_id
        securityType                = var.security_profile.security_type
      } : null
      supportedCapabilities = var.supported_capabilities != null ? {
        acceleratedNetwork      = var.supported_capabilities.accelerated_network
        architecture            = var.supported_capabilities.architecture
        diskControllerTypes     = var.supported_capabilities.disk_controller_types
        supportedSecurityOption = var.supported_capabilities.supported_security_option
      } : null
      supportsHibernation = var.supports_hibernation
      tier                = var.tier
    }
    sku = {
      name = var.sku_name
    }
    zones = var.zone != null ? [var.zone] : null
  }
  ignore_body_changes  = length(var.ignore_body_changes.compute_disks) > 0 ? var.ignore_body_changes.compute_disks : null
  ignore_null_property = true
  replace_triggers_refs = [
    "extendedLocation",
    "properties.creationData.createOption",
    "properties.creationData.galleryImageReference",
    "properties.creationData.imageReference",
    "properties.creationData.logicalSectorSize",
    "properties.creationData.performancePlus",
    "properties.creationData.sourceResourceId",
    "properties.creationData.sourceUri",
    "properties.creationData.storageAccountId",
    "properties.creationData.uploadSizeBytes",
    "properties.encryptionSettingsCollection.encryptionSettingsVersion",
    "properties.hyperVGeneration",
    "properties.osType",
    "properties.securityProfile.securityType",
    "properties.supportsHibernation",
    "zones",
  ]
  response_export_values = []
  retry                  = var.retry
  tags                   = var.tags

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]

    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }

  lifecycle {
    precondition {
      condition     = var.create_option != "Empty" || var.disk_size_gb != null
      error_message = "`disk_size_gb` is required when `create_option` is `Empty`."
    }
    precondition {
      condition     = length(var.private_endpoints) == 0 || var.disk_access_id != null
      error_message = "`disk_access_id` is required when creating private endpoints; private endpoints target Disk Access, not the managed disk."
    }
  }
}

moved {
  from = azurerm_managed_disk.this
  to   = azapi_resource.this
}
