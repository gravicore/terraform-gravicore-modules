variable "resource_group_name" {
  type        = string
  description = "Resource group for the NAT gateway and its public IP. Use a long-lived group: the IP is what vendors allowlist."
}

variable "name" {
  type        = string
  default     = null
  description = "Full NAT gateway name. Overrides the generated `<name prefix>-<prefix>-nat`."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part between the name prefix and `nat`."
}

variable "existing_public_ip_id" {
  type        = string
  default     = null
  description = "Bring your own Standard static public IP (for example one kept outside a group that gets rebuilt). Null creates one."
}

variable "idle_timeout_in_minutes" {
  type        = number
  default     = 4
  description = "TCP idle timeout, 4 to 120 minutes."

  validation {
    condition     = var.idle_timeout_in_minutes >= 4 && var.idle_timeout_in_minutes <= 120
    error_message = "Must be between 4 and 120."
  }
}

variable "zones" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Availability zone for the gateway and IP (at most one). Empty means no zone."
}

variable "diagnostics" {
  type = object({
    log_analytics_workspace_id = string
  })
  default     = null
  description = "Workspace for public IP diagnostics. Null skips diagnostics. An object, so the decision is known at plan time even when the workspace is created in the same apply."
}
