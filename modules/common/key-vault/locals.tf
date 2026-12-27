locals {
  private     = var.enable_private_endpoint != null ? var.enable_private_endpoint : var.private_endpoint_subnet_id != ""
  secret_uris = { for key, name in var.secret_names : key => "${azurerm_key_vault.key_vault.vault_uri}secrets/${name}" }
}
