output "private_endpoint_ids" {
  description = "Private endpoint IDs by key."
  value       = { for k, v in azurerm_private_endpoint.default : k => v.id }
}

output "private_endpoint_ip_addresses" {
  description = "First private IP of each endpoint by key."
  value       = { for k, v in azurerm_private_endpoint.default : k => try(v.private_service_connection[0].private_ip_address, null) }
}

output "private_endpoint_custom_dns_configs" {
  description = "FQDN to IP mappings Azure reports for each endpoint, by key. Empty for alias-based endpoints."
  value       = { for k, v in azurerm_private_endpoint.default : k => try(v.custom_dns_configs, []) }
}
