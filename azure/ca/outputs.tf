output "container_app_id" {
  description = "App ID."
  value       = try(one(concat(azurerm_container_app.default[*].id, azurerm_container_app.image_managed_externally[*].id)), null)
}

output "container_app_name" {
  description = "App name."
  value       = try(one(concat(azurerm_container_app.default[*].name, azurerm_container_app.image_managed_externally[*].name)), null)
}

output "container_app_fqdn" {
  description = "Ingress FQDN of the latest revision, if ingress is set."
  value       = try(one(concat([for a in azurerm_container_app.default : a.ingress[0].fqdn], [for a in azurerm_container_app.image_managed_externally : a.ingress[0].fqdn])), null)
}

output "container_app_latest_revision_name" {
  description = "Latest revision name."
  value       = try(one(concat(azurerm_container_app.default[*].latest_revision_name, azurerm_container_app.image_managed_externally[*].latest_revision_name)), null)
}
