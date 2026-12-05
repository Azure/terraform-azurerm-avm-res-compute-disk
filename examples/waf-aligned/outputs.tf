output "location" {
  description = "The deployment region."
  value       = var.location
}

output "resource_id" {
  description = "The managed disk resource ID."
  value       = module.disk.resource_id
}

output "resource_group_name" {
  description = "The name of the Resource Group."
  value       = azapi_resource.resource_group.name
}

output "private_endpoints" {
  description = "The private endpoints targeting Disk Access."
  value       = module.disk.private_endpoints
}
