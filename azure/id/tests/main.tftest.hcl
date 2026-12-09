mock_provider "azurerm" {}

variables {
  az_region           = "westus"
  namespace           = "ex"
  stage               = "dev"
  resource_group_name = "rg-example"
  identities = {
    app = {
      role_assignments = {
        acr-pull    = { scope = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg", role_definition_name = "AcrPull" }
        kv-secrets  = { scope = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg", role_definition_name = "Key Vault Secrets User" }
        blob-writer = { scope = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg", role_definition_name = "Storage Blob Data Contributor" }
      }
    }
    deploy = {
      federated_identity_credentials = {
        main = { subject = "repo:example-org/example-repo:ref:refs/heads/main" }
      }
    }
  }
}

run "several_roles_same_scope_and_oidc" {
  command = plan

  assert {
    condition     = length(azurerm_role_assignment.default) == 3
    error_message = "Three roles on one scope should all be kept."
  }
  assert {
    condition     = azurerm_user_assigned_identity.default["deploy"].name == "ex-dev-wus-deploy-id"
    error_message = "Unexpected identity name."
  }
  assert {
    condition     = azurerm_federated_identity_credential.default["deploy/main"].issuer == "https://token.actions.githubusercontent.com"
    error_message = "GitHub issuer default missing."
  }
}
