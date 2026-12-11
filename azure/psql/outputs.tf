output "postgresql_flexible_server_id" {
  description = "Server ID."
  value       = try(azurerm_postgresql_flexible_server.default[0].id, null)
}

output "postgresql_flexible_server_name" {
  description = "Server name."
  value       = try(azurerm_postgresql_flexible_server.default[0].name, null)
}

output "postgresql_flexible_server_fqdn" {
  description = "Server FQDN (resolves privately through the linked zone)."
  value       = try(azurerm_postgresql_flexible_server.default[0].fqdn, null)
}

output "postgresql_flexible_server_administrator_login" {
  description = "Admin login, or null when password auth is off."
  value       = try(azurerm_postgresql_flexible_server.default[0].administrator_login, null)
}

output "postgresql_database_names" {
  description = "Database names by key."
  value       = { for k, v in azurerm_postgresql_flexible_server_database.default : k => v.name }
}
