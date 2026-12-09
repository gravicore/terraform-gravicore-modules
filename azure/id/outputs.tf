output "ids" {
  description = "Identity resource IDs by key."
  value       = { for k, v in azurerm_user_assigned_identity.default : k => v.id }
}

output "principal_ids" {
  description = "Identity principal (object) IDs by key."
  value       = { for k, v in azurerm_user_assigned_identity.default : k => v.principal_id }
}

output "client_ids" {
  description = "Identity client IDs by key (for AZURE_CLIENT_ID and azure/login)."
  value       = { for k, v in azurerm_user_assigned_identity.default : k => v.client_id }
}
