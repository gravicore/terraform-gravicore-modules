output "diagnostic_setting_id" {
  description = "ID of the diagnostic setting, or null when create is false."
  value       = try(azurerm_monitor_diagnostic_setting.default[0].id, null)
}

output "diagnostic_setting_name" {
  description = "Name of the diagnostic setting, or null when create is false."
  value       = try(azurerm_monitor_diagnostic_setting.default[0].name, null)
}
