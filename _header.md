> [!IMPORTANT]
> As the overall AVM framework is not GA (generally available) yet - the CI framework and test automation is not fully functional and implemented across all supported languages yet - breaking changes are expected, and additional customer feedback is yet to be gathered and incorporated. Hence, modules **MUST NOT** be published at version `1.0.0` or higher at this time.
> 
> All module **MUST** be published as a pre-release version (e.g., `0.1.0`, `0.1.1`, `0.2.0`, etc.) until the AVM framework becomes GA.
> 
> However, it is important to note that this **DOES NOT** mean that the modules cannot be consumed and utilized. They **CAN** be leveraged in all types of environments (dev, test, prod etc.). Consumers can treat them just like any other IaC module and raise issues or feature requests against them as they learn from the usage of the module. Consumers should also read the release notes for each version, if considering updating to a more recent version of a module to see if there are any considerations or breaking changes etc. 

## Private endpoint compatibility

Private endpoints target the consumer-supplied Disk Access resource (`disk_access_id`), not the managed disk. Their default subresource and IP configuration member are `disks`.

Private endpoint role assignments and locks are applied rather than ignored. A disk lock is inherited by private endpoints unless an endpoint supplies its own lock; `lock = { kind = "None" }` disables inheritance for that endpoint. Endpoint tags inherit module tags unless overridden, and an empty map explicitly disables tags.

Changing the subnet, connection or static IP configuration replaces the private endpoint. The endpoint `resource_group_name` attribute retains its legacy resource group **name** semantics within the disk's subscription.

## Examples

- [Defaults](./examples/defaults): required inputs, empty-disk size, and a Disk Access setup dependency; other feature inputs use module defaults.
- [WAF-aligned](./examples/waf-aligned): Premium ZRS, private import/export with DNS, Entra ID authentication, tags and management locks. Its documentation explains the workload-level responsibilities that remain.
- [Customer-managed encryption](./examples/encrypted-disk): a Key Vault key, encryption identity and Disk Encryption Set, all authored with AzAPI.
- [Public endpoint](./examples/public-endpoint): an explicitly non-WAF public-network scenario with a disk-scoped Reader assignment.

Examples use location and telemetry controls independently of disk feature configuration and do not require interactive Terraform input. The private example previously at `examples/default` is now `examples/waf-aligned`; do not move a live example state automatically when changing directories.

## AzAPI migration

This is a breaking input/output migration. Supply the resource group ID as `parent_id` instead of `resource_group_name`, and `sku_name` instead of `storage_account_type`. Use `encryption.disk_encryption_set_id`, `image_reference`, `gallery_image_reference`, `extended_location` and `security_profile` for the corresponding formerly flat inputs. Outputs now expose discrete `name`, `resource_id` and `private_endpoints` values rather than the entire provider resource; read the deployment location and parent scope from the inputs.

`zone` can be omitted for regional or ZRS disks. `logical_sector_size` defaults to null so normal Premium/Standard SSD disks do not send an Ultra/Premium SSD v2-only setting. Supported capability controller and security-option values are ARM strings, not lists.

The existing `moved` and `removed` blocks describe the intended in-place state path. They do not prove zero replacement. Before upgrading production, back up state, test the migration against applied AzureRM state, inspect the plan for unintended destroys/replacements, apply it and require an empty second plan. Private DNS zone groups were inline AzureRM blocks and become separate AzAPI resources; existing groups need explicit import, for example:

```powershell
terraform import 'azapi_resource.private_dns_zone_groups["primary"]' '/subscriptions/<subscription>/resourceGroups/<group>/providers/Microsoft.Network/privateEndpoints/<endpoint>/privateDnsZoneGroups/default'
```

Prefix the address with the actual module path when the module is nested. No real-Azure upgrade test is implied by these instructions.
