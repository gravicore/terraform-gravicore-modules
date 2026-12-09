variable "resource_group_name" {
  type        = string
  description = "Resource group for the vault."
}

variable "name" {
  type        = string
  default     = null
  description = "Full vault name (3 to 24 characters, globally unique). Overrides the generated `<name prefix>-<prefix>-kv`."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part between the name prefix and `kv`."
}

variable "sku_name" {
  type        = string
  default     = "standard"
  description = "`standard` or `premium`."
}

variable "purge_protection_enabled" {
  type        = bool
  default     = true
  description = "Purge protection. Once on it can't be turned off, and a deleted vault's name stays reserved for the retention period."
}

variable "soft_delete_retention_days" {
  type        = number
  default     = 90
  description = "Soft-delete retention, 7 to 90 days."
}

variable "public_network_access_enabled" {
  type        = bool
  default     = false
  description = "Public network access. Off by default; reach the vault through the private endpoint."
}

variable "trusted_services_bypass" {
  type        = bool
  default     = true
  description = "Let trusted Azure services through the firewall."
}

variable "allowed_ip_rules" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Public IPs or CIDRs allowed through the firewall. Only applies when public access is on."
}

variable "deployer_role_names" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Roles to grant the identity running Terraform on this vault (for example `Key Vault Secrets Officer` if the caller writes secrets). Empty by default: this module writes no secrets."
}

variable "role_assignments" {
  type = map(object({
    principal_id         = string
    role_definition_name = string
    principal_type       = optional(string)
  }))
  default     = {}
  nullable    = false
  description = "Role assignments on the vault keyed by a stable key (for example `airflow = { principal_id = ..., role_definition_name = \"Key Vault Secrets User\" }`)."
}

variable "private_endpoint" {
  type = object({
    subnet_id           = string
    private_dns_zone_id = optional(string)
    resource_group_name = optional(string)
  })
  default     = null
  description = "Private endpoint for the `vault` sub-resource. `private_dns_zone_id` is the `privatelink.vaultcore.azure.net` zone."
}

variable "diagnostics" {
  type = object({
    log_analytics_workspace_id = string
  })
  default     = null
  description = "Workspace for audit logs and metrics. Null skips diagnostics. An object, so the decision is known at plan time even when the workspace is created in the same apply."
}
