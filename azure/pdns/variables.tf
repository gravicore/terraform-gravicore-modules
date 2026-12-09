variable "resource_group_name" {
  type        = string
  description = "Resource group for the zones."
}

variable "zones" {
  type = map(object({
    name                 = string
    virtual_network_ids  = optional(map(string), {})
    registration_enabled = optional(bool, false)
    resolution_policy    = optional(string, "Default")
    a_records = optional(map(object({
      name    = string
      records = list(string)
      ttl     = optional(number, 300)
    })), {})
  }))
  default     = {}
  nullable    = false
  description = <<EOT
Private DNS zones keyed by a stable key (for example `blob`, `vault`).
- `virtual_network_ids`: VNets to link, keyed by a stable short name so adding a VNet never re-creates other links.
- `resolution_policy`: `Default` or `NxDomainRedirect` (fall back to public DNS for names missing from a privatelink zone).
- `a_records`: records keyed by a stable key, for endpoints without a DNS zone group (for example alias-based private endpoints) or an internal ingress IP.
EOT

  validation {
    condition     = alltrue([for z in values(var.zones) : contains(["Default", "NxDomainRedirect"], z.resolution_policy)])
    error_message = "resolution_policy must be Default or NxDomainRedirect."
  }
}
