variable "create_option" {
  type        = string
  description = "The method used to create the managed disk. Changing this forces a new resource to be created. Use `Empty` with `disk_size_gb` to create a new data disk."
  nullable    = false

  validation {
    condition     = contains(["Attach", "Copy", "CopyStart", "CopyFromSanSnapshot", "Empty", "FromImage", "Import", "ImportSecure", "Restore", "Upload", "UploadPreparedSecure"], var.create_option)
    error_message = "The create option must be one of: 'Attach', 'Copy', 'CopyStart', 'CopyFromSanSnapshot', 'Empty', 'FromImage', 'Import', 'ImportSecure', 'Restore', 'Upload', 'UploadPreparedSecure'."
  }
}

variable "location" {
  type        = string
  description = "Azure region where the resource should be deployed."
  nullable    = false
}

variable "name" {
  type        = string
  description = "The name of the managed disk."
  nullable    = false

  validation {
    error_message = "The name must contain 1 to 80 characters, begin with a letter or number, end with a letter, number or underscore, and contain only letters, numbers, underscores, periods, or hyphens."
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9_.-]{0,78}[A-Za-z0-9_])?$", var.name))
  }
}

variable "parent_id" {
  type        = string
  description = "The fully-qualified ARM resource ID of the existing resource group into which the managed disk will be deployed."
  nullable    = false

  validation {
    condition     = can(provider::azapi::parse_resource_id("Microsoft.Resources/resourceGroups", var.parent_id))
    error_message = "`parent_id` must be a valid Azure resource group resource ID."
  }
}

variable "sku_name" {
  type        = string
  description = "The managed disk SKU: `Standard_LRS`, `Premium_LRS`, `StandardSSD_LRS`, `UltraSSD_LRS`, `PremiumV2_LRS`, `Premium_ZRS`, or `StandardSSD_ZRS`."
  nullable    = false

  validation {
    condition     = contains(["Standard_LRS", "Premium_LRS", "StandardSSD_LRS", "UltraSSD_LRS", "PremiumV2_LRS", "Premium_ZRS", "StandardSSD_ZRS"], var.sku_name)
    error_message = "The SKU name must be one of: 'Standard_LRS', 'Premium_LRS', 'StandardSSD_LRS', 'UltraSSD_LRS', 'PremiumV2_LRS', 'Premium_ZRS', 'StandardSSD_ZRS'."
  }
}

variable "availability_policy" {
  type = object({
    action_on_disk_delay = string
  })
  default     = null
  description = <<DESCRIPTION
 (Optional) Determines on how to handle disks with slow I/O.

- `action_on_disk_delay` - (Required) The action to take when a disk experiences slow I/O. Possible values are `\"AutomaticReattach\"` and `\"None\"`.
DESCRIPTION

  validation {
    condition     = var.availability_policy == null || contains(["AutomaticReattach", "None"], var.availability_policy.action_on_disk_delay)
    error_message = "The action_on_disk_delay must be one of 'AutomaticReattach' or 'None'."
  }
}

variable "completion_percent" {
  type        = number
  default     = null
  description = "(Optional) Percentage complete for the background copy when a resource is created via the CopyStart operation.."
}

variable "data_access_auth_mode" {
  type        = string
  default     = null
  description = "(Optional) The data access authentication mode for the managed disk. Possible values are `None` and `AzureActiveDirectory`."

  validation {
    condition     = var.data_access_auth_mode == null || contains(["None", "AzureActiveDirectory"], var.data_access_auth_mode)
    error_message = "The data_access_auth_mode must be either 'None', 'AzureActiveDirectory', or null."
  }
}

variable "disk_access_id" {
  type        = string
  default     = null
  description = "(Optional) The ID of the disk access resource for using private endpoints on disks."

  validation {
    condition     = var.disk_access_id == null || can(provider::azapi::parse_resource_id("Microsoft.Compute/diskAccesses", var.disk_access_id))
    error_message = "`disk_access_id` must be a valid Disk Access resource ID, or null."
  }
}

variable "disk_iops_read_only" {
  type        = number
  default     = null
  description = "(Optional) The number of IOPS allowed across all VMs mounting the shared disk as read-only; only settable for UltraSSD disks and PremiumV2 disks with shared disk enabled. One operation can transfer between 4k and 256k bytes."
}

variable "disk_iops_read_write" {
  type        = number
  default     = null
  description = "(Optional) The number of IOPS allowed for this disk; only settable for UltraSSD disks and PremiumV2 disks. One operation can transfer between 4k and 256k bytes."
}

