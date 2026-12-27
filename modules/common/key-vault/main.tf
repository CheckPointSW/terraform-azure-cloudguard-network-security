//********************** Key Vault **************************//
// Holds the secrets the VMs read at first boot with a user-assigned managed identity, so only secret
// URIs are passed in the custom data. The identity gets its role before any VM exists, and works on
// both Uniform and Flexible scale sets.
data "azurerm_client_config" "current" {}

resource "random_string" "key_vault_suffix" {
  length  = 12
  special = false
  upper   = false
}

resource "azurerm_key_vault" "key_vault" {
  name                          = "${var.key_vault_name_prefix}${random_string.key_vault_suffix.result}"
  location                      = var.location
  resource_group_name           = var.resource_group_name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = "standard"
  rbac_authorization_enabled    = true
  soft_delete_retention_days    = 7
  purge_protection_enabled      = false
  public_network_access_enabled = !local.private
  tags                          = var.tags
}

// Named like the Key Vault, within the 24 characters limit for an identity assigned to a VM or scale set
resource "azurerm_user_assigned_identity" "identity" {
  name                = azurerm_key_vault.key_vault.name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

// Written through the management plane: no data-plane role or propagation wait for the deployer,
// and sensitive_body is write-only so the value never reaches the state
resource "azapi_resource" "secrets" {
  type      = "Microsoft.Resources/deployments@2022-09-01"
  name      = "${azurerm_key_vault.key_vault.name}-secrets"
  parent_id = join("/", slice(split("/", azurerm_key_vault.key_vault.id), 0, 5))
  body = {
    properties = {
      mode = "Incremental"
      template = {
        "$schema"      = "https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#"
        contentVersion = "1.0.0.0"
        parameters     = { for key, name in var.secret_names : key => { type = "secureString" } }
        resources = [for key, name in var.secret_names : {
          type       = "Microsoft.KeyVault/vaults/secrets"
          apiVersion = "2023-07-01"
          name       = "${azurerm_key_vault.key_vault.name}/${name}"
          properties = { value = "[parameters('${key}')]" }
        }]
      }
    }
  }
  sensitive_body = {
    properties = {
      parameters = { for key, name in var.secret_names : key => { value = var.secret_values[key] } }
    }
  }
  sensitive_body_version = {
    "properties.parameters" = "1"
  }
}

// The Key Vault holds only these secrets, so the role is granted on the vault
resource "azurerm_role_assignment" "secrets_user" {
  scope                = azurerm_key_vault.key_vault.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.identity.principal_id
  principal_type       = "ServicePrincipal"
}

//********************** Private endpoint **************************//
// No private DNS zone: the VM is given the endpoint IP and connects to it directly, so the
// deployment never collides with an existing privatelink.vaultcore.azure.net zone or custom DNS.
resource "azurerm_private_endpoint" "key_vault" {
  count               = local.private ? 1 : 0
  name                = "${azurerm_key_vault.key_vault.name}-pe"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${azurerm_key_vault.key_vault.name}-pe"
    private_connection_resource_id = azurerm_key_vault.key_vault.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }
}
