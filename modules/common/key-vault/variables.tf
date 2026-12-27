variable "resource_group_name" {
  description = "Resource group in which the Key Vault is created."
  type        = string
}

variable "location" {
  description = "Location of the Key Vault."
  type        = string
}

variable "tags" {
  description = "Tags of the Key Vault."
  type        = map(string)
  default     = {}
}

variable "secret_names" {
  description = "Secrets the VM reads at first boot, as a map of custom data variable name (for example sicKey) to Key Vault secret name."
  type        = map(string)

  validation {
    condition     = alltrue([for name in values(var.secret_names) : can(regex("^[a-zA-Z0-9-]{1,127}$", name))])
    error_message = "Variable [secret_names] values must be Key Vault secret names (1-127 letters, digits and dashes)."
  }
}

variable "secret_values" {
  description = "Values written to the Key Vault, keyed like secret_names. Ephemeral and written through a write-only argument, so they never reach the plan or state."
  type        = map(string)
  sensitive   = true
  ephemeral   = true
}

variable "key_vault_name_prefix" {
  description = "Prefix of the Key Vault name. A random 12 characters suffix is appended."
  type        = string
  default     = "cp-kv-"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9-]{0,11}$", var.key_vault_name_prefix))
    error_message = "Variable [key_vault_name_prefix] must start with a letter and be up to 12 letters, digits and dashes."
  }
}

variable "enable_private_endpoint" {
  description = "Create the private endpoint. Known at plan time, unlike the subnet ID. When null, a non-empty private_endpoint_subnet_id enables it."
  type        = bool
  default     = null
}

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for a private endpoint to the Key Vault. When set, public network access to the Key Vault is disabled and the VM reaches it through the endpoint IP. Leave empty to keep the Key Vault public."
  type        = string
  default     = ""
}
