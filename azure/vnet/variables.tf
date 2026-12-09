variable "resource_group_name" {
  type        = string
  description = "Resource group for the VNet, subnets and NSGs."
}

variable "name" {
  type        = string
  default     = null
  description = "Full VNet name. Overrides the generated `<name prefix>-<prefix>-vnet`."
}

variable "prefix" {
  type        = string
  default     = null
  description = "Optional name part between the name prefix and `vnet`."
}

variable "address_space" {
  type        = list(string)
  description = "VNet address space (CIDRs)."
}

variable "dns_servers" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Custom DNS servers. Empty uses Azure DNS."
}

variable "subnets" {
  type = map(object({
    name                                          = optional(string)
    address_prefixes                              = list(string)
    service_endpoints                             = optional(list(string), [])
    default_outbound_access_enabled               = optional(bool, false)
    private_endpoint_network_policies             = optional(string, "Disabled")
    private_link_service_network_policies_enabled = optional(bool, true)
    delegation = optional(object({
      name    = optional(string)
      service = string
      actions = optional(list(string))
    }))
    nsg = optional(object({
      rules = optional(list(object({
        name                         = string
        priority                     = number
        direction                    = string
        access                       = string
        protocol                     = string
        destination_port_ranges      = list(string)
        source_address_prefixes      = list(string)
        destination_address_prefixes = optional(list(string), ["*"])
        description                  = optional(string)
      })), [])
    }))
  }))
  default     = {}
  nullable    = false
  description = <<EOT
Subnets keyed by a short role name (for example `cae`, `psql`, `pep`). Name defaults to `<vnet name>-<key>-snet`.
- `delegation.service`: for example `Microsoft.App/environments` or `Microsoft.DBforPostgreSQL/flexibleServers`.
- `default_outbound_access_enabled`: false by default; use a NAT gateway for egress.
- `nsg`: set (even to `{}`) to create an NSG for the subnet with these rules on top of the Azure defaults.
EOT

  validation {
    condition     = alltrue([for s in values(var.subnets) : contains(["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], s.private_endpoint_network_policies)])
    error_message = "private_endpoint_network_policies must be Disabled, Enabled, NetworkSecurityGroupEnabled or RouteTableEnabled."
  }
}

variable "nat_gateway_id" {
  type        = string
  default     = null
  description = "NAT gateway to associate with the subnets in `nat_gateway_subnet_keys`."
}

variable "nat_gateway_subnet_keys" {
  type        = list(string)
  default     = []
  nullable    = false
  description = "Subnet keys that egress through `nat_gateway_id`."
}

variable "peerings" {
  type = map(object({
    name                      = optional(string)
    remote_virtual_network_id = string
    allow_forwarded_traffic   = optional(bool, true)
    use_remote_gateways       = optional(bool, false)
  }))
  default     = {}
  nullable    = false
  description = "Peerings from this VNet to remote VNets (local side only)."
}

variable "diagnostics" {
  type = object({
    log_analytics_workspace_id = string
  })
  default     = null
  description = "Workspace for VNet diagnostics. Null skips diagnostics. An object, so the decision is known at plan time even when the workspace is created in the same apply."
}
