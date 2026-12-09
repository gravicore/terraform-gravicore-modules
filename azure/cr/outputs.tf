output "id" {
  description = "Registry ID."
  value       = try(azurerm_container_registry.default[0].id, null)
}

output "name" {
  description = "Registry name."
  value       = try(azurerm_container_registry.default[0].name, null)
}

output "login_server" {
  description = "Registry login server."
  value       = try(azurerm_container_registry.default[0].login_server, null)
}
