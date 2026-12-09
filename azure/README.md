# Azure modules

## azurerm 5.x modules

These modules were rewritten for **azurerm 5.x** (tested on `5.16.0`) and **Terraform 1.11 or later**. Each declares `azurerm >= 5.16, < 6.0`, so a caller still on azurerm 3.x or 4.x fails at `terraform init` with a clear error.

| Module | What it creates |
| --- | --- |
| [rg](rg) | Resource groups with optional locks |
| [log](log) | Log Analytics workspace |
| [vnet](vnet) | One VNet with subnets (delegations, service endpoints, NSGs), NAT associations, local-side peerings |
| [nat](nat) | NAT gateway with a static public IP (or your own) |
| [pdns](pdns) | Private DNS zones, VNet links and A records |
| [pep](pep) | Private endpoints to Azure resources or Private Link service aliases |
| [id](id) | User-assigned identities, role assignments, federated credentials (GitHub OIDC) |
| [kv](kv) | Key Vault, RBAC only, private |
| [st](st) | Storage account (optionally ADLS Gen2), containers, lifecycle rules, private |
| [cr](cr) | Container registry, private Premium |
| [psql](psql) | PostgreSQL Flexible Server, VNet-integrated, write-only admin password, point-in-time restore |
| [cae](cae) | Container Apps environment with workload profiles, internal, private DNS |
| [ca](ca) | One container app with Key Vault-referenced secrets |
| [caj](caj) | Container Apps job (manual, schedule or event trigger) |
| [monitor](monitor) | Action groups, metric, log query and activity log alerts |
| [diagnostic](diagnostic) | Diagnostic setting (used by the modules above) |
| [regions](regions) | Region name lookups (used by the modules above) |

[examples/private-container-platform](examples/private-container-platform) wires them together; CI plans it with a mock provider.

### Caller requirements

```hcl
provider "azurerm" {
  subscription_id                 = var.subscription_id
  resource_provider_registrations = "none" # 5.x default
  storage_use_azuread             = true
  features {}
}
```

azurerm 5.x registers no resource providers. Register these once per subscription with an admin identity (for example `resource_providers_to_register` in a bootstrap stack, or `az provider register`): `Microsoft.App`, `Microsoft.ContainerRegistry`, `Microsoft.DBforPostgreSQL`, `Microsoft.Insights`, `Microsoft.KeyVault`, `Microsoft.ManagedIdentity`, `Microsoft.Network`, `Microsoft.OperationalInsights`, `Microsoft.Storage`.

Control plane only: storage accounts, containers and lifecycle rules are created through ARM, and no module writes Key Vault secrets, so these modules plan and apply from a runner outside the VNet. Pushing images to a private registry or writing secret values still needs network access to those services.

### Conventions

- **Context inputs** are the same in every module (`context.tf`): `az_region`, `namespace`, `environment`, `stage`, `application`, `repository`, `tags`, `delimiter`, `environment_prefix`, `stage_prefix`, `create`. Names are `<namespace>-<environment>-<stage>-<application>-<region short>-<prefix>-<type>`, and every module takes a `name` override.
- **Keyed maps, not lists**, for anything repeated (subnets, role assignments, links, records), so adding an item never re-creates the others.
- **Diagnostics** are an object, `diagnostics = { log_analytics_workspace_id = ... }`, so the count is known at plan time even when the workspace is created in the same apply.
- **Nested modules use relative paths** (`../diagnostic`, `../pep`, `../regions`), so one `?ref=` pins the whole set.
- **No secret values in state.** Container apps and jobs use Key Vault references; Postgres takes a write-only, ephemeral-capable password.
- **Tests.** Each module has `tests/*.tftest.hcl` with a mock provider. Run `scripts/test-azure-modules.sh [module ...]` (or let CI run it).

### Breaking changes from the 0.59.x and earlier Azure modules

Interfaces changed; callers pinned to older tags are not affected until they bump. Main differences: `vnet`, `st`, `log`, `ca` and `cr` take one resource per call instead of a map; `kv` is RBAC only; `pep` takes `resource_id` or `resource_alias` explicitly; `ca` no longer shares secrets across apps; outputs are renamed to `id`, `name`, `ids`, `names`. Plan for a state move (`moved` blocks or `terraform state mv`) or a rebuild when migrating an existing stack.

### Not migrated

`acme`, `afd`, `agw`, `appi`, `consumption`, `pip`, `policy`, `psqldb`, `sentinel`, `sql`, `sqldb`, `sshkey`, `vm` and `waf` are unchanged: they target azurerm 3.x and still pin nested modules to old tags. Keep them on the tag you use today.
