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

variable "cluster_name" {
  description = "Cluster name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,62}[A-Za-z0-9])?$", var.cluster_name))
    error_message = "Variable [cluster_name] must be 1-64 characters, contain only alphanumerics and hyphens, and must not start or end with a hyphen."
  }
}

variable "location" {
  description = "The location/region where resources will be created. The full list of Azure regions can be found at https://azure.microsoft.com/regions."
  type        = string
}

variable "extended_zone" {
  description = "Deploy in Azure Extended Zone for ultra-low latency edge computing. Use 'losangeles', 'perth', or 'None' for standard regions."
  type        = string
  default     = "None"

  validation {
    condition     = contains(["None", "losangeles", "perth"], var.extended_zone)
    error_message = "Variable [extended_zone] must be one of: 'None', 'losangeles', 'perth'."
  }

  validation {
    condition     = var.extended_zone == "None" || contains(lookup(local.extended_zone_region_map, var.extended_zone, []), var.location)
    error_message = "Extended zone '${var.extended_zone}' is not available in region '${var.location}'. Los Angeles requires westus; Perth requires australiaeast."
  }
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
  description = "Administrator username of deployed VM. Due to Azure limitations 'notused' name can be used."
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
  type        = string
  description = "(Optional) The SSH public key for SSH authentication to the template instances."
  default     = ""
}


variable "sic_key" {
  description = "Secure Internal Communication (SIC) key."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.sic_key) >= 12
    error_message = "Variable [sic_key] must be at least 12 characters long."
  }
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

variable "number_of_vm_instances" {
  description = "Number of VM instances to deploy."
  type        = string
  default     = "2"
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
  validation {
    condition     = var.extended_zone == "None" || var.os_version != "R8110"
    error_message = "Extended Zones are not supported for R81.10 (R8110). Please use a higher version or set extended_zone to 'None'."
  }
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

variable "is_blink" {
  description = "Define if blink image is used for deployment"
  default     = true
}

variable "enable_custom_metrics" {
  description = "Indicates whether CloudGuard Metrics will be use for Cluster members monitoring."
  type        = bool
  default     = true
}

variable "availability_type" {
  description = "Specifies whether to deploy the solution based on Azure Availability Set or based on Azure Availability Zone."
  type        = string
  default     = "Availability Zone"

  validation {
    condition = contains([
      "Availability Zone",
      "Availability Set"
    ], var.availability_type)
    error_message = "Variable [availability_type] must be one of the following: 'Availability Zone', 'Availability Set'."
  }

  validation {
    condition     = var.extended_zone == "None" || var.availability_type != "Availability Set"
    error_message = "Availability Sets are not supported in extended zones. Set availability_type to 'Availability Zone' when using extended_zone."
  }
}

variable "availability_zones" {
  description = "A list of availability zones to use for Scale Set."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.availability_zones) <= 2
    error_message = "The number of availability zones must be 1 or 2."
  }

  validation {
    condition     = var.extended_zone == "None" || length(var.availability_zones) == 0
    error_message = "Availability zones must be empty when using extended zones."
  }
}

//********************** Natworking Variables **************************//
variable "vnet_name" {
  description = "Virtual Network name."
  type        = string
}

variable "existing_vnet_resource_group" {
  description = "The name of the resource group where the Virtual Network is located. Required when using an existing Virtual Network."
  type        = string
  default     = ""
}

variable "frontend_subnet_name" {
  description = "The Virtual Network subnet name for the frontend interface."
  type        = string
}

variable "backend_subnet_name" {
  description = "The Virtual Network subnet name for the backend interface."
  type        = string
}

variable "address_space" {
  description = "The address space that is used by a Virtual Network."
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_prefixes" {
  description = "Address prefix to be used for network subnets."
  type        = list(string)
  default     = ["10.0.0.0/24", "10.0.1.0/24"]
}

variable "frontend_private_ip_start_host" {
  description = "Starting host number in frontend subnet for member A. Member B uses +1 and cluster VIP uses +2."
  type        = number
  default     = 5
}

variable "backend_private_ip_start_host" {
  description = "Starting host number in backend subnet for member A. Member B uses +1."
  type        = number
  default     = 5
}

variable "backend_lb_private_ip_host" {
  description = "Host number in backend subnet used by backend load balancer frontend IP configuration."
  type        = number
  default     = 4
}

variable "nsg_id" {
  description = "(Optional) The Network Security Group ID."
  type        = string
  default     = ""
}

//********************** Additional NICs Variables **************************//
variable "deploy_additional_nic" {
  description = "Deploy an additional NIC (eth2) on each cluster member, in its own subnet with its own cluster VIP."
  type        = bool
  default     = false
}

variable "additional_subnet_name" {
  description = "The Virtual Network subnet name for the additional interface. Relevant only when deploy_additional_nic is true."
  type        = string
  default     = "Additional1"

  validation {
    condition     = !var.deploy_additional_nic || var.additional_subnet_name != ""
    error_message = "Variable [additional_subnet_name] must not be empty when deploy_additional_nic is true."
  }
}

variable "additional_subnet_prefix" {
  description = "Address prefix to be used for the additional subnet. Relevant only when deploy_additional_nic is true and the module creates the Virtual Network."
  type        = string
  default     = "10.0.2.0/24"
}

