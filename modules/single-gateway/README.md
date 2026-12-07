# Check Point CloudGuard Single Gateway Module

Terraform module which deploys a Check Point CloudGuard Network Security Single Gateway solution in Azure with IPv4 and IPv6 dual-stack support.

As part of the deployment the following resources are created:
- Resource group
- Virtual network
- Network security group
- System assigned identity
- Storage account
- Standard Load Balancer (when IPv6 is enabled)

This solution uses the following submodules:
- common - used for creating a resource group and defining common variables.
- vnet - used for creating new virtual network and subnets.
- network_security_group - used for creating new network security groups and rules.
- storage-account - used for creating new storage account or using an existing one to use for the boot diagnostics.

## Usage
Follow best practices for using CGNS modules on [the root page](https://registry.terraform.io/modules/CheckPointSW/cloudguard-network-security/azure/latest).

**Authentication:** choose your preferred login method to Azure before deploying:
1. **Using Service Principal** - set `client_id` and `client_secret`, as shown in the examples below.
2. **Using Azure CLI / Managed Identity / `ARM_*` environment variables** - run `az login`, then omit `client_id` and `client_secret` entirely.

### Example Deployments

<details>
<summary><b>IPv4 Only Deployment Example</b></summary>
<br>

```hcl
provider "azurerm" {
  features {}
}

module "example_module" {
  source  = "CheckPointSW/cloudguard-network-security/azure//modules/single-gateway"
  version = "~> 1.0"

  # Authentication with Service Principal
  client_secret                   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  client_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  tenant_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  subscription_id                 = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"

  # Basic Configurations Variables
  resource_group_name = "checkpoint-single-rg-terraform"
  single_gateway_name = "checkpoint-single-terraform"
  location            = "eastus"
  extended_zone       = "None"
  tags                = {}

  # Virtual Machine Instances Variables
  source_image_vhd_uri           = "noCustomUri"
  authentication_type            = "Password"
  admin_password                 = "xxxxxxxxxxxx"
  sic_key                        = "xxxxxxxxxxxx"
  serial_console_password_hash   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  maintenance_mode_password_hash = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  installation_type              = "gateway"
  vm_size                        = "Standard_D4ds_v5"
  disk_size                      = "200"
  os_version                     = "R82"
  vm_os_sku                      = "sg-byol"
  vm_os_offer                    = "check-point-cg-r82"
  allow_upload_download          = true
  admin_shell                    = "/etc/cli.sh"
  bootstrap_script               = "touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt"
  enable_custom_metrics          = true
  zone                           = ""

  # Management Variables
  management_GUI_client_network = "0.0.0.0/0"

  # Networking Variables
  vnet_name                       = "checkpoint-single-gw-vnet"
  frontend_subnet_name            = "Frontend"
  backend_subnet_name             = "Backend"
  address_space                   = "10.0.0.0/16"
  subnet_prefixes                 = ["10.0.1.0/24", "10.0.2.0/24"]
  nsg_id                          = ""
  storage_account_deployment_mode = "New"
  os_disk_type                    = "StandardSSD_LRS"
  add_storage_account_ip_rules    = false
  storage_account_additional_ips  = []
}
```

</details>

<details>
<summary><b>IPv6 Dual-Stack Deployment Example</b></summary>
<br>

```hcl
provider "azurerm" {
  features {}
}

module "example_module" {
  source  = "CheckPointSW/cloudguard-network-security/azure//modules/single-gateway"
  version = "~> 1.0"

  # Authentication with Service Principal
  client_secret                   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  client_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  tenant_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  subscription_id                 = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"

  # Basic Configurations Variables
  resource_group_name = "checkpoint-single-rg-terraform"
  single_gateway_name = "checkpoint-single-terraform"
  location            = "eastus"
  extended_zone       = "None"
  tags                = {}

  # Virtual Machine Instances Variables
  source_image_vhd_uri           = "noCustomUri"
  authentication_type            = "Password"
  admin_password                 = "xxxxxxxxxxxx"
  sic_key                        = "xxxxxxxxxxxx"
  serial_console_password_hash   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  maintenance_mode_password_hash = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  installation_type              = "gateway"
  vm_size                        = "Standard_D4ds_v5"
  disk_size                      = "200"
  os_version                     = "R82"
  vm_os_sku                      = "sg-byol"
  vm_os_offer                    = "check-point-cg-r82"
  allow_upload_download          = true
  admin_shell                    = "/etc/cli.sh"
  bootstrap_script               = "touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt"
  enable_custom_metrics          = true
  zone                           = ""

  # Management Variables
  management_GUI_client_network = "0.0.0.0/0"

  # Networking Variables - IPv4
  vnet_name                       = "checkpoint-single-gw-vnet"
  frontend_subnet_name            = "Frontend"
  backend_subnet_name             = "Backend"
  address_space                   = "10.0.0.0/16"
  subnet_prefixes                 = ["10.0.0.0/24", "10.0.1.0/24"]

  # IPv6 Dual-Stack Configuration
  enable_ipv6              = true
  vnet_ipv6_address_space  = "ace:cab:deca::/48"
  subnet_ipv6_prefixes     = ["ace:cab:deca:deed::/64", "ace:cab:deca:deee::/64"]

  nsg_id                          = ""
  storage_account_deployment_mode = "New"
  os_disk_type                    = "StandardSSD_LRS"
  add_storage_account_ip_rules    = false
  storage_account_additional_ips  = []
}
```

</details>

## Extended Zone Support
This module supports Azure Extended Zones through the `extended_zone` variable.

- Supported values: `None`, `losangeles`, `perth`.
- Region mapping:
  - `losangeles` requires `location = "westus"`
  - `perth` requires `location = "australiaeast"`
- When `extended_zone` is not `None`:
  - `zone` must be empty (`""`)
  - `enable_ipv6` must be `false` (IPv6 is not supported)
  - `os_disk_type` must be an SSD type (`"Premium_LRS"` or `"StandardSSD_LRS"`)
  - Boot diagnostics storage account deployment mode is forced to `None` internally

Extended zone example:
```hcl
location             = "westus"
extended_zone        = "losangeles"
zone                 = ""
os_disk_type         = "StandardSSD_LRS"
```

## IPv6 Dual-Stack Support
This module supports IPv6 dual-stack networking alongside the default IPv4 configuration. When enabled, the deployment automatically creates additional IPv6 resources including a Standard Load Balancer with IPv6 public IP.

> **Note:** For required configuration to enable IPv6 support on Check Point appliances, see [sk170760](https://support.checkpoint.com/results/sk/sk170760).

**To enable IPv6 dual-stack:**
1. Set `enable_ipv6 = true` in your module configuration
2. Configure the IPv6 address space for your Virtual Network:
   ```hcl
   vnet_ipv6_address_space = "ace:cab:deca::/48"
   ```
3. Configure IPv6 subnet prefixes (one /64 prefix per subnet):
   ```hcl
   subnet_ipv6_prefixes = ["ace:cab:deca:deed::/64", "ace:cab:deca:deee::/64"]
   ```
4. Configure Network Security Group rules to allow IPv6 traffic using the `security_rules` variable:
   ```hcl
   security_rules = [
     {
       name                       = "AllowHTTPv6"
       priority                   = "110"
       direction                  = "Inbound"
       access                     = "Allow"
       protocol                   = "Tcp"
       source_port_ranges         = "*"
       destination_port_ranges    = "80"
       source_address_prefix      = "::/0"
       destination_address_prefix = "::/0"
       description                = "Allow HTTP IPv6"
     }
   ]
   ```
**IPv6 Requirements:**
- **Subnet IPv6 Prefixes**: Must be exactly `/64` prefixes within the VNet address space
  - Frontend subnet: First `/64` prefix (e.g., `ace:cab:deca:deed::/64`)
  - Backend subnet: Second `/64` prefix (e.g., `ace:cab:deca:deee::/64`)
- **Standard Load Balancer**: Required for IPv6 traffic management (automatically created with Standard SKU public IP)
- **Route Tables**: IPv6 routes must use `next_hop_type = "None"` to enforce all traffic through the Load Balancer

**Important Notes:**
- Gateway VM receives private IPv6 addresses only; public IPv6 is assigned to the Load Balancer
- All IPv6 internet traffic flows through the Load Balancer (inbound and outbound)
- IPv6 health probe uses TCP port 8117
## Conditional creation
### Virtual Network:
You can specify whether you want to create a new Virtual Network or use an existing one:
- To create a new Virtual Network:
  ```
  address_space = "10.0.0.0/16"
  ```
- To use an existing Virtual Network:
  ```
  address_space = ""
  existing_vnet_resource_group = "EXISTING VIRTUAL NETWORK RESOURCE GROUP NAME"
  ```
  
  When using an existing Virtual Network:
  - The `frontend_subnet_name` and `backend_subnet_name` variables specify the names of the existing subnets to use.
  - The `subnet_prefixes` variable can be set but will be ignored when using an existing vnet. It is only used when creating a new vnet.

### Private IP Assignment:
The module supports two ways to set the gateway private IPv4 addresses for `eth0` and `eth1`.

- Host-based assignment:
  - `frontend_private_ip_host`
  - `backend_private_ip_host`
- Explicit IP assignment:
  - `frontend_private_ip`
  - `backend_private_ip`

Resolution order is:
- If `frontend_private_ip` or `backend_private_ip` is set, that explicit IP is used.
- Otherwise the module derives the IP from the relevant subnet prefix and the matching `*_private_ip_host` value.
- If neither is overridden, the defaults are used.

Host-based example:
```hcl
subnet_prefixes            = ["10.0.1.0/24", "10.0.2.0/24"]
frontend_private_ip_host   = 25
backend_private_ip_host    = 24
```

This produces:
- `eth0 = 10.0.1.25`
- `eth1 = 10.0.2.24`

Explicit IP example:
```hcl
frontend_private_ip = "10.0.1.25"
backend_private_ip  = "10.0.2.24"
```

These options work for both new and existing VNets. When using explicit IPs, make sure they belong to the selected frontend and backend subnet ranges and do not overlap with other resources already deployed in those subnets.

**IPv6 with Existing VNet:**
When using an existing VNet with IPv6 enabled (`enable_ipv6 = true`):
- The `vnet_ipv6_address_space` variable can be set but will be ignored when using an existing vnet. It is only used when creating a new vnet.
- The `subnet_ipv6_prefixes` variable can be set but will be ignored when using an existing vnet. It is only used when creating a new vnet.
- The module automatically detects all IPv6 network configuration from Azure when using an existing vnet.

### Cloud Metrics:
To enable CloudGuard metrics in order to send statuses and statistics collected from the gateway instance to the Azure Monitor service:
```
enable_custom_metrics = true
```

### Boot Diagnostics:
You can configure boot diagnostics by selecting the desired storage account deployment mode or disabling boot diagnostics entirely. The available options for `storage_account_deployment_mode` are:
- `New` Creates a new storage account to be used for boot diagnostics.<br/>
Usage: `storage_account_deployment_mode = "New"`
- `Existing` Uses an existing storage account for boot diagnostics.<br/>
Usages:
  ```
  storage_account_deployment_mode                  = "Existing"
  existing_storage_account_name                    = "EXISTING_STORAGE_ACCOUNT_NAME"
  existing_storage_account_resource_group_name     = "EXISTING_STORAGE_ACCOUNT_RESOURCE_GROUP_NAME"
  ```
- `Managed`: Uses a managed (automatically created) storage account for boot diagnostics.<br/>
Usage: `storage_account_deployment_mode = "Managed"`
- `None`: Disables boot diagnostics.<br/>
Usage: `storage_account_deployment_mode = "None"`<br/>

## Module's variables:
| Name | Description | Type | Allowed values | Default | Required |
| ---- | ----------- | ---- | -------------- | ------- | -------- |
| **client_secret** | The client secret value of the Service Principal used to deploy the solution. Optional - omit to authenticate via Azure CLI, Managed Identity, or ARM_* environment variables. | string | N/A | null | No |
| **client_id** | The client ID of the Service Principal used to deploy the solution. Optional - omit to authenticate via Azure CLI, Managed Identity, or ARM_* environment variables. | string | N/A | null | No |
| **tenant_id** | The tenant ID of the Service Principal used to deploy the solution | string | N/A | N/A | Yes |
| **subscription_id** | The subscription ID is used to pay for Azure cloud services | string | N/A | N/A | Yes |
| **resource_group_name** | The name of the resource group that will contain the contents of the deployment. | string | Resource group names only allow alphanumeric characters, periods, underscores, hyphens and parenthesis and cannot end in a period. | N/A | Yes |
| **single_gateway_name** | The name of the Check Point single GW Object. | string | 1-64 characters; alphanumerics and hyphens only; must not start or end with a hyphen. | N/A | Yes |
| **location** | The region where the resources will be deployed at. | string | The full list of Azure regions can be found at https://azure.microsoft.com/regions. | N/A | Yes |
| **extended_zone** | Deploy in Azure Extended Zone for ultra-low latency edge computing. Use 'losangeles', 'perth', or 'None' for standard regions. | string | "None";<br />"losangeles";<br />"perth"; | "None" | No |
| **tags** | Tags can be associated either globally across all resources or scoped to specific resource types. For example, a global tag can be defined as: {"all": {"example": "example"}}.<br/>Supported resource types for tag assignment include:<br>`all` (Applies tags universally to all resource instances)<br/>`resource-group`<br/>`virtual-network`<br/>`network-security-group`<br/>`network-interface`<br/>`public-ip`<br/>`route-table`<br/>`storage-account`<br/>`virtual-machine`<br/>`custom-image`<br/>**Important:** When identical tag keys are defined both globally under `all` and within a specific resource scope, the tag value specified under `all` overrides the resource-specific tag. | map(map(string)) | N/A | {} | No |
| **source_image_vhd_uri** | The URI of the blob containing the development image. Please use noCustomUri if you want to use marketplace images. VM sizes of the v6/v7 series are NVMe-only and are not supported with a custom VHD; use a marketplace image for them. | string | N/A | "noCustomUri" | No |
| **admin_username** | Administrator username of deployed VM. Due to Azure limitations 'notused' name can be used. | string | N/A | "notused" | No |
| **authentication_type** | Specifies whether a password authentication or SSH Public Key authentication should be used. | string | "Password";<br />"SSH Public Key"; | N/A | Yes |
| **admin_password** | (Optional) Administrator password of the deployed VM. Required when authentication_type is 'Password'. | string | Password must have 3 of the following: 1 lower case character, 1 upper case character, 1 number, and 1 special character. | "" | No |
| **admin_SSH_key** | The SSH public key for SSH connections to the instance. Used when the authentication_type is 'SSH Public Key'. | string | N/A | "" | No |
| **sic_key** | The Secure Internal Communication one-time secret used to set up trust between the gateway object and the management server | string | Only alphanumeric characters are allowed, and the value must be 12-30 characters long. | N/A | Yes |
| **serial_console_password_hash** | (Optional) Password hash for serial console connection. Relevant when using SSH Public Key authentication. | string | N/A | "" | No |
| **maintenance_mode_password_hash** | (Optional) Maintenance mode password hash, relevant only for R81.20 and higher versions. | string | N/A | "" | No |
| **installation_type** | Enables selecting installation type (gateway/standalone). | string | gateway;<br />standalone; | "gateway" | No |
| **vm_size** | Specifies the size of Virtual Machine. | string | A list of valid VM sizes (e.g., "Standard_D4ds_v5", "Standard_D8ds_v5", etc). | N/A | Yes |
| **disk_size** | Storage data disk size (GB). | string | A number in the range 100 - 3995 (GB). | "200" | No |
| **os_version** | GAIA OS version. | string | "R8110";<br />"R8120";<br />"R82";<br />"R8210";<br />"R8220"; | N/A | Yes |
| **vm_os_sku** | A SKU of the image to be deployed. | string | "sg-byol" - BYOL license;<br />"sg-ngtp" - NGTP PAYG license;<br />"sg-ngtx" - NGTX PAYG license; | N/A | Yes |
| **vm_os_offer** | The name of the image offer to be deployed. | string | "check-point-cg-r8110";<br />"check-point-cg-r8120";<br />"check-point-cg-r82";<br />"check-point-cg-r8210";<br />"check-point-cg-r8220"; | N/A | Yes |
| **hyper_v_generation** | The Hyper-V generation of the virtual machine. Set to 'V2' to deploy a Generation 2 VM, or 'V1' for Generation 1. 'V2' is supported on Gaia version R82.10 or later. VM sizes of the v6/v7 series require 'V2'. | string | "V1";<br />"V2"; | "V1" | No |
| **allow_upload_download**| Automatically download Blade Contracts and other important data. Improve product experience by sending data to Check Point. | boolean | true;<br />false; | N/A | Yes |
| **admin_shell** | Enables selecting different admin shells. | string | /etc/cli.sh;<br />/bin/bash;<br />/bin/csh;<br />/bin/tcsh; | "/etc/cli.sh" | No |
| **bootstrap_script** | An optional script to run on the initial boot. | string | Bootstrap script example:<br />"touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt" | "" | No |
| **is_blink** | Define if blink image is used for deployment. | boolean | true;<br />false; | true | No |
| **enable_custom_metrics**| Indicates whether CloudGuard Metrics will be used for gateway monitoring. | boolean | true;<br />false; | true | No |
| **zone** | Optional parameter, specifies the Availability Zone the solution should be deployed in. | string | "1" | "" | No |
| **management_GUI_client_network** | Allowed GUI clients - GUI clients network CIDR. Use "0.0.0.0/0" to allow access from any IPv4 address. Used by the embedded management server when deploying as standalone; ignored for pure gateway deployments. | string | A valid IPv4 CIDR | "0.0.0.0/0" | No |
| **vnet_name** | The name of virtual network that will be created. | string | The name must begin with a letter or number, end with a letter, number or underscore, and may contain only letters, numbers, underscores, periods, or hyphens. | N/A | Yes |
| **existing_vnet_resource_group** | The name of the resource group where the Virtual Network is located. Required when using an existing Virtual Network. | string | N/A | "" | No |
| **frontend_subnet_name** | The Virtual Network subnet name for the frontend interface. | string | N/A | N/A | Yes |
| **backend_subnet_name** | The Virtual Network subnet name for the backend interface. | string | N/A | N/A | Yes |
| **address_space** | The address prefixes of the virtual network. | string | Valid CIDR block | "10.0.0.0/16" | No |
| **subnet_prefixes** | Address prefix to be used for network subnets. | list(string) | The subnets need to be contained within the address space for this virtual network (defined by the address_space variable).<br />**Important:** Index [0] is used for the **frontend subnet**, index [1] is used for the **backend subnet**. | ["10.0.0.0/24", "10.0.1.0/24"] | No |
| **frontend_private_ip_host** | Optional host number used to derive the frontend `eth0` private IPv4 address from the frontend subnet prefix when `frontend_private_ip` is not set. | number | N/A | 4 | No |
| **backend_private_ip_host** | Optional host number used to derive the backend `eth1` private IPv4 address from the backend subnet prefix when `backend_private_ip` is not set. | number | N/A | 4 | No |
| **frontend_private_ip** | Optional explicit private IPv4 address for `eth0`. If set, it overrides `frontend_private_ip_host`. | string | N/A | "" | No |
| **backend_private_ip** | Optional explicit private IPv4 address for `eth1`. If set, it overrides `backend_private_ip_host`. | string | N/A | "" | No |
| **enable_ipv6** | Enable IPv6 dual-stack networking. When enabled, creates additional IPv6 resources including Standard Load Balancer, IPv6 public IP, and dual-stack network interfaces. | bool | true;<br/>false; | false | No |
| **vnet_ipv6_address_space** | The IPv6 address space for the virtual network. Required when enable_ipv6 is true. | string | Valid IPv6 CIDR block | "ace:cab:deca::/48" | No |
| **subnet_ipv6_prefixes** | IPv6 address prefixes to be used for network subnets. Required when enable_ipv6 is true. Must contain one /64 prefix for each subnet. | list(string) | List of valid IPv6 CIDR blocks (must be /64 prefixes within the VNet IPv6 address space)<br />**Important:** Index [0] is used for the **frontend subnet**, index [1] is used for the **backend subnet**. | ["ace:cab:deca:deed::/64", "ace:cab:deca:deee::/64"] | No |
| **nsg_id** | Optional ID for a Network Security Group that already exists in Azure. If not provided, a default NSG will be created. | string | Existing NSG resource ID | "" | No |
| **storage_account_deployment_mode** | Choose the boot diagnostics storage account type. | string | New;<br/> Existing;<br/> Managed;<br/> None; | "New" | No |
| **os_disk_type** | Type of the VM OS managed disk. Premium_LRS = Premium SSD, StandardSSD_LRS = Standard SSD. Defaults to Standard SSD (StandardSSD_LRS). | string | "Premium_LRS";<br/>"StandardSSD_LRS"; | "StandardSSD_LRS" | No |
| **add_storage_account_ip_rules** | Add Storage Account IP rules that allow access to the Serial Console only for IPs based on their geographic location.<br/> Relevant only if `storage_account_deployment_mode = "New"`. | boolean | true;<br />false; | false | No |
| **storage_account_additional_ips** | IPs/CIDRs that are allowed access to the Storage Account.<br/> Relevant only if `storage_account_deployment_mode = "New"`. | list(string) | A list of valid IPs and CIDRs | [] | No |
| **existing_storage_account_name** | The existing storage account name.<br/> Relevant only if `storage_account_deployment_mode = "Existing"`. | string | N/A | "" | No |
| **existing_storage_account_resource_group_name** | The existing storage account resource group name.<br/> Relevant only if `storage_account_deployment_mode = "Existing"`. | string | N/A | "" | No |
| **sku** | SKU | string | N/A | "Standard" | No |
| **security_rules** | Security  rules for the Network Security. | list(any) | A security rule composed of: {name, priority, direction, access, protocol, source_port_ranges, destination_port_ranges, source_address_prefix, destination_address_prefix, description} | Allow all inbound traffic. | No |

## Outputs

This module provides outputs for the gateway, its IP addresses, and networking resources.

### Adding Outputs to Your Configuration

Module outputs are available as `module.<MODULE_NAME>.<OUTPUT_NAME>`. To expose them from your root configuration (so `terraform output` shows them), add output blocks **after** the module call.

To see detailed output, define individual outputs for the specific values you need. Reference the [Available Outputs](#available-outputs) table below to see all available outputs.

**Example:**

```hcl
output "public_ip_address" {
  value       = module.example_module.public_ip_address
  description = "The IPv4 public IP address of the gateway."
}

output "frontend_private_ip_address" {
  value       = module.example_module.frontend_private_ip_address
  description = "The primary private IPv4 address of the gateway's frontend interface."
}
```
> **Note:** This module does not mark any outputs as `sensitive`. Before exposing an output in CI logs or shared tooling, review it and add `sensitive = true` to your root output if needed.

### Viewing Outputs

After `terraform apply`, outputs are displayed automatically. View them anytime using:

```bash
terraform output                    # View all outputs
terraform output public_ip_address  # View specific output
terraform output -json              # View in JSON format
```

### Available Outputs

| Category | Output Name | Description |
|----------|-------------|-------------|
| **Resource Group** | `resource_group_name` | The name of the Resource Group. |
|  | `resource_group_id` | The ID of the Resource Group. |
|  | `resource_group_location` | The location of the Resource Group. |
| **Networking** | `vnet_name` | The name of the virtual network used by the gateway. |
|  | `subnet_ids` | The IDs of the subnets used by the gateway [frontend, backend]. |
|  | `nsg_id` | The ID of the Network Security Group associated with the gateway. |
|  | `frontend_nic_id` | The ID of the frontend (eth0) network interface. |
|  | `backend_nic_id` | The ID of the backend (eth1) network interface. |
| **IP Addresses** | `public_ip_address` | The IPv4 public IP address of the gateway. |
|  | `public_ip_dns_name` | The fully qualified domain name (FQDN) of the gateway's public IP. |
|  | `public_ipv6_address` | The IPv6 public IP address of the gateway. Null when IPv6 is disabled. |
|  | `frontend_private_ip_address` | The primary private IPv4 address of the gateway's frontend interface. |
|  | `backend_private_ip_address` | The primary private IPv4 address of the gateway's backend interface. |
| **Compute** | `vm_id` | The ID of the gateway virtual machine (zonal or extended-zone). |
|  | `vm_name` | The name of the gateway virtual machine. |
| **Load Balancers** | `ipv6_lb_id` | The ID of the IPv6 load balancer. Null when IPv6 is disabled. |
