output "resource_id" {
  description = "The managed disk resource ID."
  value       = module.disk.resource_id
}

output "resource_group_name" {
  description = "The example resource group name."
  value       = azapi_resource.resource_group.name
}