variable "disk_mbps_read_only" {
  type        = number
  default     = null
  description = "(Optional) The bandwidth allowed across all VMs mounting the shared disk as read-only; only settable for UltraSSD disks and PremiumV2 disks with shared disk enabled. MBps means millions of bytes per second."
}

variable "disk_mbps_read_write" {
  type        = number
  default     = null
  description = "(Optional) The bandwidth allowed for this disk; only settable for UltraSSD disks and PremiumV2 disks. MBps means millions of bytes per second."
}

variable "disk_size_gb" {
  type        = number
  default     = null
  description = "The disk size in GiB. Required when `create_option` is `Empty`. For `Copy` or `FromImage`, the value must be at least the source size. Existing disks can only be expanded."
}

variable "elastic_san_resource_id" {
  type        = string
  default     = null
  description = "(Optional) The ID of the Elastic SAN resource to associate with this Managed Disk. Required if createOption is CopyFromSanSnapshot. This is the ARM id of the source elastic san volume snapshot."

  validation {
    condition     = var.elastic_san_resource_id == null || can(provider::azapi::parse_resource_id("Microsoft.ElasticSan/elasticSans/volumeGroups/snapshots", var.elastic_san_resource_id))
    error_message = "`elastic_san_resource_id` must be a valid Elastic SAN volume snapshot resource ID, or null."
  }
}

variable "enable_telemetry" {
  type        = bool
  default     = true
  description = <<DESCRIPTION
This variable controls whether or not telemetry is enabled for the module.
For more information see <https://aka.ms/avm/telemetryinfo>.
If it is set to false, then no telemetry will be collected.
DESCRIPTION
  nullable    = false
}

variable "encryption" {
  type = object({
    disk_encryption_set_id = optional(string)
    type                   = optional(string)
  })
  default     = null
  description = <<DESCRIPTION
(Optional) Specifies the encryption settings for the managed disk.

- `disk_encryption_set_id` - (Optional) The ID of a Disk Encryption Set which should be used to encrypt this Managed Disk.
- `type` - (Optional) The type of encryption. Possible values are `EncryptionAtRestWithCustomerKey`, `EncryptionAtRestWithPlatformAndCustomerKeys` and `EncryptionAtRestWithPlatformKey`.
DESCRIPTION

  validation {
    condition     = var.encryption == null ? true : var.encryption.type == null ? true : contains(["EncryptionAtRestWithCustomerKey", "EncryptionAtRestWithPlatformAndCustomerKeys", "EncryptionAtRestWithPlatformKey"], var.encryption.type)
    error_message = "The encryption type must be one of 'EncryptionAtRestWithCustomerKey', 'EncryptionAtRestWithPlatformAndCustomerKeys', or 'EncryptionAtRestWithPlatformKey' if specified."
  }
  validation {
    condition     = var.encryption == null ? true : var.encryption.disk_encryption_set_id == null || can(provider::azapi::parse_resource_id("Microsoft.Compute/diskEncryptionSets", var.encryption.disk_encryption_set_id))
    error_message = "`encryption.disk_encryption_set_id` must be a valid Disk Encryption Set resource ID, or null."
  }
}

variable "encryption_settings" {
  type = object({
    enabled = optional(bool, true)
    disk_encryption_key = optional(object({
      secret_url      = string
      source_vault_id = string
    }))
    key_encryption_key = optional(object({
      key_url         = string
      source_vault_id = string
    }))
    encryption_settings_version = optional(string)
  })
  default     = null
  description = <<DESCRIPTION
Azure Disk Encryption settings. These reference existing Key Vault keys and secrets; they do not enable server-side customer-managed encryption. Use `encryption` for that scenario.

 - `enabled` - Whether Azure Disk Encryption is enabled. Defaults to true when this object is supplied.

 ---
 `disk_encryption_key` block supports the following:
 - `secret_url` - (Required) The versioned URL of the Key Vault secret used as the Disk Encryption Key.
 - `source_vault_id` - (Required) The ARM resource ID of the source Key Vault.

 ---
 `key_encryption_key` block supports the following:
 - `key_url` - (Required) The versioned URL of the Key Vault key used as the Key Encryption Key.
- `source_vault_id` - (Required) The ARM resource ID of the source Key Vault.
- `encryption_settings_version` - (Optional) The version of the encryption settings. Once this field is set, it cannot be overwritten. Possible values are `1.0` and `1.1`.
DESCRIPTION

  validation {
    condition = var.encryption_settings == null ? true : alltrue([
      for key in [var.encryption_settings.disk_encryption_key, var.encryption_settings.key_encryption_key] :
      key == null ? true : can(provider::azapi::parse_resource_id("Microsoft.KeyVault/vaults", key.source_vault_id))
    ])
    error_message = "Each encryption setting's `source_vault_id` must be a valid Key Vault resource ID."
  }
}

