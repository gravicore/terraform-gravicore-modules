output "monitor_action_group_ids" {
  description = "Action group IDs by key (created here or passed in)."
  value       = local.action_group_ids
}

output "monitor_metric_alert_ids" {
  description = "Metric alert IDs by key."
  value       = { for k, v in azurerm_monitor_metric_alert.default : k => v.id }
}

output "monitor_scheduled_query_alert_ids" {
  description = "Log query alert IDs by key."
  value       = { for k, v in azurerm_monitor_scheduled_query_rules_alert_v2.default : k => v.id }
}

output "monitor_activity_log_alert_ids" {
  description = "Activity log alert IDs by key."
  value       = { for k, v in azurerm_monitor_activity_log_alert.default : k => v.id }
}
