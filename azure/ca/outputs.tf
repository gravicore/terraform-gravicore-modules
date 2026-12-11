output "container_app_id" {
  description = "App ID."
  value       = try(azurerm_container_app.default[0].id, null)
}

output "container_app_name" {
  description = "App name."
  value       = try(azurerm_container_app.default[0].name, null)
}

output "container_app_fqdn" {
  description = "Ingress FQDN of the latest revision, if ingress is set."
  value       = try(azurerm_container_app.default[0].ingress[0].fqdn, null)
}

output "container_app_latest_revision_name" {
  description = "Latest revision name."
  value       = try(azurerm_container_app.default[0].latest_revision_name, null)
}
