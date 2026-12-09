variable "resource_group_name" {
  type        = string
  description = "Resource group for the registry."
}

variable "name" {
  type        = string
  default     = null
  description = "Full registry name (5 to 50 lowercase letters and digits, globally unique). Overrides the generated name."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part before `cr`."
}

variable "sku" {
  type        = string
  default     = "Premium"
  description = "`Basic`, `Standard` or `Premium`. Private endpoints and retention need Premium."
}

variable "public_network_access_enabled" {
  type        = bool
  default     = false
  description = "Public access. Off by default: pushes and pulls go through the private endpoint, so CI that pushes must run inside the network."
}

variable "trusted_services_bypass" {
  type        = bool
  default     = true
  description = "Let trusted Azure services (for example Defender for Containers scanning) reach a private registry."
}

variable "data_endpoint_enabled" {
  type        = bool
  default     = false
  description = "Dedicated data endpoints (Premium)."
}

variable "untagged_retention_days" {
  type        = number
  default     = 7
  description = "Days to keep untagged manifests (Premium only)."
}

variable "role_assignments" {
  type = map(object({
    principal_id         = string
    role_definition_name = string
    principal_type       = optional(string)
  }))
  default     = {}
  nullable    = false
  description = "Role assignments on the registry keyed by a stable key (for example `AcrPull` for the app identity, `AcrPush` for the CI identity)."
}

variable "private_endpoint" {
  type = object({
    subnet_id           = string
    private_dns_zone_id = optional(string)
  })
  default     = null
  description = "Private endpoint for the `registry` sub-resource. `private_dns_zone_id` is the `privatelink.azurecr.io` zone."
}

variable "diagnostics" {
  type = object({
    log_analytics_workspace_id = string
  })
  default     = null
  description = "Workspace for registry logs and metrics. Null skips diagnostics. An object, so the decision is known at plan time even when the workspace is created in the same apply."
}
