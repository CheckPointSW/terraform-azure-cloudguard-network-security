//********************** Basic Configuration Variables **************************//
variable "subscription_id" {
  description = "Subscription ID"
  type        = string
}

variable "tenant_id" {
  description = "Tenant ID"
  type        = string
}

variable "client_id" {
  description = "Application ID(Client ID). Optional - if omitted, authentication falls back to Azure CLI, Managed Identity, or ARM_* environment variables."
  type        = string
  default     = null
}

variable "client_secret" {
  description = "A secret string that the application uses to prove its identity when requesting a token. Also can be referred to as application password. Optional - if omitted, authentication falls back to Azure CLI, Managed Identity, or ARM_* environment variables."
  type        = string
  sensitive   = true
  default     = null
}

variable "resource_group_name" {
  description = "Azure Resource Group name to build into."
  type        = string
}

variable "mgmt_name" {
  description = "Management name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,62}[A-Za-z0-9])?$", var.mgmt_name))
    error_message = "Variable [mgmt_name] must be 1-64 characters, contain only alphanumerics and hyphens, and must not start or end with a hyphen."
  }
}

variable "location" {
  description = "The location/region where resource will be created. The full list of Azure regions can be found at https://azure.microsoft.com/regions."
  type        = string
}

variable "tags" {
  description = "Assign tags by resource."
  type        = map(map(string))
  default     = {}
}

//********************** Virtual Machine Instances Variables **************************//
variable "source_image_vhd_uri" {
  description = "The URI of the blob containing the development image. Please use noCustomUri if you want to use marketplace images."
  type        = string
  default     = "noCustomUri"
  validation {
    condition     = var.source_image_vhd_uri == "noCustomUri" || !can(regex("_v[67]$", var.vm_size))
    error_message = "VM sizes of the v6/v7 series are NVMe-only and cannot be deployed from a custom VHD (source_image_vhd_uri). Use a marketplace image (source_image_vhd_uri = \"noCustomUri\")."
  }
}

variable "hyper_v_generation" {
  description = "The Hyper-V generation of the virtual machine. Set to 'V2' to deploy a Generation 2 VM, or 'V1' for Generation 1. 'V2' is supported on Gaia version R82.10 or later."
  type        = string
  default     = "V1"
  validation {
    condition     = contains(["V1", "V2"], var.hyper_v_generation)
    error_message = "Variable [hyper_v_generation] must be one of 'V1', 'V2'."
  }
  validation {
    condition     = var.hyper_v_generation != "V2" || var.source_image_vhd_uri != "noCustomUri" || !contains(["R8110", "R8120", "R82"], var.os_version)
    error_message = "hyper_v_generation can be set to 'V2' only for a custom image, or for a marketplace image on Gaia version R82.10 or later."
  }
  validation {
    condition     = var.hyper_v_generation == "V2" || !can(regex("_v[67]$", var.vm_size))
    error_message = "VM sizes of the v6/v7 series require hyper_v_generation = 'V2' (a marketplace image on Gaia version R82.10 or later)."
  }
}

variable "admin_username" {
  description = "Administrator username of deployed VM. Due to Azure limitations 'notused' name can be used. Currently accepted for backward compatibility; the value supplied here is ignored and the shared common module's username is used instead."
  type        = string
  default     = "notused"
}

variable "authentication_type" {
  description = "Specifies whether a password authentication or SSH Public Key authentication should be used."
  type        = string
}

variable "admin_password" {
  description = "(Optional) Administrator password of the deployed VM. Required when authentication_type is 'Password'."
  type        = string
  default     = ""
  sensitive   = true

  validation {
    condition     = var.authentication_type == "SSH Public Key" || var.admin_password != ""
    error_message = "admin_password is required when authentication_type is 'Password'."
  }
}

variable "admin_SSH_key" {
  description = "(Optional) The SSH public key for SSH authentication to the template instances."
  type        = string
  default     = ""
}

variable "serial_console_password_hash" {
  description = "(Optional) Password hash for serial console connection. Relevant when using SSH Public Key authentication."
  type        = string
  default     = ""
  sensitive   = true
}

variable "maintenance_mode_password_hash" {
  description = "(Optional) Maintenance mode password hash, relevant only for R81.20 and higher versions."
  type        = string
  default     = ""
  sensitive   = true
}

variable "vm_size" {
  description = "Specifies size of Virtual Machine."
  type        = string
}

variable "disk_size" {
  description = "Storage data disk size size (GB). Select a number between 100 and 3995."
  type        = string
  default     = "200"

  validation {
    condition     = can(regex("^[0-9]+$", var.disk_size)) && tonumber(var.disk_size) >= 100 && tonumber(var.disk_size) <= 3995
    error_message = "Variable [disk_size] must be a whole number in the range 100 - 3995 (GB)."
  }
}

variable "os_version" {
  description = "GAIA OS version."
  type        = string
  default     = "R82"
}

variable "vm_os_sku" {
  description = "The sku of the image to be deployed."
  type        = string
}

variable "vm_os_offer" {
  description = "The name of the image offer to be deployed."
  type        = string
}

variable "allow_upload_download" {
  description = "Automatically download Blade Contracts and other important data. Improve product experience by sending data to Check Point."
  type        = bool
}

