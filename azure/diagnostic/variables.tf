variable "create" {
  type        = bool
  default     = true
  description = "Set to false to create nothing."
}

variable "target_resource_id" {
  type        = string
  description = "ID of the resource to send diagnostics from."
}

variable "setting_name" {
  type        = string
  default     = null
  description = "Name of the diagnostic setting. Defaults to `<target resource name>-diag`."
}

variable "log_analytics_workspace_id" {
  type        = string
  default     = null
  description = "Log Analytics workspace to send logs and metrics to."
}

variable "log_analytics_destination_type" {
  type        = string
  default     = "Dedicated"
  description = "`Dedicated` writes to resource-specific tables. `AzureDiagnostics` writes to the legacy shared table."

  validation {
    condition     = contains(["Dedicated", "AzureDiagnostics"], var.log_analytics_destination_type)
    error_message = "Must be Dedicated or AzureDiagnostics."
  }
}

variable "storage_account_id" {
  type        = string
  default     = null
  description = "Optional storage account for log archive, alone or alongside the workspace."
}

variable "log_category_groups" {
  type        = list(string)
  default     = ["allLogs"]
  nullable    = false
  description = "Log category groups to enable (for example `allLogs` or `audit`). Ignored when `log_categories` is set. Set to `[]` to enable every individual category the resource reports, for resource types that don't support groups."
}

variable "log_categories" {
  type        = list(string)
  default     = null
  description = "Individual log categories to enable. Overrides `log_category_groups`. Set to `[]` with `log_category_groups = []` for metrics only."
}

variable "excluded_log_categories" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Categories to leave out when every individual category is enabled (`log_category_groups = []` and `log_categories = null`)."
}

variable "metric_categories" {
  type        = list(string)
  default     = ["AllMetrics"]
  nullable    = false
  description = "Metric categories to enable. Set to `[]` for no metrics."
}
