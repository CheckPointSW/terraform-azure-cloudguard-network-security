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

variable "create_resource_group" {
  description = "Controls whether a new Azure Resource Group should be created or an existing one should be used. Set to false to use a pre-existing resource group; resource_group_id must be provided."
  type        = bool
  default     = true
}

variable "resource_group_id" {
  description = "Azure Resource Group ID. Required when create_resource_group=false (both for pre-existing RG and same-apply deployments)."
  type        = string
  default     = ""
}

variable "vmss_name" {
  description = "VMSS name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,62}[A-Za-z0-9])?$", var.vmss_name))
    error_message = "Variable [vmss_name] must be 1-64 characters, contain only alphanumerics and hyphens, and must not start or end with a hyphen."
  }
}

variable "location" {
  description = "The location/region where resources will be created. The full list of Azure regions can be found at https://azure.microsoft.com/regions."
  type        = string
}

variable "extended_zone" {
  description = "Azure Extended Zone name for Uniform VMSS, or 'None' for regional deployment. Keep location set to the site's parent region."
  type        = string
  default     = "None"
  nullable    = false

  validation {
    condition     = length(trimspace(var.extended_zone)) > 0 && var.extended_zone == trimspace(var.extended_zone)
    error_message = "extended_zone must be 'None' or a nonempty Azure Extended Zone name without leading or trailing whitespace."
  }

  // Flexible VMSS is not currently supported in Extended Zones.
  validation {
    condition     = var.extended_zone == "None" || var.orchestration_mode != "Flexible"
    error_message = "Extended Zone placement for Flexible VMSS is not implemented yet. Use Uniform for this increment, or set extended_zone to 'None' for regional Flexible deployment."
  }

  validation {
    condition     = var.extended_zone == "None" || !var.enable_ipv6
    error_message = "Extended Zone cannot be used with IPv6."
  }

  validation {
    condition     = var.extended_zone == "None" || var.os_version != "R8110"
    error_message = "Extended Zone requires version R81.20 or above."
  }

  validation {
    condition     = var.extended_zone == "None" || contains(["Premium_LRS", "StandardSSD_LRS"], coalesce(var.os_disk_type, "StandardSSD_LRS"))
    error_message = "Extended Zone requires Premium SSD or Standard SSD."
  }

  validation {
    condition     = var.extended_zone == "None" || (var.availability_zones_num == "0" && length(var.availability_zones) == 0)
    error_message = "Extended Zone cannot be used with Availability Zones."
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
  description = "(Optional) The SSH public key for SSH authentication to the template instances."
  type        = string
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

variable "store_secrets_in_key_vault" {
  description = "Store the SIC key in a Key Vault created in the resource group, and pass only its secret URI in the custom data. Each instance reads it at first boot with a user-assigned managed identity created and granted access before the scale set, so the deployer must be able to create role assignments. When instance_level_public_ipv4 is false, the Key Vault gets a private endpoint and public access is disabled. Requires an image that reads secrets from Key Vault."
  type        = bool
  default     = true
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
  description = "OS disk size (GB). Select a number between 100 and 3995."
  type        = string
  default     = "100"

  validation {
    condition     = can(regex("^[0-9]+$", var.disk_size)) && tonumber(var.disk_size) >= 100 && tonumber(var.disk_size) <= 3995
    error_message = "Variable [disk_size] must be a whole number in the range 100 - 3995 (GB)."
  }
}

variable "os_version" {
  description = "GAIA OS version."
  type        = string
}

variable "vm_os_sku" {
  description = "The sku of the image to be deployed."
  type        = string
}

variable "vm_os_offer" {
  description = "The name of the offer of the image that you want to deploy."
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

variable "user_assigned_identity_ids" {
  description = "User-assigned managed identity resource IDs to attach to the VMSS. When enable_custom_metrics is true, the VMSS gets a combined 'SystemAssigned, UserAssigned' identity. When enable_custom_metrics is false, only the user-assigned identities are attached."
  type        = list(string)
  default     = []
}

variable "availability_zones_num" {
  description = "The number of availability zones to use for Scale Set. Note that the load balancers and their IP addresses will be redundant in any case."
  type        = string
  default     = "0"

  validation {
    condition     = can(regex("^[0-9]+$", var.availability_zones_num)) && tonumber(var.availability_zones_num) >= 0
    error_message = "Variable [availability_zones_num] must be a whole number (e.g. \"0\", \"1\", \"2\", \"3\")."
  }
}

variable "availability_zones" {
  description = "A list of availability zones to use for Scale Set."
  type        = list(string)
  default     = []
}

variable "is_blink" {
  description = "Define if blink image is used for deployment."
  default     = true
}

variable "configuration_template_name" {
  description = "The configuration template name as it appears in the configuration file."
  type        = string
}

variable "enable_custom_metrics" {
  description = "Enable CloudGuard metrics in order to send statuses and statistics collected from VMSS instances to the Azure Monitor service."
  type        = bool
  default     = true
}

//*********************** Management Variables **************************//
variable "management_name" {
  description = "The name of the management server as it appears in the configuration file."
  type        = string
}

variable "management_IP" {
  description = "Private IP of the management server, reached through eth0. Required only when management_interface is 'eth0-private'; leave empty otherwise."
  type        = string
  default     = ""

  validation {
    condition     = var.management_IP == "" || can(cidrhost("${var.management_IP}/32", 0))
    error_message = "Variable [management_IP] must be a single IPv4 address without a prefix length."
  }

  validation {
    condition     = var.management_interface != "eth0-private" || var.management_IP != ""
    error_message = "Variable [management_IP] is required when management_interface is 'eth0-private'."
  }
}

variable "management_interface" {
  description = "Manage the Gateways in the Scale Set via the instance's external (eth0) or internal (eth1) NIC's private IP address."
  type        = string
  default     = "eth1-private"

  validation {
    condition = contains([
      "eth0-public",
      "eth0-private",
      "eth1-private"
    ], var.management_interface)
    error_message = "Variable [management_interface] must be one of the following: 'eth0-public', 'eth0-private', 'eth1-private'."
  }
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

variable "enable_ipv6" {
  description = "Enable dual-stack IPv6 support for the VMSS deployment."
  type        = bool
  default     = false
}

variable "vnet_ipv6_address_space" {
  description = "The IPv6 address space that is used by the Virtual Network."
  type        = string
  default     = "ace:cab:deca::/48"
}

variable "subnet_ipv6_prefixes" {
  description = "IPv6 address prefixes to be used for network subnets."
  type        = list(string)
  default     = ["ace:cab:deca:deed::/64", "ace:cab:deca:deee::/64"]
}

variable "backend_lb_ipv6_address" {
  description = "Static IPv6 address for the internal load balancer frontend. Leave empty for dynamic allocation."
  type        = string
  default     = "ace:cab:deca:deee::a"
}

variable "ipv6_allocated_outbound_ports" {
  description = "Number of allocated outbound ports for IPv6 SNAT on the external load balancer."
  type        = number
  default     = 1024

  validation {
    condition     = var.ipv6_allocated_outbound_ports >= 1024 && var.ipv6_allocated_outbound_ports <= 64000
    error_message = "Variable [ipv6_allocated_outbound_ports] must be in the range 1024 - 64000."
  }
}

variable "enable_nsg" {
  description = "Controls whether a Network Security Group is created (or used if nsg_id is provided). When true and a new VNet is created, the NSG is associated with the subnets. Set to false to skip NSG creation and association entirely."
  type        = bool
  default     = true
}

variable "nsg_id" {
  description = "(Optional) The ID of an existing Network Security Group to use instead of creating a new one."
  type        = string
  default     = ""
}

variable "instance_level_public_ipv4" {
  description = "Assign a public IPv4 address to each VMSS instance on eth0. Set to false when instances should only be reachable through a load balancer or private connectivity."
  type        = bool
  default     = true
}

variable "instance_public_ip_prefix_mode" {
  description = "Source of instance public IPv4 addresses: None (Azure-assigned), New (create a Public IP Prefix), or Existing (use existing_instance_public_ip_prefix_id). Independent of load balancer prefix settings."
  type        = string
  default     = "None"

  validation {
    condition     = try(contains(["None", "New", "Existing"], var.instance_public_ip_prefix_mode), false)
    error_message = "instance_public_ip_prefix_mode must be None, New or Existing."
  }

  validation {
    condition     = var.instance_public_ip_prefix_mode == "None" || var.instance_level_public_ipv4
    error_message = "New and Existing modes require instance_level_public_ipv4 = true."
  }

  validation {
    condition     = var.instance_public_ip_prefix_mode != "New" || try(tonumber(var.maximum_number_of_vm_instances) <= var.instance_public_ip_prefix_address_count, false)
    error_message = "Maximum instances must not exceed instance_public_ip_prefix_address_count in New mode."
  }
}

variable "instance_public_ip_prefix_address_count" {
  description = "Number of public IPv4 addresses reserved in New mode: 16, 8, 4 or 2. Unused in other modes."
  type        = number
  default     = 16

  validation {
    condition     = try(contains([16, 8, 4, 2], var.instance_public_ip_prefix_address_count), false)
    error_message = "instance_public_ip_prefix_address_count must be 16, 8, 4 or 2."
  }
}

variable "existing_instance_public_ip_prefix_id" {
  description = "Full resource ID of an existing Standard IPv4 Public IP Prefix in the scale set subscription and region. Required for Existing mode; leave empty otherwise. Caller owns the prefix and ensures compatible zones and free capacity."
  type        = string
  default     = ""

  validation {
    condition = var.instance_public_ip_prefix_mode == "Existing" ? can(regex(
      "(?i)^/subscriptions/${var.subscription_id}/resourceGroups/[^/[:space:]]+/providers/Microsoft\\.Network/publicIPPrefixes/[^/[:space:]]+$",
      var.existing_instance_public_ip_prefix_id
    )) : var.existing_instance_public_ip_prefix_id == ""
    error_message = "Existing mode requires a full Public IP Prefix resource ID in subscription_id; leave the ID empty in other modes."
  }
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
    condition     = var.os_disk_type == null ? true : contains(["Premium_LRS", "StandardSSD_LRS", "Standard_LRS"], var.os_disk_type)
    error_message = "Variable [os_disk_type] must be one of 'Premium_LRS', 'StandardSSD_LRS'."
  }
}

variable "encryption_at_host_enabled" {
  description = "Enable encryption at host (end-to-end encryption of temp disk and OS/data disk caches on the VM host). Requires the Microsoft.Compute/EncryptionAtHost feature registered on the subscription and a supported VM size; not compatible with Azure Disk Encryption."
  type        = bool
  default     = false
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
  description = "Security rules for the Network Security Group using this format [name, priority, direction, access, protocol, source_port_ranges, destination_port_ranges, source_address_prefix, destination_address_prefix, description]."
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

//********************* Load Balancers Variables **********************//
variable "deployment_mode" {
  description = "The type of the deployment. 'Standard' deploys both load balancers, 'External' deploys only the external load balancer, 'Internal' deploys only the internal load balancer, 'None' skips load balancer creation entirely (use when LBs are managed externally)."
  type        = string
  default     = "Standard"

  validation {
    condition = contains([
      "Standard",
      "External",
      "Internal",
      "None"
    ], var.deployment_mode)
    error_message = "Variable [deployment_mode] must be one of the following: 'Standard', 'External', 'Internal', 'None'."
  }
}

variable "frontend_lb_pool_ids" {
  description = "(Optional) List of externally managed frontend load balancer backend pool IDs to associate with the VMSS eth0 NIC. Used when deployment_mode is 'None'."
  type        = list(string)
  default     = []
}

variable "frontend_lb_pool_v6_ids" {
  description = "(Optional) List of externally managed frontend load balancer backend pool IDs (IPv6) to associate with the VMSS eth0 NIC. Used when deployment_mode is 'None' and enable_ipv6 is true."
  type        = list(string)
  default     = []
}

variable "backend_lb_pool_ids" {
  description = "(Optional) List of externally managed backend load balancer backend pool IDs to associate with the VMSS eth1 NIC. Used when deployment_mode is 'None'."
  type        = list(string)
  default     = []
}

variable "backend_lb_pool_v6_ids" {
  description = "(Optional) List of externally managed backend load balancer backend pool IDs (IPv6) to associate with the VMSS eth1 NIC. Used when deployment_mode is 'None' and enable_ipv6 is true."
  type        = list(string)
  default     = []
}

variable "backend_lb_IP_address" {
  description = "The IP address is defined by its position in the subnet. Not used when deployment_mode is 'None'."
  type        = number
  default     = 4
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
  description = "Interval in seconds load balancer health probe rule performs a check."
  type        = number
  default     = 5
}

variable "frontend_port" {
  description = "Port that will be exposed to the external Load Balancer."
  type        = string
  default     = "80"
}

variable "backend_port" {
  description = "Port that will be exposed to the external Load Balance."
  type        = string
  default     = "80"
}

variable "frontend_load_distribution" {
  description = "Specifies the load balancing distribution type to be used by the frontend load balancer. Not used when deployment_mode is 'None'."
  type        = string
  default     = "Default"

  validation {
    condition = contains([
      "Default",
      "SourceIP",
      "SourceIPProtocol"
    ], var.frontend_load_distribution)
    error_message = "Variable [frontend_load_distribution] must be one of the following: 'Default', 'SourceIP', 'SourceIPProtocol'."
  }
}

variable "backend_load_distribution" {
  description = "Specifies the load balancing distribution type to be used by the backend load balancer. Not used when deployment_mode is 'None'."
  type        = string
  default     = "Default"

  validation {
    condition = contains([
      "Default",
      "SourceIP",
      "SourceIPProtocol"
    ], var.backend_load_distribution)
    error_message = "Variable [backend_load_distribution] must be one of the following: 'Default', 'SourceIP', 'SourceIPProtocol'."
  }
}

variable "enable_floating_ip" {
  description = "Indicates whether the load balancers will be deployed with floating IP."
  type        = bool
  default     = true
}

variable "use_public_ip_prefix" {
  description = "Indicates whether the load balancer frontend public IP will be allocated from a public IP prefix. Does not affect the VMSS instance-level public IPs (see instance_public_ip_prefix_mode)."
  type        = bool
  default     = false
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

//********************** Scale Set variables *******************//
variable "number_of_vm_instances" {
  description = "Default number of VM instances to deploy."
  type        = string
  default     = "2"
}

variable "minimum_number_of_vm_instances" {
  description = "Minimum number of VM instances to deploy."
  type        = string

  validation {
    condition     = tonumber(var.minimum_number_of_vm_instances) >= 0 && tonumber(var.minimum_number_of_vm_instances) <= 99
    error_message = "Variable [minimum_number_of_vm_instances] must be in the range 0 - 99."
  }
}

variable "maximum_number_of_vm_instances" {
  description = "Maximum number of VM instances to deploy."
  type        = string

  validation {
    condition     = tonumber(var.maximum_number_of_vm_instances) >= 0 && tonumber(var.maximum_number_of_vm_instances) <= 99
    error_message = "Variable [maximum_number_of_vm_instances] must be in the range 0 - 99."
  }
}

variable "cpu_scale_in_threshold" {
  description = "Average CPU percentage below which the scale set scales in."
  type        = number
  default     = 60
  nullable    = false
}

variable "cpu_scale_out_threshold" {
  description = "Average CPU percentage above which the scale set scales out."
  type        = number
  default     = 80
  nullable    = false

  validation {
    condition = (
      var.cpu_scale_in_threshold >= 0 &&
      var.cpu_scale_in_threshold < var.cpu_scale_out_threshold &&
      var.cpu_scale_out_threshold <= 100
    )
    error_message = "CPU autoscale thresholds must satisfy 0 <= cpu_scale_in_threshold < cpu_scale_out_threshold <= 100."
  }
}

variable "notification_email" {
  description = "(Optional) A single email address to notify when an automatic scaling operation occurs. Leave empty to disable notifications."
  type        = string
  default     = ""

  validation {
    condition     = var.notification_email == "" || can(regex("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", var.notification_email))
    error_message = "Variable [notification_email] must be empty or a valid email address."
  }
}

variable "set_static_health_probe" {
  type    = bool
  default = false
}

//********************** Orchestration (VMSS Flex) variables *******************//
variable "orchestration_mode" {
  description = "VMSS orchestration mode. 'Uniform' (default) deploys the classic scale set (azurerm_linux_virtual_machine_scale_set), where all members share one identical VM model. 'Flexible' deploys members as standard Azure VMs (azurerm_orchestrated_virtual_machine_scale_set), enabling per-instance effective routes and VTap packet mirroring. The orchestration mode is immutable and cannot be changed after deployment."
  type        = string
  default     = "Uniform"

  validation {
    condition = contains([
      "Uniform",
      "Flexible"
    ], var.orchestration_mode)
    error_message = "Variable [orchestration_mode] must be one of the following: 'Uniform', 'Flexible'."
  }
}

variable "platform_fault_domain_count" {
  description = "Number of fault domains the Flexible scale set spreads instances across. Flexible only; ignored in Uniform. Zonal deployments support 1 only; regional (no zones) supports 1, 2 or 3."
  type        = number
  default     = 1

  validation {
    condition     = var.platform_fault_domain_count >= 1 && var.platform_fault_domain_count <= 3
    error_message = "Variable [platform_fault_domain_count] must be in the range 1 - 3."
  }

  validation {
    condition     = !(var.orchestration_mode == "Flexible" && var.availability_zones_num != "0") || var.platform_fault_domain_count == 1
    error_message = "Variable [platform_fault_domain_count] must be 1 when deploying Flexible orchestration across availability zones (availability_zones_num != \"0\")."
  }
}
