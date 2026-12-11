output "vnet_id" {
  description = "VNet ID."
  value       = try(azurerm_virtual_network.default[0].id, null)
}

output "vnet_name" {
  description = "VNet name."
  value       = try(azurerm_virtual_network.default[0].name, null)
}

output "subnet_ids" {
  description = "Subnet IDs by key."
  value       = { for k, v in azurerm_subnet.default : k => v.id }
}

output "subnet_names" {
  description = "Subnet names by key."
  value       = { for k, v in azurerm_subnet.default : k => v.name }
}

output "network_security_group_ids" {
  description = "NSG IDs by subnet key."
  value       = { for k, v in azurerm_network_security_group.default : k => v.id }
}
