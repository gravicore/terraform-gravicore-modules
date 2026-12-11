output "container_app_job_id" {
  description = "Job ID."
  value       = try(azurerm_container_app_job.default[0].id, null)
}

output "container_app_job_name" {
  description = "Job name."
  value       = try(azurerm_container_app_job.default[0].name, null)
}
