output "name" {
  description = "The name of the managed disk."
  value       = azapi_resource.this.name
}

output "private_endpoints" {
  description = <<DESCRIPTION
A map of private endpoints keyed by `var.private_endpoints`. Attributes retain AzureRM-compatible names and shapes, including `private_service_connection[0].private_ip_address`.

- `id` - The resource ID of the private endpoint.
- `name` - The name of the private endpoint.
- `location` - The Azure location of the private endpoint.
- `subnet_id` - The resource ID of the subnet the private endpoint is in.
- `tags` - The tags of the private endpoint.
- `custom_dns_configs` - Objects with `fqdn` and `ip_addresses`. Azure reports these only without a private DNS zone.
- `network_interface` - Objects with `id` and `name` for the private endpoint's network interface.
- `private_dns_zone_group` - Objects with `id`, `name` and `private_dns_zone_ids`. Empty when DNS groups are managed externally.
- `private_service_connection` - Objects with `name`, `is_manual_connection`, `private_connection_resource_id`, `subresource_names` and `private_ip_address`.
DESCRIPTION
  value = {
    for key, endpoint in local.private_endpoint_resources : key => {
      custom_dns_configs = [
        for config in try(endpoint.output.properties.customDnsConfigs, []) : {
          fqdn         = config.fqdn
          ip_addresses = config.ipAddresses
        }
      ]
      id       = endpoint.id
      location = endpoint.location
      name     = endpoint.name
      network_interface = [
        for nic in try(endpoint.output.properties.networkInterfaces, []) : {
          id   = nic.id
          name = provider::azapi::parse_resource_id("Microsoft.Network/networkInterfaces", nic.id).name
        }
      ]
      private_dns_zone_group = [
        for group in try([azapi_resource.private_dns_zone_groups[key]], []) : {
          id                   = group.id
          name                 = group.name
          private_dns_zone_ids = tolist(var.private_endpoints[key].private_dns_zone_resource_ids)
        }
      ]
      private_service_connection = [
        {
          is_manual_connection           = false
          name                           = local.private_endpoints[key].body.properties.privateLinkServiceConnections[0].name
          private_connection_resource_id = var.disk_access_id
          private_ip_address             = data.azapi_resource.private_endpoint_network_interfaces[key].output.private_ip_address
          subresource_names              = local.private_endpoints[key].body.properties.privateLinkServiceConnections[0].properties.groupIds
        }
      ]
      subnet_id = var.private_endpoints[key].subnet_resource_id
      tags      = endpoint.tags
    }
  }
}

output "resource_id" {
  description = "The resource ID of the managed disk."
  value       = azapi_resource.this.id
}
