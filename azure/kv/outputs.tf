output "key_vault_id" {
  description = "Vault ID."
  value       = try(azurerm_key_vault.default[0].id, null)
}

output "key_vault_name" {
  description = "Vault name."
  value       = try(azurerm_key_vault.default[0].name, null)
}

output "key_vault_url" {
  description = "Vault URI."
  value       = try(azurerm_key_vault.default[0].vault_uri, null)
}

output "private_endpoint_ip_address" {
  description = "Private endpoint IP, if created."
  value       = try(one(values(module.private_endpoint[0].private_ip_addresses)), null)
}
