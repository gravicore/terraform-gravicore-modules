variable "resource_group_name" {
  type        = string
  description = "Resource group for the private endpoints."
}

variable "endpoints" {
  type = map(object({
    name                 = optional(string)
    subnet_id            = string
    resource_id          = optional(string)
    resource_alias       = optional(string)
    subresource_names    = optional(list(string), [])
    private_dns_zone_ids = optional(list(string), [])
    is_manual_connection = optional(bool, false)
    request_message      = optional(string, "Private endpoint connection request")
    static_ip_configurations = optional(list(object({
      name               = string
      private_ip_address = string
      subresource_name   = optional(string)
      member_name        = optional(string)
    })), [])
  }))
  default     = {}
  nullable    = false
  description = <<EOT
Private endpoints keyed by a stable key (for example `kv`, `st-blob`, `st-dfs`, `snowflake`).
- Set `resource_id` (Azure resource in this tenant, with `subresource_names` such as `["vault"]` or `["blob"]`) or `resource_alias` (a Private Link service alias from another tenant, which always needs `is_manual_connection = true`).
- `private_dns_zone_ids`: creates a DNS zone group so Azure manages the A records. Leave empty for alias-based endpoints and create the records with the pdns module.
EOT
}
