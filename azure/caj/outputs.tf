output "id" {
  description = "Job ID."
  value       = try(azurerm_container_app_job.default[0].id, null)
}

output "name" {
  description = "Job name."
  value       = try(azurerm_container_app_job.default[0].name, null)
}
