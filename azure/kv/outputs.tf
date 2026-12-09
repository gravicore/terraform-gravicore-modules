output "id" {
  description = "Vault ID."
  value       = try(azurerm_key_vault.default[0].id, null)
}

output "name" {
  description = "Vault name."
  value       = try(azurerm_key_vault.default[0].name, null)
}

output "vault_uri" {
  description = "Vault URI."
  value       = try(azurerm_key_vault.default[0].vault_uri, null)
}

output "private_ip_address" {
  description = "Private endpoint IP, if created."
  value       = try(one(values(module.private_endpoint[0].private_ip_addresses)), null)
}