variable "extended_location" {
  type = object({
    name = string
    type = optional(string, "EdgeZone")
  })
  default     = null
  description = <<DESCRIPTION
 (Optional) Specifies the extended location for the Managed Disk.

- `name` - (Required) The name of the extended location.
- `type` - (Optional) The type of the extended location. Defaults to `EdgeZone`.
DESCRIPTION

  validation {
    condition     = var.extended_location == null || var.extended_location.type == "EdgeZone"
    error_message = "The extended location type must be 'EdgeZone' if specified."
  }
}

variable "gallery_image_reference" {
  type = object({
    community_gallery_image_id = optional(string)
    id                         = optional(string)
    lun                        = optional(number)
    shared_gallery_image_id    = optional(string)
  })
  default     = null
  description = <<DESCRIPTION
- `community_gallery_image_id` - (Optional) A relative uri containing a community Azure Compute Gallery image reference..
- `id` - (Required) A relative uri containing either a Platform Image Repository, user image, or Azure Compute Gallery image reference.
- `lun` - (Optional) If the disk is created from an image's data disk, this is an index that indicates which of the data disks in the image to use. For OS disks, this field is null..
- `shared_gallery_image_id` - (Optional) 	A relative uri containing a direct shared Azure Compute Gallery image reference..
DESCRIPTION
}

variable "hyper_v_generation" {
  type        = string
  default     = null
  description = "(Optional) The HyperV Generation of the Disk when the source of an `Import` or `Copy` operation targets a source that contains an operating system. Possible values are `V1` and `V2`. For `ImportSecure` it must be set to `V2`. Changing this forces a new resource to be created."

  validation {
    condition     = var.hyper_v_generation == null || contains(["V1", "V2"], var.hyper_v_generation)
    error_message = "The hyper_v_generation must be either 'V1' or 'V2' if specified."
  }
}

variable "ignore_body_changes" {
  type = object({
    authorization_locks                               = optional(list(string), [])
    authorization_role_assignments                    = optional(list(string), [])
    compute_disks                                     = optional(list(string), [])
    network_private_endpoints                         = optional(list(string), [])
    network_private_endpoints_private_dns_zone_groups = optional(list(string), [])
  })
  default     = {}
  description = <<DESCRIPTION
Paths in each resource's `body` whose changes the AzAPI provider ignores. Prefer Terraform's `lifecycle.ignore_changes` when the paths are static; use this variable when the paths must be derived from variables or other non-static values.

Paths use dot notation, for example `properties.sku.name`. Individual list items cannot be targeted - ignore the whole list property instead. Configuration changes at an ignored path are **not** sent to Azure until that path is removed from the list.

Supplying a non-empty value requires Terraform 1.11 or later, because `ignore_body_changes` is a write-only argument. Changes take effect only after an apply, because the value is held in provider-private state.

- `authorization_locks` - Ignored body paths for disk and private endpoint locks.
- `authorization_role_assignments` - Ignored body paths for disk and private endpoint role assignments.
- `compute_disks` - Ignored body paths for the managed disk.
- `network_private_endpoints` - Ignored body paths for private endpoints.
- `network_private_endpoints_private_dns_zone_groups` - Ignored body paths for private DNS zone groups.
DESCRIPTION
  nullable    = false
}

variable "image_reference" {
  type = object({
    community_gallery_image_id = optional(string, null)
    id                         = optional(string, null)
    lun                        = optional(number, null)
    shared_gallery_image_id    = optional(string, null)
  })
  default     = null
  description = <<DESCRIPTION
(Optional) Existing platform/marketplace disk image to copy when `create_option` is `FromImage`. This field cannot be specified if gallery_image_reference_id is specified. Changing this forces a new resource to be created.
- `community_gallery_image_id` - (Optional) The ID of the community gallery image to use.
- `id` - (Optional) The ID of the image to use.
- `lun` - (Optional) The logical unit number of the image to use.
- `shared_gallery_image_id` - (Optional) The ID of the shared gallery image to use.
DESCRIPTION
}

variable "instant_access_duration_minutes" {
  type        = number
  default     = null
  description = "(Optional) The duration in minutes for which the disk should be instantly accessible. Minimum value is `1`."

  validation {
    condition     = var.instant_access_duration_minutes == null || var.instant_access_duration_minutes >= 1
    error_message = "The instant access duration must be at least 1 minute."
  }
}

