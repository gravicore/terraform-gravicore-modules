# ----------------------------------------------------------------------------------------------------------------------
# Module Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "name" {
  type        = string
  default     = "vnet"
  description = "The name of the module, used as the last part of generated resource names"
}

variable "terraform_module" {
  type        = string
  default     = "gravicore/terraform-gravicore-modules/azure/vnet"
  description = "The owner and name of the Terraform module"
}

variable "az_region" {
  type        = string
  description = "The Azure region to deploy module into (any format the regions module accepts, e.g. `westus` or `West US`)"
}

variable "create" {
  type        = bool
  default     = true
  description = "Set to false to prevent the module from creating any resources"
}

# ----------------------------------------------------------------------------------------------------------------------
# Platform Standard Variables
# ----------------------------------------------------------------------------------------------------------------------

# Recommended

variable "namespace" {
  type        = string
  default     = ""
  description = "Namespace, which could be your organization abbreviation, client name, etc. (e.g. Gravicore 'grv', HashiCorp 'hc')"
}

variable "environment" {
  type        = string
  default     = ""
  description = "The isolated environment the module is associated with (e.g. Shared Services `shared`, Application `app`)"
}

variable "stage" {
  type        = string
  default     = ""
  description = "The development stage (i.e. `dev`, `stg`, `prd`)"
}

variable "application" {
  type        = string
  default     = ""
  description = "The application name (i.e. `apex`, `portal`)"
}

variable "repository" {
  type        = string
  default     = ""
  description = "The repository where the code referencing the module is stored"
}

# Optional

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional map of tags (e.g. business_unit, cost_center)"
}

variable "desc_prefix" {
  type        = string
  default     = "Gravicore:"
  description = "The prefix to add to any descriptions attached to resources"
}

variable "environment_prefix" {
  type        = string
  default     = ""
  description = "Concatenation of `namespace` and `environment`"
}

variable "stage_prefix" {
  type        = string
  default     = ""
  description = "Concatenation of `namespace`, `environment` and `stage`"
}

variable "module_prefix" {
  type        = string
  default     = ""
  description = "Concatenation of `namespace`, `environment`, `stage`, `application`, `region` and `name`"
}

variable "delimiter" {
  type        = string
  default     = "-"
  description = "Delimiter to be used between `namespace`, `environment`, `stage`, `application`, `region` and `name`"
}

locals {
  location           = module.azure_region.location
  location_short     = module.azure_region.location_short
  environment_prefix = var.environment_prefix != "" ? var.environment_prefix : join(var.delimiter, compact([var.namespace, var.environment]))
  stage_prefix       = var.stage_prefix != "" ? var.stage_prefix : join(var.delimiter, compact([local.environment_prefix, var.stage]))
  # Generated names are <name_prefix>-<per-resource prefix>-<name>.
  name_prefix   = join(var.delimiter, compact([local.stage_prefix, var.application, local.location_short]))
  module_prefix = var.module_prefix != "" ? var.module_prefix : join(var.delimiter, compact([local.name_prefix, var.name]))

  business_tags = {
    namespace          = var.namespace
    environment        = var.environment
    environment_prefix = local.environment_prefix
  }
  technical_tags = {
    stage      = var.stage
    module     = var.name
    repository = var.repository
    region     = local.location
  }
  automation_tags = {
    terraform_module = var.terraform_module
    stage_prefix     = local.stage_prefix
    module_prefix    = local.module_prefix
  }
  security_tags = {}

  tags = merge(
    local.business_tags,
    local.technical_tags,
    local.automation_tags,
    local.security_tags,
    var.tags
  )
}

# ----------------------------------------------------------------------------------------------------------------------
# Module Variables
# ----------------------------------------------------------------------------------------------------------------------

variable "resource_group_name" {
  type        = string
  description = "Resource group for the VNet, subnets and NSGs."
}

variable "name_override" {
  type        = string
  default     = null
  description = "Full VNet name. Overrides the generated `<name prefix>-<prefix>-<name>`."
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
  Address and port lists take one value or several. A single value may be a service tag (`VirtualNetwork`, `AzureLoadBalancer`, `Internet`, `Storage.WestUS`, ...) or `*`; a list of two or more must be CIDRs/IPs (ports: numbers or ranges), because Azure rejects tags and `*` in the plural fields.
EOT

  validation {
    condition = alltrue(flatten([
      for s in values(var.subnets) : [
        for r in try(s.nsg.rules, []) : [
          for l in [r.source_address_prefixes, r.destination_address_prefixes, r.destination_port_ranges] :
          length(l) > 0 && (length(l) == 1 || alltrue([for v in l : can(regex("^[0-9./:a-fA-F-]+$", v)) && v != "*"]))
        ]
      ]
    ]))
    error_message = "NSG rules: address and port lists need at least one value, and a list of two or more can't contain service tags or \"*\" (use one rule per tag)."
  }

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
