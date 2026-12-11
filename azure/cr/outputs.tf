output "container_registry_id" {
  description = "Registry ID."
  value       = try(azurerm_container_registry.default[0].id, null)
}

output "container_registry_name" {
  description = "Registry name."
  value       = try(azurerm_container_registry.default[0].name, null)
}

output "container_registry_login_server" {
  description = "Registry login server."
  value       = try(azurerm_container_registry.default[0].login_server, null)
}
