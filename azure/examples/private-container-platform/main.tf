# End-to-end example: a private batch platform on Container Apps.
# Generic values only. Used by CI as a wiring test (mock provider plan); not meant to be applied as-is.

terraform {
  required_version = ">= 1.11"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.16, < 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.7"
    }
  }
}

provider "azurerm" {
  subscription_id = var.subscription_id
  # azurerm 5.x registers no resource providers by default; register them once per subscription with an admin identity.
  resource_provider_registrations = "none"
  storage_use_azuread             = true
  features {}
}

variable "subscription_id" {
  type    = string
  default = "00000000-0000-0000-0000-000000000000"
}

locals {
  context = {
    az_region   = "westus"
    namespace   = "ex"
    environment = "data"
    stage       = "dev"
  }
  ci_runner_vnet_key = "spoke"
}

module "rg" {
  source = "../../rg"

  az_region   = local.context.az_region
  namespace   = local.context.namespace
  environment = local.context.environment
  stage       = local.context.stage
  resource_groups = {
    core     = { prefix = "core" }
    workload = { prefix = "wl", lock_level = "none" }
  }
}

module "log" {
  source = "../../log"

  az_region           = local.context.az_region
  namespace           = local.context.namespace
  environment         = local.context.environment
  stage               = local.context.stage
  resource_group_name = module.rg.resource_group_names["core"]
}

module "nat" {
  source = "../../nat"

  az_region           = local.context.az_region
  namespace           = local.context.namespace
  environment         = local.context.environment
  stage               = local.context.stage
  resource_group_name = module.rg.resource_group_names["core"]
}

module "vnet" {
  source = "../../vnet"

  az_region           = local.context.az_region
  namespace           = local.context.namespace
  environment         = local.context.environment
  stage               = local.context.stage
  resource_group_name = module.rg.resource_group_names["core"]
  address_space       = ["10.200.0.0/22"]
  subnets = {
    cae  = { address_prefixes = ["10.200.0.0/24"], delegation = { service = "Microsoft.App/environments" } }
    psql = { address_prefixes = ["10.200.1.0/28"], delegation = { service = "Microsoft.DBforPostgreSQL/flexibleServers" } }
    pep  = { address_prefixes = ["10.200.1.64/27"] }
    ai   = { address_prefixes = ["10.200.2.0/24"] }
  }
  nat_gateway_id          = module.nat.nat_gateway_id
  nat_gateway_subnet_keys = ["cae"]
  diagnostics             = { log_analytics_workspace_id = module.log.log_analytics_workspace_id }
}

module "pdns" {
  source = "../../pdns"

  az_region           = local.context.az_region
  namespace           = local.context.namespace
  environment         = local.context.environment
  stage               = local.context.stage
  resource_group_name = module.rg.resource_group_names["core"]
  zones = {
    vault = { name = "privatelink.vaultcore.azure.net", virtual_network_ids = { (local.ci_runner_vnet_key) = module.vnet.vnet_id } }
    blob  = { name = "privatelink.blob.core.windows.net", virtual_network_ids = { (local.ci_runner_vnet_key) = module.vnet.vnet_id } }
    dfs   = { name = "privatelink.dfs.core.windows.net", virtual_network_ids = { (local.ci_runner_vnet_key) = module.vnet.vnet_id } }
    acr   = { name = "privatelink.azurecr.io", virtual_network_ids = { (local.ci_runner_vnet_key) = module.vnet.vnet_id } }
    psql  = { name = "ex-data-dev.postgres.database.azure.com", virtual_network_ids = { (local.ci_runner_vnet_key) = module.vnet.vnet_id } }
  }
}

module "id" {
  source = "../../id"

  az_region           = local.context.az_region
  namespace           = local.context.namespace
  environment         = local.context.environment
  stage               = local.context.stage
  resource_group_name = module.rg.resource_group_names["core"]
  identities = {
    app = {
      role_assignments = {
        acr-pull = { scope = module.cr.container_registry_id, role_definition_name = "AcrPull" }
        secrets  = { scope = module.kv.key_vault_id, role_definition_name = "Key Vault Secrets User" }
        blob     = { scope = module.st.storage_account_id, role_definition_name = "Storage Blob Data Contributor" }
      }
    }
    deploy = {
      federated_identity_credentials = {
        main = { subject = "repo:example-org/example-infra:ref:refs/heads/main" }
      }
    }
  }
}

module "kv" {
  source = "../../kv"

  az_region           = local.context.az_region
  namespace           = local.context.namespace
  environment         = local.context.environment
  stage               = local.context.stage
  resource_group_name = module.rg.resource_group_names["workload"]
  private_endpoint    = { subnet_id = module.vnet.subnet_ids["pep"], private_dns_zone_id = module.pdns.private_dns_zone_ids["vault"] }
  diagnostics         = { log_analytics_workspace_id = module.log.log_analytics_workspace_id }
}

module "st" {
  source = "../../st"

