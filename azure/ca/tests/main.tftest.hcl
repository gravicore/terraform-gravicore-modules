mock_provider "azurerm" {}

variables {
  az_region                    = "westus"
  namespace                    = "ex"
  stage                        = "dev"
  resource_group_name          = "rg-example"
  app_name                     = "api"
  container_app_environment_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.App/managedEnvironments/cae"
  identity_ids                 = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/app"]
  registry = {
    server      = "example.azurecr.io"
    identity_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/app"
  }
  secrets = {
    db-conn = {
      key_vault_secret_id = "https://kv-example.vault.azure.net/secrets/db-conn"
      identity_id         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/app"
    }
  }
  ingress = {
    target_port       = 8080
    external_enabled  = true
    allowed_ip_ranges = { vpn = "10.0.0.0/16" }
  }
  containers = [{
    name           = "api-server"
    image          = "example.azurecr.io/web:1"
    cpu            = 1
    memory         = "2Gi"
    env            = { LOG_LEVEL = "INFO" }
    secret_env     = { DB_CONN = "db-conn" }
    liveness_probe = { port = 8080, path = "/health" }
  }]
}

run "app_with_kv_secret_and_ingress" {
  command = plan

  assert {
    condition     = one(azurerm_container_app.default[0].secret).key_vault_secret_id == "https://kv-example.vault.azure.net/secrets/db-conn"
    error_message = "Key Vault reference expected."
  }
  assert {
    condition     = azurerm_container_app.default[0].ingress[0].traffic_weight[0].percentage == 100 && azurerm_container_app.default[0].ingress[0].ip_security_restriction[0].ip_address_range == "10.0.0.0/16"
    error_message = "Ingress defaults or allow-list missing."
  }
  assert {
    condition     = azurerm_container_app.default[0].workload_profile_name == "Consumption"
    error_message = "Default profile expected."
  }
}

run "unknown_secret_reference" {
  command = plan
  variables {
    containers = [{ name = "x", image = "example.azurecr.io/x:1", cpu = 0.5, memory = "1Gi", secret_env = { A = "missing" } }]
  }
  expect_failures = [azurerm_container_app.default[0]]
}

run "name_too_long" {
  command = plan
  variables {
    name_override = "this-name-is-much-too-long-for-container-apps"
  }
  expect_failures = [azurerm_container_app.default[0]]
}

run "ignore_image_changes_selects_the_other_block" {
  command = plan
  variables {
    ignore_image_changes = true
  }

  assert {
    condition     = length(azurerm_container_app.default) == 0 && length(azurerm_container_app.image_managed_externally) == 1
    error_message = "The toggle should use the image_managed_externally block."
  }
}