variable "additional_subnet_start_address" {
  description = "Starting host number in the additional subnet for member A. Member B uses +1 and the cluster VIP uses +2. Relevant only when deploy_additional_nic is true."
  type        = number
  default     = 5
}

variable "storage_account_deployment_mode" {
  description = "The deployment mode for the storage account. Options are 'New', 'Existing', 'Managed' and 'None'. If 'Existing', the storage account must be specified in the variable 'existing_storage_account_id'."
  type        = string
  default     = "New"
}

variable "os_disk_type" {
  description = "Type of the VM OS managed disk. Premium_LRS = Premium SSD, StandardSSD_LRS = Standard SSD."
  type        = string
  default     = null

  validation {
    condition     = var.os_disk_type == null || contains(["Premium_LRS", "StandardSSD_LRS", "Standard_LRS"], var.os_disk_type)
    error_message = "Variable [os_disk_type] must be one of 'Premium_LRS', 'StandardSSD_LRS'."
  }

  validation {
    condition     = var.os_disk_type == null || var.extended_zone == "None" || contains(["Premium_LRS", "StandardSSD_LRS"], var.os_disk_type)
    error_message = "Extended zone deployments require an SSD OS disk type: 'Premium_LRS' or 'StandardSSD_LRS'."
  }
}

variable "add_storage_account_ip_rules" {
  description = "Add Storage Account IP rules that allow access to the Serial Console only for IPs based on their geographic location."
  type        = bool
  default     = false
}

variable "storage_account_additional_ips" {
  description = "IPs/CIDRs that are allowed access to the Storage Account."
  type        = list(string)
  default     = []
}

variable "existing_storage_account_name" {
  type        = string
  description = "The name of an existing storage account to use if 'storage_account_deployment_mode' is set to 'Existing'."
  default     = ""
}

variable "existing_storage_account_resource_group_name" {
  type        = string
  description = "The resource group name of an existing storage account to use if 'storage_account_deployment_mode' is set to 'Existing'."
  default     = ""
}

variable "sku" {
  description = "SKU"
  type        = string
  default     = "Standard"
}

variable "security_rules" {
  description = "Security rules for the Network Security Group using this format [name, priority, direction, access, protocol, source_source_port_rangesport_range, destination_port_ranges, source_address_prefix, destination_address_prefix, description]."
  type        = list(any)
  default = [
    {
      name                       = "AllowAllInBound"
      priority                   = "100"
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "*"
      source_port_ranges         = "*"
      destination_port_ranges    = "*"
      description                = "Allow all inbound connections"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    }
  ]
}

variable "enable_public_ips" {
  description = "Deploy public IPs for the cluster members. If false, enable_cluster_vips must also be false, because cluster VIPs need public IPs."
  type        = bool
  default     = true
}

variable "enable_external_lb" {
  description = "Create the external load balancer and its public IP."
  type        = bool
  default     = true
}

variable "enable_cluster_vips" {
  description = "Deploy the cluster VIPs. If false, no VIP is deployed on any NIC. If true, enable_public_ips must be true."
  type        = bool
  default     = true

  validation {
    condition     = var.enable_public_ips || !var.enable_cluster_vips
    error_message = "enable_cluster_vips requires enable_public_ips = true."
  }
}

variable "vips_names" {
  description = "Names to be used for the VIPs."
  type        = list(string)
  default     = []

  # More than 10 VIPs may result in not enough available IPs available in IpPrefix
  validation {
    condition     = length(var.vips_names) < 10
    error_message = "The number of VIPs must be less than 10."
  }

  validation {
    condition     = var.enable_cluster_vips || length(var.vips_names) == 0
    error_message = "vips_names requires enable_cluster_vips = true."
  }
}

//********************* Load Balancers Variables **********************//
variable "lb_probe_name" {
  description = "Name to be used for lb health probe."
  type        = string
  default     = "health_prob_port"
}

variable "lb_probe_port" {
  description = "Port to be used for load balancer health probes and rules."
  type        = string
  default     = "8117"
}

variable "lb_probe_protocol" {
  description = "Protocols to be used for load balancer health probes and rules."
  type        = string
  default     = "Tcp"
}

variable "lb_probe_unhealthy_threshold" {
  description = "Number of times load balancer health probe has an unsuccessful attempt before considering the endpoint unhealthy."
  type        = number
  default     = 2
}

variable "lb_probe_interval" {
  description = "Interval in seconds load balancer health probe rule perfoms a check."
  type        = number
  default     = 5
}

variable "enable_floating_ip" {
  description = "Indicates whether the load balancers will be deployed with floating IP."
  type        = bool
  default     = true
}

variable "use_public_ip_prefix" {
  description = "Indicates whether the public IP resources will be deployed with public IP prefix."
  type        = bool
  default     = false

  validation {
    condition     = var.extended_zone == "None" || !var.use_public_ip_prefix
    error_message = "Public IP prefix (use_public_ip_prefix) is not supported in extended zone deployments."
  }

  validation {
    condition     = var.enable_public_ips || !var.use_public_ip_prefix
    error_message = "use_public_ip_prefix requires enable_public_ips = true."
  }
}

variable "create_public_ip_prefix" {
  description = "Indicates whether the public IP prefix will created or an existing will be used."
  type        = bool
  default     = false
}

variable "existing_public_ip_prefix_id" {
  description = "The existing public IP prefix resource id."
  type        = string
  default     = ""
}