variable "lock" {
  type = object({
    kind  = string
    name  = optional(string, null)
    notes = optional(string, null)
  })
  default     = null
  description = <<DESCRIPTION
Controls the Resource Lock configuration for this resource. The following properties can be specified:

- `kind` - (Required) The type of lock. Possible values are `\"CanNotDelete\"` and `\"ReadOnly\"`.
- `name` - (Optional) The name of the lock. If not specified, a name will be generated based on the `kind` value. Changing this forces the creation of a new resource.
- `notes` - (Optional) Notes about the lock. This value maps to `Microsoft.Authorization/locks.properties.notes`.
DESCRIPTION

  validation {
    condition     = var.lock != null ? contains(["CanNotDelete", "ReadOnly"], var.lock.kind) : true
    error_message = "Lock kind must be either `\"CanNotDelete\"` or `\"ReadOnly\"`."
  }
}

variable "logical_sector_size" {
  type        = number
  default     = null
  description = "Logical sector size in bytes for Ultra or Premium SSD v2 disks: `512` or `4096`. Null uses the service default and omits the property for other SKUs. Changing this forces a new resource to be created."

  validation {
    condition     = var.logical_sector_size == null || var.logical_sector_size == 512 || var.logical_sector_size == 4096
    error_message = "The logical sector size must be either 512 or 4096."
  }
}

variable "max_shares" {
  type        = number
  default     = null
  description = "(Optional) The maximum number of VMs that can attach to the disk at the same time. Value greater than one indicates a disk that can be mounted on multiple VMs at the same time."
}

variable "network_access_policy" {
  type        = string
  default     = "AllowPrivate"
  description = "(Optional) Policy for accessing the disk via network. Allowed values are `AllowAll`, `AllowPrivate`, and `DenyAll`.  Defaults to `AllowPrivate`"
  nullable    = false

  validation {
    condition     = contains(["AllowAll", "AllowPrivate", "DenyAll"], var.network_access_policy)
    error_message = "`network_access_policy` must be `AllowAll`, `AllowPrivate`, or `DenyAll`."
  }
}

variable "on_demand_bursting_enabled" {
  type        = bool
  default     = null
  description = "(Optional) Specifies if On-Demand Bursting is enabled for the Managed Disk."
}

variable "optimized_frequent_attach_enabled" {
  type        = bool
  default     = null
  description = "(Optional) Specifies whether this Managed Disk should be optimized for frequent disk attachments (where a disk is attached/detached more than 5 times in a day). Defaults to `false`."
}

variable "os_type" {
  type        = string
  default     = null
  description = "(Optional) Specify a value when the source of an `Import`, `ImportSecure` or `Copy` operation targets a source that contains an operating system. Valid values are `Linux` or `Windows`."

  validation {
    condition     = var.os_type == null || contains(["Linux", "Windows"], var.os_type)
    error_message = "The os_type must be either 'Linux' or 'Windows' if specified."
  }
}

variable "performance_plus_enabled" {
  type        = bool
  default     = null
  description = "(Optional) Specifies whether Performance Plus is enabled for this Managed Disk. Defaults to `false`. Changing this forces a new resource to be created."
}

