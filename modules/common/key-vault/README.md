# Key Vault secrets submodule

Creates what a VM or scale set needs to read its secrets from Key Vault at first boot, instead of receiving them in the custom data:

- A Key Vault (RBAC authorization) holding the secrets. The values are written with a write-only argument, so they do not reach the plan or state.
- A user-assigned managed identity, granted **Key Vault Secrets User** on the Key Vault. It exists with its role before any VM, and works on VMs and on Uniform and Flexible scale sets.
- Optionally, a private endpoint to the Key Vault, with public network access disabled. No private DNS zone is created: the VM gets the endpoint IP and connects to it directly.

The deployer must be able to create role assignments (`Microsoft.Authorization/roleAssignments/write`). Requires Terraform 1.11 or higher.

## Adding it to a module

1. Call the submodule, keyed by the custom data variable each secret replaces:
   ```hcl
   module "key_vault" {
     count  = var.store_secrets_in_key_vault ? 1 : 0
     source = "../common/key-vault"

     resource_group_name        = module.common.resource_group_name
     location                   = module.common.resource_group_location
     secret_names               = { sicKey = "sic-key" }
     secret_values              = { sicKey = var.sic_key }
     enable_private_endpoint    = false
     private_endpoint_subnet_id = "" // or a subnet ID for a private endpoint
   }
   ```
2. Attach `module.key_vault[0].identity_id` to the VM or scale set identity (`UserAssigned`), and make it depend on `module.key_vault`, so the role exists before first boot.
3. Pass an empty value for each secret in the custom data, and render each entry of `module.key_vault[0].cloud_config_variables` (empty when disabled) as its own line in the cloud-init template, in the same `name="${value}"` style as the other lines, so the template stays valid Python for the pyflakes check:
   ```
   sicKey="${sic_key}"
   sicKeySecretUri="${sic_key_secret_uri}"
   keyVaultPrivateIp="${key_vault_private_ip}"
   keyVaultIdentityClientId="${key_vault_identity_client_id}"
   ```
   The gateway reads each `<variable>SecretUri` with the identity in `keyVaultIdentityClientId`, through `keyVaultPrivateIp` when set.

## Outputs

| Output | Description |
|---|---|
| `key_vault_id` | The ID of the Key Vault. |
| `secret_uris` | The secret URIs, keyed like `secret_names`. |
| `cloud_config_variables` | The custom data variables to render, as a map of name to value. |
| `identity_id` | The ID of the user-assigned managed identity to attach. |
| `identity_client_id` | The client ID of the identity. |
| `private_ip` | The private endpoint IP, empty without a private endpoint. |
| `role_assignment_id` | The ID of the identity role assignment. |
