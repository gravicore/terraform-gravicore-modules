output "container_app_environment_id" {
  description = "Environment ID."
  value       = try(azurerm_container_app_environment.default[0].id, null)
}

output "container_app_environment_name" {
  description = "Environment name."
  value       = try(azurerm_container_app_environment.default[0].name, null)
}

output "container_app_environment_default_domain" {
  description = "Default domain; apps are `<app>.<default_domain>`."
  value       = try(azurerm_container_app_environment.default[0].default_domain, null)
}

output "static_ip_address" {
  description = "Ingress IP (private for internal environments)."
  value       = try(azurerm_container_app_environment.default[0].static_ip_address, null)
}

output "workload_profile_names" {
  description = "Profile names to pass to apps and jobs."
  value       = [for p in local.workload_profiles : p.name]
}