variable "private_endpoints" {
  type = map(object({
    name = optional(string, null)
    role_assignments = optional(map(object({
      name                                   = optional(string, null)
      role_definition_id_or_name             = string
      principal_id                           = string
      description                            = optional(string, null)
      skip_service_principal_aad_check       = optional(bool, false)
      condition                              = optional(string, null)
      condition_version                      = optional(string, null)
      delegated_managed_identity_resource_id = optional(string, null)
      principal_type                         = optional(string, null)
    })), {})
    lock = optional(object({
      kind  = string
      name  = optional(string, null)
      notes = optional(string, null)
    }), null)
    tags                                    = optional(map(string), null)
    subnet_resource_id                      = string
    subresource_name                        = optional(string, null)
    private_dns_zone_group_name             = optional(string, "default")
    private_dns_zone_resource_ids           = optional(set(string), [])
    application_security_group_associations = optional(map(string), {})
    private_service_connection_name         = optional(string, null)
    network_interface_name                  = optional(string, null)
    location                                = optional(string, null)
    resource_group_name                     = optional(string, null)
    ip_configurations = optional(map(object({
      name               = string
      private_ip_address = string
      member_name        = optional(string)
    })), {})
  }))
  default     = {}
  description = <<DESCRIPTION
A map of private endpoints to create on the disk access resource. The map key is deliberately arbitrary to avoid issues where map keys maybe unknown at plan time.

- `name` - (Optional) The name of the private endpoint. One will be generated if not set.
- `role_assignments` - (Optional) A map of role assignments to create on the private endpoint. The map key is deliberately arbitrary to avoid issues where map keys maybe unknown at plan time. See `var.role_assignments` for more information.
  - `name` - (Optional) The name of the role assignment. If not set, a random UUID will be generated. Changing this forces the creation of a new resource.
  - `role_definition_id_or_name` - The ID or name of the role definition to assign to the principal.
  - `principal_id` - The ID of the principal to assign the role to.
  - `description` - (Optional) The description of the role assignment.
  - `skip_service_principal_aad_check` - (Optional) If set to true, skips the Azure Active Directory check for the service principal in the tenant. Defaults to false.
  - `condition` - (Optional) The condition which will be used to scope the role assignment.
  - `condition_version` - (Optional) The version of the condition syntax. Leave as `null` if you are not using a condition, if you are then valid values are '2.0'.
  - `delegated_managed_identity_resource_id` - (Optional) The delegated Azure Resource Id which contains a Managed Identity. Changing this forces a new resource to be created. This field is only used in cross-tenant scenario.
  - `principal_type` - (Optional) The type of the `principal_id`. Possible values are `User`, `Group` and `ServicePrincipal`. It is necessary to explicitly set this attribute when creating role assignments if the principal creating the assignment is constrained by ABAC rules that filters on the PrincipalType attribute.
- `lock` - (Optional) Overrides the inherited disk lock. Possible values are `None`, `CanNotDelete`, and `ReadOnly`; `None` disables the inherited lock for this endpoint.
  - `kind` - (Required) The type of lock. Possible values are `\"CanNotDelete\"` and `\"ReadOnly\"`.
  - `name` - (Optional) The name of the lock. If not specified, a name will be generated based on the `kind` value. Changing this forces the creation of a new resource.
  - `notes` - (Optional) Notes about the lock. This value maps to `Microsoft.Authorization/locks.properties.notes`.
- `tags` - (Optional) Replaces the module tags for this endpoint. Null inherits module tags; an empty map applies no tags.
- `subnet_resource_id` - The resource ID of the subnet to deploy the private endpoint in.
- `subresource_name` (Optional) - The target subresource, defaulting to `disks`.
- `private_dns_zone_group_name` - (Optional) The name of the private DNS zone group. One will be generated if not set.
- `private_dns_zone_resource_ids` - (Optional) A set of resource IDs of private DNS zones to associate with the private endpoint. If not set, no zone groups will be created and the private endpoint will not be associated with any private DNS zones. DNS records must be managed external to this module.
- `application_security_group_associations` - (Optional) A map of resource IDs of application security groups to associate with the private endpoint. The map key is deliberately arbitrary to avoid issues where map keys maybe unknown at plan time.
- `private_service_connection_name` - (Optional) The name of the private service connection. One will be generated if not set.
- `network_interface_name` - (Optional) The name of the network interface. One will be generated if not set.
- `location` - (Optional) The Azure location where the resources will be deployed. Defaults to the location of the resource group.
- `resource_group_name` - (Optional) The resource group where the resources will be deployed. Defaults to the resource group of this resource.
- `ip_configurations` - (Optional) A map of IP configurations to create on the private endpoint. If not specified the platform will create one. The map key is deliberately arbitrary to avoid issues where map keys maybe unknown at plan time.
  - `name` - The name of the IP configuration.
  - `private_ip_address` - The private IP address of the IP configuration.
  - `member_name` - (Optional) The private IP configuration member name.
DESCRIPTION
  nullable    = false

  validation {
    condition = alltrue([
      for _, v in var.private_endpoints :
      can(provider::azapi::parse_resource_id("Microsoft.Network/virtualNetworks/subnets", v.subnet_resource_id))
    ])
    error_message = "Each `private_endpoints[*].subnet_resource_id` must be a valid subnet resource ID."
  }
  validation {
    condition = alltrue(flatten([
      for _, v in var.private_endpoints : [
        for id in v.private_dns_zone_resource_ids :
        can(provider::azapi::parse_resource_id("Microsoft.Network/privateDnsZones", id))
      ]
    ]))
    error_message = "Each entry in `private_endpoints[*].private_dns_zone_resource_ids` must be a valid private DNS zone resource ID."
  }
  validation {
    condition = alltrue(flatten([
      for _, v in var.private_endpoints : [
        for _, asg in v.application_security_group_associations :
        can(provider::azapi::parse_resource_id("Microsoft.Network/applicationSecurityGroups", asg))
      ]
    ]))
    error_message = "Each value in `private_endpoints[*].application_security_group_associations` must be a valid application security group resource ID."
  }
  validation {
    condition = alltrue(flatten([
      for _, v in var.private_endpoints : [
        for _, ra in v.role_assignments :
        ra.delegated_managed_identity_resource_id == null || can(provider::azapi::parse_resource_id("Microsoft.ManagedIdentity/userAssignedIdentities", ra.delegated_managed_identity_resource_id))
      ]
    ]))
    error_message = "Each `private_endpoints[*].role_assignments[*].delegated_managed_identity_resource_id` must be a valid user-assigned managed identity resource ID, or null."
  }
}

