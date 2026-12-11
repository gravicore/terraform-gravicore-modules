output "container_app_job_id" {
  description = "Job ID."
  value       = try(one(concat(azurerm_container_app_job.default[*].id, azurerm_container_app_job.image_managed_externally[*].id)), null)
}

output "container_app_job_name" {
  description = "Job name."
  value       = try(one(concat(azurerm_container_app_job.default[*].name, azurerm_container_app_job.image_managed_externally[*].name)), null)
}
