output "resource_group_ids" {
  description = "Resource group IDs by key."
  value       = { for k, v in azurerm_resource_group.default : k => v.id }
}

output "resource_group_names" {
  description = "Resource group names by key."
  value       = { for k, v in azurerm_resource_group.default : k => v.name }
}

output "resource_group_location" {
  description = "Location of the resource groups."
  value       = local.location
}
