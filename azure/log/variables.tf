variable "resource_group_name" {
  type        = string
  description = "Resource group for the workspace."
}

variable "name" {
  type        = string
  default     = null
  description = "Full workspace name. Overrides the generated `<name prefix>-<prefix>-log`."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part between the name prefix and `log`."
}

variable "retention_in_days" {
  type        = number
  default     = 90
  description = "Interactive retention, 30 to 730 days."

  validation {
    condition     = var.retention_in_days >= 30 && var.retention_in_days <= 730
    error_message = "Must be between 30 and 730."
  }
}

variable "daily_quota_gb" {
  type        = number
  default     = -1
  description = "Daily ingestion cap in GB. -1 means no cap."
}

variable "local_authentication_enabled" {
  type        = bool
  default     = false
  description = "Allow shared-key ingestion and queries. Off by default; diagnostic settings and the Azure Monitor agent use Entra ID. Container Apps environments with `logs_destination = \"log-analytics\"` need it on."
}

variable "internet_ingestion_access_type" {
  type        = string
  default     = "Enabled"
  description = "`Enabled` or `Disabled`. Disable only with an Azure Monitor Private Link Scope in place."
}

variable "internet_query_access_type" {
  type        = string
  default     = "Enabled"
  description = "`Enabled` or `Disabled`. Disable only with an Azure Monitor Private Link Scope in place."
}

variable "role_assignments" {
  type = map(object({
    principal_id         = string
    role_definition_name = string
    principal_type       = optional(string)
  }))
  default     = {}
  nullable    = false
  description = "Role assignments on the workspace keyed by a stable key (for example `ops-readers = { principal_id = ..., role_definition_name = \"Log Analytics Reader\" }`)."
}