# This variable is used to determine if the private_dns_zone_group block should be included,
# or if it is to be managed externally, e.g. using Azure Policy.
# https://github.com/Azure/terraform-azurerm-avm-res-keyvault-vault/issues/32
# Alternatively you can use AzAPI, which does not have this issue.
variable "private_endpoints_manage_dns_zone_group" {
  type        = bool
  default     = true
  description = "Whether to manage private DNS zone groups with this module. If set to false, you must manage private DNS zone groups externally, e.g. using Azure Policy."
  nullable    = false
}

variable "provisioned_bandwidth_copy_speed" {
  type        = string
  default     = null
  description = "(Optional) If this field is set on a snapshot and createOption is CopyStart, the snapshot will be copied at a quicker speed. Possible values are 'Enhanced' and 'None'."

  validation {
    condition     = var.provisioned_bandwidth_copy_speed == null || contains(["Enhanced", "None"], var.provisioned_bandwidth_copy_speed)
    error_message = "The provisioned bandwidth copy speed must be either 'Enhanced', 'None', or null."
  }
}

variable "public_network_access_enabled" {
  type        = bool
  default     = false
  description = "(Optional) Whether it is allowed to access the disk via public network. Defaults to `false`."
  nullable    = false
}

variable "purchase_plan" {
  type = object({
    name           = string
    product        = string
    promotion_code = optional(string, null)
    publisher      = string
  })
  default     = null
  description = <<DESCRIPTION
(Optional) The purchase plan for the disk.
- `name` - The PLAN ID.
- `product` - The product of the purchase plan.
- `promotion_code` - (Optional) The promotion code for the purchase plan.
- `publisher` - The publisher of the purchase plan.
DESCRIPTION
}

variable "resource_types" {
  type = object({
    authorization_locks                               = optional(string, "Microsoft.Authorization/locks@2020-05-01")
    authorization_role_assignments                    = optional(string, "Microsoft.Authorization/roleAssignments@2022-04-01")
    compute_disks                                     = optional(string, "Microsoft.Compute/disks@2026-03-02")
    network_private_endpoints                         = optional(string, "Microsoft.Network/privateEndpoints@2025-05-01")
    network_private_endpoints_private_dns_zone_groups = optional(string, "Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2025-05-01")
  })
  default     = {}
  description = <<DESCRIPTION
Override the AzAPI resource types and API versions used by this module.

- `authorization_locks` - Disk and private endpoint management locks.
- `authorization_role_assignments` - Disk and private endpoint role assignments.
- `compute_disks` - Resource type and API version for the managed disk.
- `network_private_endpoints` - Resource type and API version for network private endpoints.
- `network_private_endpoints_private_dns_zone_groups` - Resource type and API version for network private endpoints private DNS zone groups.

DESCRIPTION
  nullable    = false
}

variable "retry" {
  type = object({
    error_message_regex  = optional(list(string))
    interval_seconds     = optional(number)
    max_interval_seconds = optional(number)
  })
  default     = null
  description = <<DESCRIPTION
Retry configuration applied to every `azapi` resource managed by the module (root resource and all submodules). Defaults to `null` (no custom retry).

- `error_message_regex`  - (Optional) A list of regex patterns matching error messages that trigger a retry.
- `interval_seconds`     - (Optional) Initial interval between retries in seconds.
- `max_interval_seconds` - (Optional) Maximum interval between retries in seconds.

See <https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource#retry> for full semantics.
DESCRIPTION
}

