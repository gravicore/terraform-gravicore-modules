output "log_analytics_workspace_id" {
  description = "Workspace resource ID."
  value       = try(azurerm_log_analytics_workspace.default[0].id, null)
}

output "log_analytics_workspace_name" {
  description = "Workspace name."
  value       = try(azurerm_log_analytics_workspace.default[0].name, null)
}

output "log_analytics_workspace_customer_id" {
  description = "Workspace (customer) GUID used in queries."
  value       = try(azurerm_log_analytics_workspace.default[0].workspace_id, null)
}
