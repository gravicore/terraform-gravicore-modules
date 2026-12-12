# Azure modules

## azurerm 5.x modules

These modules were rewritten for **azurerm 5.x** (tested on `5.16.0`) and **Terraform 1.11 or later**. Each declares `azurerm >= 5.16, < 6.0`, so a caller still on azurerm 3.x or 4.x fails at `terraform init` with a clear error.

| Module | What it creates |
| --- | --- |
| [rg](rg) | Resource groups with optional locks |
| [log](log) | Log Analytics workspace, optional Microsoft Sentinel onboarding (`sentinel_enabled`) |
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

azurerm 5.x registers no resource providers. Register these once per subscription with an admin identity (for example `resource_providers_to_register` in a bootstrap stack, or `az provider register`): `Microsoft.App`, `Microsoft.ContainerRegistry`, `Microsoft.DBforPostgreSQL`, `Microsoft.Insights`, `Microsoft.KeyVault`, `Microsoft.ManagedIdentity`, `Microsoft.Network`, `Microsoft.OperationalInsights`, `Microsoft.Storage`. Setting `sentinel_enabled` on `log` also needs `Microsoft.SecurityInsights`.

Control plane only: storage accounts, containers and lifecycle rules are created through ARM, and no module writes Key Vault secrets, so these modules plan and apply from a runner outside the VNet. Pushing images to a private registry or writing secret values still needs network access to those services.

### Conventions

These follow the repository's module patterns (`main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`; standard variables first; tags grouped as business, technical, automation and security).

- **Standard variables** come first in every `variables.tf`, as in the other modules: `name` (module name, default the module folder, e.g. `kv`), `terraform_module`, `az_region`, `create`, then `namespace`, `environment`, `stage`, `application`, `repository`, `tags`, `desc_prefix`, `environment_prefix`, `stage_prefix`, `module_prefix`, `delimiter`.
- **Names** are generated as `<namespace>-<environment>-<stage>-<application>-<region short>-<prefix>-<name>` (storage and registry names drop the delimiters). Every module also takes `name_override` for an exact name; `ca` and `caj` build `<...>-<app_name>-ca|caj`, which often exceeds the 32-character limit, so set `name_override` there.
- **Outputs** are prefixed with the resource type (`key_vault_id`, `storage_account_name`, `container_app_environment_default_domain`, ...).
- **Keyed maps, not lists**, for anything repeated (subnets, role assignments, links, records), so adding an item never re-creates the others.
- **Diagnostics** are an object, `diagnostics = { log_analytics_workspace_id = ... }`, so the count is known at plan time even when the workspace is created in the same apply.
- **Nested modules use relative paths** (`../diagnostic`, `../pep`, `../regions`), so one `?ref=` pins the whole set.
- **Image rollout.** By default Terraform owns the container image in `ca` and `caj`. Set `ignore_image_changes = true` when CI rolls images with `az containerapp update --image`; Terraform then sets the image only at creation. Because `ignore_changes` can't be conditional, the toggle selects one of two otherwise identical resource blocks (`scripts/check-twin-blocks.py` keeps them in sync), so choose it at creation or add a `moved` block when switching.
- **No secret values in state.** Container apps and jobs use Key Vault references; Postgres takes a write-only, ephemeral-capable password.
- **Tests.** Each module has `tests/*.tftest.hcl` with a mock provider. Run `scripts/test-azure-modules.sh [module ...]` (or let CI run it).

### Migrating a stack from the 0.59.x and earlier Azure modules

Callers pinned to older tags are not affected until they bump. When you bump an existing stack, `moved` blocks alone are not enough:

1. **Pin names first.** Several generated names changed (for example subnets were `<stage prefix>-<application>-<region>-<prefix>-snet` and are now `<vnet name>-<key>-snet`), and names are ForceNew on most Azure resources. Set `name_override` (or the per-item `name` field) to the current name of every resource you keep, and confirm the plan shows no replacements before applying.
2. **Move Key Vault grants to RBAC before bumping `kv`.** The module is RBAC only and no longer manages access policies, so a bump destroys existing `azurerm_key_vault_access_policy` grants. Add the equivalent role assignments (`role_assignments`), apply, switch the vault to RBAC, then bump.
3. **Map state addresses.** One-resource-per-call modules (`vnet`, `st`, `log`, `ca`, `cr`) replace keyed maps, so addresses change from `...["key"]` to `...[0]`. Use `moved` blocks or `terraform state mv`.
4. **Rename outputs** in callers (for example `vnet_ids` to `vnet_id`, `storage_account_ids` to `storage_account_id`, `static_ip_adress` to `static_ip_address`).
5. **Upgrade the provider** in the same change: azurerm 5.x, Terraform 1.11 or later, and the provider block above.

For anything you can't map cleanly, a rebuild is often simpler.

### Not migrated

`acme`, `afd`, `agw`, `appi`, `consumption`, `pip`, `policy`, `psqldb`, `sentinel`, `sql`, `sqldb`, `sshkey`, `vm` and `waf` are unchanged: they target azurerm 3.x and still pin nested modules to old tags. Keep them on the tag you use today. For Sentinel onboarding on azurerm 5.x, use `sentinel_enabled` on `log`; the `sentinel` module only manages analytics rules.
