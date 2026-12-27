output "key_vault_id" {
  description = "Resource ID of the Key Vault holding the secrets."
  value       = azurerm_key_vault.key_vault.id
}

output "secret_uris" {
  description = "Key Vault secret URIs, keyed like secret_names."
  value       = local.secret_uris
}

output "cloud_config_variables" {
  description = "Custom data variables the VM needs to read the secrets at first boot: <variable>SecretUri per secret, keyVaultPrivateIp and keyVaultIdentityClientId. Render each as a name=\"value\" line."
  value = merge(
    { for name, uri in local.secret_uris : "${name}SecretUri" => uri },
    {
      keyVaultPrivateIp        = local.private ? azurerm_private_endpoint.key_vault[0].private_service_connection[0].private_ip_address : ""
      keyVaultIdentityClientId = azurerm_user_assigned_identity.identity.client_id
    }
  )
}

output "private_ip" {
  description = "Private IP of the Key Vault private endpoint. Pass it in the custom data so the VM connects to the Key Vault through it. Empty without a private endpoint."
  value       = local.private ? azurerm_private_endpoint.key_vault[0].private_service_connection[0].private_ip_address : ""
}

output "identity_id" {
  description = "Resource ID of the user-assigned managed identity granted 'Key Vault Secrets User' on the Key Vault. Attach it to the VM or scale set."
  value       = azurerm_user_assigned_identity.identity.id
}

output "identity_client_id" {
  description = "Client ID of the user-assigned managed identity. Pass it in the custom data so the VM requests its Key Vault token for this identity."
  value       = azurerm_user_assigned_identity.identity.client_id
}

output "role_assignment_id" {
  description = "ID of the 'Key Vault Secrets User' role assignment. Make the VM or scale set depend on it, so the access exists before first boot."
  value       = azurerm_role_assignment.secrets_user.id
}
