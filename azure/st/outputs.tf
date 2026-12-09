output "id" {
  description = "Storage account ID."
  value       = try(azurerm_storage_account.default[0].id, null)
}

output "name" {
  description = "Storage account name."
  value       = try(azurerm_storage_account.default[0].name, null)
}

output "primary_blob_endpoint" {
  description = "Blob endpoint."
  value       = try(azurerm_storage_account.default[0].primary_blob_endpoint, null)
}

output "primary_dfs_endpoint" {
  description = "Data Lake (dfs) endpoint."
  value       = try(azurerm_storage_account.default[0].primary_dfs_endpoint, null)
}

output "container_ids" {
  description = "Container resource IDs by key."
  value       = { for k, v in azurerm_storage_container.default : k => v.id }
}

output "container_names" {
  description = "Container names by key."
  value       = { for k, v in azurerm_storage_container.default : k => v.name }
}
