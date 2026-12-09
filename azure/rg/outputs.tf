output "ids" {
  description = "Resource group IDs by key."
  value       = { for k, v in azurerm_resource_group.default : k => v.id }
}

output "names" {
  description = "Resource group names by key."
  value       = { for k, v in azurerm_resource_group.default : k => v.name }
}

output "location" {
  description = "Location of the resource groups."
  value       = local.location
}
