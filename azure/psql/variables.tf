variable "resource_group_name" {
  type        = string
  description = "Resource group for the server."
}

variable "name" {
  type        = string
  default     = null
  description = "Full server name (globally unique). Overrides the generated `<name prefix>-<prefix>-psql`. A restore needs a new name."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part between the name prefix and `psql`."
}

variable "postgres_version" {
  type        = string
  default     = "16"
  description = "PostgreSQL major version."
}

variable "sku_name" {
  type        = string
  default     = "B_Standard_B2s"
  description = "Compute SKU, for example `B_Standard_B2s` or `GP_Standard_D2ds_v5`."
}

variable "storage_mb" {
  type        = number
  default     = 32768
  description = "Storage size in MB."
}

variable "auto_grow_enabled" {
  type        = bool
  default     = true
  description = "Grow storage automatically before it fills."
}

variable "backup_retention_days" {
  type        = number
  default     = 7
  description = "Point-in-time restore window, 7 to 35 days."
}

variable "geo_redundant_backup_enabled" {
  type        = bool
  default     = false
  description = "Geo-redundant backups. Can only be set at creation."
}

variable "zone" {
  type        = string
  default     = null
  description = "Availability zone, or null where the region has none."
}

variable "delegated_subnet_id" {
  type        = string
  description = "Subnet delegated to Microsoft.DBforPostgreSQL/flexibleServers. The server is private-only."
}

variable "private_dns_zone_id" {
  type        = string
  description = "Private DNS zone whose name ends in `.postgres.database.azure.com`, linked to the VNet."
}

variable "password_auth_enabled" {
  type        = bool
  default     = true
  description = "Allow password logins."
}

variable "administrator_login" {
  type        = string
  default     = "psqladmin"
  description = "Admin login when password auth is on."
}

variable "administrator_password" {
  type        = string
  default     = null
  sensitive   = true
  ephemeral   = true
  description = "Admin password. Sent write-only (administrator_password_wo), so it is never stored in state or plan files. Accepts ephemeral values (for example an ephemeral random_password or Key Vault secret)."
}

variable "administrator_password_version" {
  type        = number
  default     = 1
  description = "Bump to push a new administrator_password (write-only values can't be diffed)."
}

variable "entra_auth_enabled" {
  type        = bool
  default     = true
  description = "Allow Microsoft Entra ID logins (managed identities, groups)."
}

variable "entra_administrators" {
  type = map(object({
    object_id      = string
    principal_name = string
    principal_type = string
  }))
  default     = {}
  nullable    = false
  description = "Entra administrators keyed by a stable key. `principal_type` is `User`, `Group` or `ServicePrincipal`."
}

variable "databases" {
  type = map(object({
    name      = optional(string)
    charset   = optional(string, "UTF8")
    collation = optional(string, "en_US.utf8")
  }))
  default     = {}
  nullable    = false
  description = "Databases keyed by a stable key; name defaults to the key."
}

variable "server_parameters" {
  type        = map(string)
  default     = {}
  nullable    = false
  description = "Server parameters by name (for example `{ log_min_duration_statement = \"5000\" }`). TLS is already required by default."
}

variable "maintenance_window" {
  type = object({
    day_of_week  = number
    start_hour   = number
    start_minute = optional(number, 0)
  })
  default     = null
  description = "Custom maintenance window (day 0 = Sunday, UTC). Null uses the system window."
}

variable "restore" {
  type = object({
    source_server_id  = string
    point_in_time_utc = string
  })
  default     = null
  description = "Create this server as a point-in-time restore of another (RFC 3339 time inside the source's backup window). Use a new name, then point clients at it."
}

variable "diagnostics" {
  type = object({
    log_analytics_workspace_id = string
  })
  default     = null
  description = "Workspace for server logs and metrics. Null skips diagnostics. An object, so the decision is known at plan time even when the workspace is created in the same apply."
}
