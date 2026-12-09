output "id" {
  description = "Workspace resource ID."
  value       = try(azurerm_log_analytics_workspace.default[0].id, null)
}

output "name" {
  description = "Workspace name."
  value       = try(azurerm_log_analytics_workspace.default[0].name, null)
}

output "workspace_id" {
  description = "Workspace (customer) GUID used in queries."
  value       = try(azurerm_log_analytics_workspace.default[0].workspace_id, null)
}