  az_region           = local.context.az_region
  namespace           = local.context.namespace
  environment         = local.context.environment
  stage               = local.context.stage
  resource_group_name = module.rg.resource_group_names["workload"]
  is_hns_enabled      = true
  containers          = { raw = {}, task-logs = {} }
  management_policy_rules = {
    raw-30d = { prefix_match = ["raw/"], delete_after_days_since_creation = 30 }
  }
  private_endpoints = {
    blob = { subnet_id = module.vnet.subnet_ids["pep"], private_dns_zone_id = module.pdns.private_dns_zone_ids["blob"] }
    dfs  = { subnet_id = module.vnet.subnet_ids["pep"], private_dns_zone_id = module.pdns.private_dns_zone_ids["dfs"] }
  }
  diagnostics = { log_analytics_workspace_id = module.log.log_analytics_workspace_id }
}

module "cr" {
  source = "../../cr"

  az_region           = local.context.az_region
  namespace           = local.context.namespace
  environment         = local.context.environment
  stage               = local.context.stage
  resource_group_name = module.rg.resource_group_names["workload"]
  private_endpoint    = { subnet_id = module.vnet.subnet_ids["pep"], private_dns_zone_id = module.pdns.private_dns_zone_ids["acr"] }
  diagnostics         = { log_analytics_workspace_id = module.log.log_analytics_workspace_id }
}

ephemeral "random_password" "psql_admin" {
  length  = 32
  special = false
}

module "psql" {
  source = "../../psql"

  az_region              = local.context.az_region
  namespace              = local.context.namespace
  environment            = local.context.environment
  stage                  = local.context.stage
  resource_group_name    = module.rg.resource_group_names["workload"]
  delegated_subnet_id    = module.vnet.subnet_ids["psql"]
  private_dns_zone_id    = module.pdns.private_dns_zone_ids["psql"]
  administrator_password = ephemeral.random_password.psql_admin.result
  databases              = { app = {} }
  diagnostics            = { log_analytics_workspace_id = module.log.log_analytics_workspace_id }
}

module "cae" {
  source = "../../cae"

  az_region                          = local.context.az_region
  namespace                          = local.context.namespace
  environment                        = local.context.environment
  stage                              = local.context.stage
  resource_group_name                = module.rg.resource_group_names["workload"]
  infrastructure_subnet_id           = module.vnet.subnet_ids["cae"]
  infrastructure_resource_group_name = "ex-data-dev-wus-cae-infra-rg"
  diagnostics                        = { log_analytics_workspace_id = module.log.log_analytics_workspace_id }
  private_dns_zone = {
    resource_group_name = module.rg.resource_group_names["core"]
    virtual_network_ids = { (local.ci_runner_vnet_key) = module.vnet.vnet_id }
  }
}

module "scheduler" {
  source = "../../ca"

  az_region                    = local.context.az_region
  namespace                    = local.context.namespace
  stage                        = local.context.stage
  resource_group_name          = module.rg.resource_group_names["workload"]
  app_name                     = "scheduler"
  container_app_environment_id = module.cae.container_app_environment_id
  identity_ids                 = [module.id.user_assigned_identity_ids["app"]]
  registry                     = { server = module.cr.container_registry_login_server, identity_id = module.id.user_assigned_identity_ids["app"] }
  secrets = {
    db-conn = { key_vault_secret_id = "${module.kv.key_vault_url}secrets/db-conn", identity_id = module.id.user_assigned_identity_ids["app"] }
  }
  containers = [{
    name       = "scheduler"
    image      = "${module.cr.container_registry_login_server}/platform:1"
    cpu        = 2
    memory     = "4Gi"
    secret_env = { DB_CONN = "db-conn" }
  }]
}

module "migrate" {
  source = "../../caj"

  az_region                    = local.context.az_region
  namespace                    = local.context.namespace
  stage                        = local.context.stage
  resource_group_name          = module.rg.resource_group_names["workload"]
  app_name                     = "migrate"
  container_app_environment_id = module.cae.container_app_environment_id
  identity_ids                 = [module.id.user_assigned_identity_ids["app"]]
  registry                     = { server = module.cr.container_registry_login_server, identity_id = module.id.user_assigned_identity_ids["app"] }
  containers                   = [{ name = "migrate", image = "${module.cr.container_registry_login_server}/platform:1", cpu = 0.5, memory = "1Gi", args = ["db", "migrate"] }]
}

module "monitor" {
  source = "../../monitor"

  az_region           = local.context.az_region
  namespace           = local.context.namespace
  environment         = local.context.environment
  stage               = local.context.stage
  resource_group_name = module.rg.resource_group_names["core"]
  action_groups = {
    sev1 = { short_name = "sev1", email_receivers = { team = "alerts@example.com" } }
  }
  metric_alerts = {
    psql-storage = {
      scopes            = [module.psql.postgresql_flexible_server_id]
      criteria          = [{ metric_namespace = "Microsoft.DBforPostgreSQL/flexibleServers", metric_name = "storage_percent", aggregation = "Average", operator = "GreaterThan", threshold = 80 }]
      action_group_keys = ["sev1"]
    }
  }
  log_alerts = {
    kv-access-denied = {
      scopes            = [module.log.log_analytics_workspace_id]
      query             = "AzureDiagnostics | where ResourceProvider == 'MICROSOFT.KEYVAULT' and httpStatusCode_d == 403"
      action_group_keys = ["sev1"]
    }
  }
}

output "egress_ip" {
  value = module.nat.public_ip_address
}