variable "role_assignments" {
  type = map(object({
    name                                   = optional(string, null)
    role_definition_id_or_name             = string
    principal_id                           = string
    description                            = optional(string, null)
    skip_service_principal_aad_check       = optional(bool, false)
    condition                              = optional(string, null)
    condition_version                      = optional(string, null)
    delegated_managed_identity_resource_id = optional(string, null)
    principal_type                         = optional(string, null)
  }))
  default     = {}
  description = <<DESCRIPTION
A map of role assignments to create on the managed disk. The map key is deliberately arbitrary to avoid issues where map keys maybe unknown at plan time.

- `name` - (Optional) The name of the role assignment. If not set, a random UUID will be generated. Changing this forces the creation of a new resource.
- `role_definition_id_or_name` - The ID or name of the role definition to assign to the principal.
- `principal_id` - The ID of the principal to assign the role to.
- `description` - (Optional) The description of the role assignment.
- `skip_service_principal_aad_check` - If set to true, skips the Azure Active Directory check for the service principal in the tenant. Defaults to false.
- `condition` - (Optional) The condition which will be used to scope the role assignment.
- `condition_version` - (Optional) The version of the condition syntax. Leave as `null` if you are not using a condition, if you are then valid values are '2.0'.
- `delegated_managed_identity_resource_id` - (Optional) The delegated Azure Resource Id which contains a Managed Identity. Changing this forces a new resource to be created. This field is only used in cross-tenant scenario.
- `principal_type` - (Optional) The type of the `principal_id`. Possible values are `User`, `Group` and `ServicePrincipal`. It is necessary to explicitly set this attribute when creating role assignments if the principal creating the assignment is constrained by ABAC rules that filters on the PrincipalType attribute.

> Note: only set `skip_service_principal_aad_check` to true if you are assigning a role to a service principal.
DESCRIPTION
  nullable    = false

  validation {
    condition = alltrue([
      for _, v in var.role_assignments :
      v.delegated_managed_identity_resource_id == null || can(provider::azapi::parse_resource_id("Microsoft.ManagedIdentity/userAssignedIdentities", v.delegated_managed_identity_resource_id))
    ])
    error_message = "Each `role_assignments[*].delegated_managed_identity_resource_id` must be a valid user-assigned managed identity resource ID, or null."
  }
}

variable "security_data_uri" {
  type        = string
  default     = null
  description = "(Optional) The URI to the security data for the managed disk."
}

variable "security_metadata_uri" {
  type        = string
  default     = null
  description = "(Optional) The URI to the security metadata for the managed disk."
}

variable "security_profile" {
  type = object({
    secure_vm_disk_encryption_set_id = optional(string)
    security_type                    = optional(string)
  })
  default     = null
  description = <<DESCRIPTION
The security profile of the managed disk when it is used for a Confidential VM.

- `secure_vm_disk_encryption_set_id` - The ID of the Disk Encryption Set which should be used to Encrypt this OS Disk when the Virtual Machine is a Confidential VM. Conflicts with `disk_encryption_set_id`.
- `security_type` - Security Type of the Managed Disk when it is used for a Confidential VM. Possible values are `ConfidentialVM_DiskEncryptedWithCustomerKey`, `ConfidentialVM_DiskEncryptedWithPlatformKey`, `ConfidentialVM_NonPersistedTPM`, `ConfidentialVM_VMGuestStateOnlyEncryptedWithPlatformKey`, `TrustedLaunch`. Changing this forces a new resource to be created."
DESCRIPTION

  validation {
    condition     = var.security_profile == null ? true : var.security_profile.security_type == null ? true : contains(["ConfidentialVM_VMGuestStateOnlyEncryptedWithPlatformKey", "ConfidentialVM_DiskEncryptedWithPlatformKey", "ConfidentialVM_DiskEncryptedWithCustomerKey", "ConfidentialVM_NonPersistedTPM", "TrustedLaunch"], var.security_profile.security_type)
    error_message = "Invalid security_type. Possible values are `ConfidentialVM_VMGuestStateOnlyEncryptedWithPlatformKey`, `ConfidentialVM_DiskEncryptedWithPlatformKey`, `ConfidentialVM_DiskEncryptedWithCustomerKey`, `ConfidentialVM_NonPersistedTPM` and `TrustedLaunch`."
  }
  validation {
    condition     = var.security_profile == null ? true : var.security_profile.secure_vm_disk_encryption_set_id == null || can(provider::azapi::parse_resource_id("Microsoft.Compute/diskEncryptionSets", var.security_profile.secure_vm_disk_encryption_set_id))
    error_message = "`security_profile.secure_vm_disk_encryption_set_id` must be a valid Disk Encryption Set resource ID, or null."
  }
}