variable "admin_shell" {
  description = "The admin shell to configure on machine or the first time."
  type        = string
  default     = "/etc/cli.sh"
}

variable "bootstrap_script" {
  description = "An optional script to run on the initial boot."
  type        = string
  default     = ""
}

variable "zone" {
  description = "The availability zone to use for the Virtual Machine. Changing this forces a new resource to be created."
  type        = string
  default     = ""
}

//********************** Networking Variables **************************//
variable "vnet_name" {
  description = "Virtual Network name."
  type        = string
}

variable "existing_vnet_resource_group" {
  description = "The name of the resource group where the Virtual Network is located. Required when using an existing Virtual Network."
  type        = string
  default     = ""
}

variable "subnet_name" {
  description = "The Virtual Network subnet name."
  type        = string
}

variable "address_space" {
  description = "The address space that is used by a Virtual Network."
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_prefix" {
  description = "Address prefix to be used for network subnet."
  type        = string
  default     = "10.0.0.0/24"
}

variable "enable_ipv6" {
  description = "Enable IPv6 dual-stack networking support."
  type        = bool
  default     = false
}

variable "vnet_ipv6_address_space" {
  description = "The IPv6 address space that is used by the Virtual Network."
  type        = string
  default     = "ace:cab:deca::/48"
}

variable "subnet_ipv6_prefix" {
  description = "IPv6 address prefix to be used for network subnet."
  type        = string
  default     = "ace:cab:deca:deed::/64"
}

variable "management_GUI_client_network" {
  description = "Allowed GUI clients - GUI clients network CIDR. Use '0.0.0.0/0' to allow access from any IPv4 address."
  type        = string
  default     = "0.0.0.0/0"

  validation {
    condition     = can(regex("^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)(/(3[0-2]|2[0-9]|1[0-9]|[0-9]))$", var.management_GUI_client_network))
    error_message = "Variable [management_GUI_client_network] must be a valid IPv4 network CIDR (e.g. '0.0.0.0/0' for any)."
  }
}

variable "management_GUI_client_network_ipv6" {
  description = "Allowed GUI clients - GUI clients network IPv6 CIDR."
  type        = string
  default     = "::/0"

  validation {
    condition     = var.management_GUI_client_network_ipv6 == "" || can(regex("^(([0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}|([0-9A-Fa-f]{1,4}:){1,7}:|([0-9A-Fa-f]{1,4}:){1,6}:[0-9A-Fa-f]{1,4}|([0-9A-Fa-f]{1,4}:){1,5}(:[0-9A-Fa-f]{1,4}){1,2}|([0-9A-Fa-f]{1,4}:){1,4}(:[0-9A-Fa-f]{1,4}){1,3}|([0-9A-Fa-f]{1,4}:){1,3}(:[0-9A-Fa-f]{1,4}){1,4}|([0-9A-Fa-f]{1,4}:){1,2}(:[0-9A-Fa-f]{1,4}){1,5}|[0-9A-Fa-f]{1,4}(:[0-9A-Fa-f]{1,4}){1,6}|:(:[0-9A-Fa-f]{1,4}){1,7}|::)/(12[0-8]|1[01][0-9]|[1-9][0-9]|[0-9])$", var.management_GUI_client_network_ipv6))
    error_message = "Variable [management_GUI_client_network_ipv6] must be a valid IPv6 network CIDR or ''."
  }
}

variable "mgmt_enable_api" {
  description = "Enable api access to the management."
  type        = string
  default     = "disable"

  validation {
    condition = contains([
      "disable",
      "all",
      "management_only",
      "gui_clients"
    ], var.mgmt_enable_api)
    error_message = "Variable [mgmt_enable_api] must be one of the following: 'disable', 'all', 'management_only', 'gui_clients'."
  }
}

variable "nsg_id" {
  description = "(Optional) The Network Security Group ID."
  type        = string
  default     = ""
}

variable "storage_account_deployment_mode" {
  description = "The deployment mode for the storage account. Options are 'New', 'Existing', 'Managed' and 'None'. If 'Existing', the storage account must be specified in the variable 'existing_storage_account_id'."
  type        = string
  default     = "New"
}

variable "add_storage_account_ip_rules" {
  description = "Add Storage Account IP rules that allow access to the Serial Console only for IPs based on their geographic location."
  type        = bool
  default     = false
}

variable "storage_account_additional_ips" {
  description = "IPs / CIDRs that are allowed access to the Storage Account."
  type        = list(string)
  default     = []
}

variable "existing_storage_account_name" {
  description = "The name of an existing storage account to use if 'storage_account_deployment_mode' is set to 'Existing'."
  type        = string
  default     = ""
}

variable "existing_storage_account_resource_group_name" {
  description = "The resource group name of an existing storage account to use if 'storage_account_deployment_mode' is set to 'Existing'."
  type        = string
  default     = ""
}

variable "sku" {
  description = "SKU"
  type        = string
  default     = "Standard"
}

variable "security_rules" {
  description = "Additional security rules for the Network Security Group using this format [name, priority, direction, access, protocol, source_port_ranges, destination_port_ranges, source_address_prefix, destination_address_prefix, description]."
  type        = list(any)
  default     = []
}
