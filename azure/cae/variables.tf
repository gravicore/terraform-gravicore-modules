variable "resource_group_name" {
  type        = string
  description = "Resource group for the environment."
}

variable "name" {
  type        = string
  default     = null
  description = "Full environment name. Overrides the generated `<name prefix>-<prefix>-cae`."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part between the name prefix and `cae`."
}

variable "infrastructure_subnet_id" {
  type        = string
  description = "Subnet delegated to Microsoft.App/environments (/27 or larger)."
}

variable "infrastructure_resource_group_name" {
  type        = string
  default     = null
  description = "Name for the platform-managed resource group. Null lets Azure name it (ME_...). Changing it re-creates the environment."
}

variable "internal_load_balancer_enabled" {
  type        = bool
  default     = true
  description = "Internal only: apps get a private IP and no public endpoint."
}

variable "zone_redundancy_enabled" {
  type        = bool
  default     = false
  description = "Spread replicas across zones (region must support zones). Set at creation."
}

variable "mutual_tls_enabled" {
  type        = bool
  default     = false
  description = "mTLS between apps in the environment."
}

variable "dedicated_workload_profiles" {
  type = list(object({
    name                  = string
    workload_profile_type = string
    minimum_count         = number
    maximum_count         = number
  }))
  default     = []
  nullable    = false
  description = "Dedicated profiles (for example `{ name = \"d4\", workload_profile_type = \"D4\", minimum_count = 0, maximum_count = 2 }`). Consumption is always added."
}

variable "identity_ids" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "User-assigned identities for the environment itself (for example to pull certificates from Key Vault)."
}

variable "diagnostics" {
  type = object({
    log_analytics_workspace_id = string
  })
  default     = null
  description = "Workspace for console and system logs (sent with logs_destination azure-monitor and a diagnostic setting). Null skips diagnostics. An object, so the decision is known at plan time even when the workspace is created in the same apply."
}

variable "private_dns_zone" {
  type = object({
    virtual_network_ids = map(string)
    resource_group_name = optional(string)
  })
  default     = null
  description = "Create a private zone for the environment's default domain with `*` and `@` records to its static IP, linked to these VNets (keyed by stable names). Internal environments only."
}