variable "source_resource_id" {
  type        = string
  default     = null
  description = "(Optional) The ID of an existing Managed Disk or Snapshot to copy when `create_option` is `Copy` or the recovery point to restore when `create_option` is `Restore`. Changing this forces a new resource to be created."
}

variable "source_uri" {
  type        = string
  default     = null
  description = "(Optional) URI to a valid VHD file to be used when `create_option` is `Import` or `ImportSecure`. Changing this forces a new resource to be created."
}

variable "storage_account_id" {
  type        = string
  default     = null
  description = "(Optional) The ID of the Storage Account where the `source_uri` is located. Required when `create_option` is set to `Import` or `ImportSecure`. Changing this forces a new resource to be created."

  validation {
    condition     = var.storage_account_id == null || can(provider::azapi::parse_resource_id("Microsoft.Storage/storageAccounts", var.storage_account_id))
    error_message = "`storage_account_id` must be a valid Storage Account resource ID, or null."
  }
}

variable "supported_capabilities" {
  type = object({
    accelerated_network       = optional(bool)
    architecture              = optional(string)
    disk_controller_types     = optional(string)
    supported_security_option = optional(string)
  })
  default     = null
  description = <<DESCRIPTION
(Optional) Supported capabilities of the Managed Disk.
- `accelerated_network` - (Optional) Indicates if accelerated networking is supported.
- `architecture` - (Optional) The architecture of the managed disk. Possible values are `Arm64` and `x64`
- `disk_controller_types` - (Optional) Supported disk controllers, as an ARM string such as `SCSI` or `SCSI, NVME`.
- `supported_security_option` - (Optional) Supported security option: `TrustedLaunchAndConfidentialVMSupported` or `TrustedLaunchSupported`.
DESCRIPTION

  validation {
    condition     = var.supported_capabilities == null ? true : var.supported_capabilities.architecture == null ? true : contains(["Arm64", "x64"], var.supported_capabilities.architecture)
    error_message = "The architecture must be either 'Arm64' or 'x64' if specified."
  }
  validation {
    condition     = var.supported_capabilities == null ? true : var.supported_capabilities.supported_security_option == null ? true : contains(["TrustedLaunchAndConfidentialVMSupported", "TrustedLaunchSupported"], var.supported_capabilities.supported_security_option)
    error_message = "The supported security option must be either 'TrustedLaunchAndConfidentialVMSupported' or 'TrustedLaunchSupported' if specified."
  }
}

variable "supports_hibernation" {
  type        = bool
  default     = null
  description = "(Optional) Specifies if hibernation is supported for the Managed Disk. Changing this forces a new resource to be created."
}

variable "tags" {
  type        = map(string)
  default     = null
  description = "(Optional) Tags of the resource."
}

variable "tier" {
  type        = string
  default     = null
  description = "(Optional) The disk performance tier to use. Possible values are documented [here](https://docs.microsoft.com/azure/virtual-machines/disks-change-performance). This feature is currently supported only for premium SSDs."
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default     = null
  description = <<DESCRIPTION
Default per-operation timeouts applied to every `azapi` resource managed by the module. Defaults to `null` (provider defaults). Each value is a Go duration string (e.g. `30m`, `1h`).

- `create` - (Optional) Timeout for create operations.
- `read`   - (Optional) Timeout for read operations.
- `update` - (Optional) Timeout for update operations.
- `delete` - (Optional) Timeout for delete operations.
DESCRIPTION
}

variable "upload_size_bytes" {
  type        = number
  default     = null
  description = "(Optional) Specifies the size of the managed disk to create in bytes. Required when `create_option` is `Upload`. The value must be equal to the source disk to be copied in bytes. Source disk size could be calculated with `ls -l` or `wc -c`. More information can be found at [Copy a managed disk](https://learn.microsoft.com/en-us/azure/virtual-machines/linux/disks-upload-vhd-to-managed-disk-cli#copy-a-managed-disk). Changing this forces a new resource to be created."
}

variable "zone" {
  type        = string
  default     = null
  description = "(Optional) Specifies the Availability Zone in which this Disk should be located. Changing this property forces a new resource to be created.  Note that the availability zone number here are the logical availability zone in your Azure subscription. Different subscriptions might have a different mapping of the physical zone and logical zone. To understand more, please refer to [Physical and logical availability zones](https://learn.microsoft.com/en-us/azure/reliability/availability-zones-overview?tabs=azure-cli#physical-and-logical-availability-zones) and [Distribute VMs and disks across availability zones](https://learn.microsoft.com/en-us/azure/virtual-machines/disks-high-availability#distribute-vms-and-disks-across-availability-zones)"
}
