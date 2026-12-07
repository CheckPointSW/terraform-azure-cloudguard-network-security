# Check Point CloudGuard Management Module
This Terraform module deploys Check Point CloudGuard Network Security Management solution in Azure.
As part of the deployment the following resources can optionally be created (you can also choose to deploy with an existing Virtual Network):
- Resource group
- Virtual network (optional — can use an existing one)
- Network security group (optional — can use an existing one)
- Virtual Machine
- System assigned identity
- Storage account (optional — "New", "Existing", "Managed" or "None")

This solution uses the following submodules:
- common - used for creating a resource group and defining common variables.
- vnet - used for creating new virtual network and subnets or using an existing virtual network.
- network-security-group - used for creating new network security groups and rules or using an existing network security group.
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
  source  = "CheckPointSW/cloudguard-network-security/azure//modules/management"
  version = "~> 1.0"

  # Authentication with Service Principal
  client_secret                   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  client_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  tenant_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  subscription_id                 = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"

  # Basic Configurations Variables
  resource_group_name = "checkpoint-mgmt-terraform"
  mgmt_name           = "checkpoint-mgmt-terraform"
  location            = "eastus"
  tags                = {}

  # Virtual Machine Instances Variables
  source_image_vhd_uri           = "noCustomUri"
  authentication_type            = "Password"
  admin_password                 = "xxxxxxxxxxxx"
  serial_console_password_hash   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  maintenance_mode_password_hash = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  vm_size                        = "Standard_D4ds_v5"
  disk_size                      = "200"
  os_version                     = "R82"
  vm_os_sku                      = "mgmt-byol"
  vm_os_offer                    = "check-point-cg-r82"
  allow_upload_download          = true
  admin_shell                    = "/etc/cli.sh"
  bootstrap_script               = "touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt"
  zone                           = ""

  # Networking Variables
  vnet_name                       = "checkpoint-mgmt-vnet"
  subnet_name                     = "checkpoint-mgmt-vnet-subnet"
  address_space                   = "10.0.0.0/16"
  subnet_prefix                   = "10.0.0.0/24"
  management_GUI_client_network   = "0.0.0.0/0"
  mgmt_enable_api                 = "disable"
  nsg_id                          = ""
  storage_account_deployment_mode = "New"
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
  source  = "CheckPointSW/cloudguard-network-security/azure//modules/management"
  version = "~> 1.0"

  # Authentication with Service Principal
  client_secret                   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  client_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  tenant_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  subscription_id                 = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"

  # Basic Configurations Variables
  resource_group_name = "checkpoint-mgmt-terraform"
  mgmt_name           = "checkpoint-mgmt-terraform"
  location            = "eastus"
  tags                = {}

  # Virtual Machine Instances Variables
  source_image_vhd_uri           = "noCustomUri"
  authentication_type            = "Password"
  admin_password                 = "xxxxxxxxxxxx"
  serial_console_password_hash   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  maintenance_mode_password_hash = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  vm_size                        = "Standard_D4ds_v5"
  disk_size                      = "200"
  os_version                     = "R82"
  vm_os_sku                      = "mgmt-byol"
  vm_os_offer                    = "check-point-cg-r82"
  allow_upload_download          = true
  admin_shell                    = "/etc/cli.sh"
  bootstrap_script               = "touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt"
  zone                           = ""

  # Networking Variables - IPv4
  vnet_name                     = "checkpoint-mgmt-vnet"
  subnet_name                   = "checkpoint-mgmt-subnet"
  address_space                 = "10.0.0.0/16"
  subnet_prefix                 = "10.0.0.0/24"
  management_GUI_client_network = "0.0.0.0/0"
  
  # IPv6 Dual-Stack Configuration
  enable_ipv6                        = true
  vnet_ipv6_address_space            = "ace:cab:deca::/48"
  subnet_ipv6_prefix                 = "ace:cab:deca:deed::/64"
  management_GUI_client_network_ipv6 = "::/0"   # Allow access from any IPv6 address (use "" to deny all IPv6 addresses)
  
  mgmt_enable_api                 = "disable"
  nsg_id                          = ""
  storage_account_deployment_mode = "New"
  add_storage_account_ip_rules    = false
  storage_account_additional_ips  = []
}
```

</details>

## IPv6 Dual-Stack Support
This module supports IPv6 dual-stack networking alongside the default IPv4 configuration. When enabled, the management server is accessible via both IPv4 and IPv6 public IPs.

> **Note:** For required configuration to enable IPv6 support on Check Point appliances, see [sk170760](https://support.checkpoint.com/results/sk/sk170760).

**To enable IPv6 dual-stack:**
1. Set `enable_ipv6 = true` in your module configuration
2. Configure the IPv6 address space for your Virtual Network:
   ```hcl
   vnet_ipv6_address_space = "ace:cab:deca::/48"
   ```
3. Configure the IPv6 subnet prefix (must be a /64 prefix):
   ```hcl
   subnet_ipv6_prefix = "ace:cab:deca:deed::/64"
   ```
4. Optionally, configure allowed IPv6 clients for management access:
   ```hcl
   management_GUI_client_network_ipv6 = "::/0"  # Allow all IPv6, or specify a specific IPv6 CIDR
   # management_GUI_client_network_ipv6 = ""    # Set to empty string to deny all IPv6-specific NSG rules
   ```

**IPv6 Requirements:**
- **Subnet IPv6 Prefix**: Must be exactly a `/64` prefix within the VNet address space (e.g., `ace:cab:deca:deed::/64`)

**Important Notes:**
- Management server receives both IPv4 and IPv6 public IPs for direct access
- IPv6 NSG rules mirror the IPv4 rules (SSH, GAiA portal on port 443, SmartConsole on ports 18190 and 19009)

## Conditional creation
### Virtual Network:
You can specify whether you want to create a new Virtual Network or use an existing one:
- **To create a new Virtual Network:**
  ```
  address_space = "10.0.0.0/16"
  subnet_prefix = "10.0.0.0/24"
  ```
- **To use an existing Virtual Network:**
  ```
  address_space = ""
  existing_vnet_resource_group = "EXISTING VIRTUAL NETWORK RESOURCE GROUP NAME"
  ```
  
  When using an existing Virtual Network:
  - The `subnet_name` variable specifies the name of the existing subnet to use.
  - The `subnet_prefix` variable can be set but will be ignored when using an existing vnet. It is only used when creating a new vnet.

**IPv6 with Existing VNet:**
When using an existing VNet with IPv6 enabled (`enable_ipv6 = true`):
- The `vnet_ipv6_address_space` variable can be set but will be ignored when using an existing vnet. It is only used when creating a new vnet.
- The `subnet_ipv6_prefix` variable can be set but will be ignored when using an existing vnet. It is only used when creating a new vnet.
- The module automatically detects all IPv6 network configuration from Azure when using an existing vnet.

### Availability types deployment:
To deploy the Management Server in a specific Availability Zone (in regions that support them), set `zone` to one of `"1"`, `"2"`, or `"3"`:
```
zone = "1"
```
```
zone = "2"
```
If the zone preference is not important, or the selected region does not support Availability Zones, leave the parameter as an empty string or omit it entirely:
```
zone = ""
```

### Boot Diagnostics:
You can configure boot diagnostics by selecting the desired storage account deployment mode or disabling boot diagnostics entirely. The available options for `storage_account_deployment_mode` are:
- `New` Creates a new storage account to be used for boot diagnostics.<br/>
Usage: `storage_account_deployment_mode = "New"`
- `Existing` Uses an existing storage account for boot diagnostics.<br/>
Usages:
  ```
  storage_account_deployment_mode              = "Existing"
  existing_storage_account_name                = "EXISTING_STORAGE_ACCOUNT_NAME"
  existing_storage_account_resource_group_name = "EXISTING_STORAGE_ACCOUNT_RESOURCE_GROUP_NAME"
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
| **resource_group_name** | The name of the resource group that will contain the contents of the deployment. | string | Resource group names only allow alphanumeric characters, periods, underscores, hyphens, and parenthesis and cannot end in a period. | N/A | Yes |
| **mgmt_name** | Management name. | string | 1-64 characters; alphanumerics and hyphens only; must not start or end with a hyphen. | N/A | Yes |
| **location** | The region where the resources will be deployed. | string | The full list of Azure regions can be found at https://azure.microsoft.com/regions. | N/A | Yes |
| **tags** | Tags can be associated either globally across all resources or scoped to specific resource types. For example, a global tag can be defined as: {"all": {"example": "example"}}.<br/>Supported resource types for tag assignment include:<br>`all` (Applies tags universally to all resource instances)<br/>`resource-group`<br/>`virtual-network`<br/>`network-security-group`<br/>`network-interface`<br/>`public-ip`<br/>`route-table`<br/>`storage-account`<br/>`virtual-machine`<br/>`custom-image`<br/>**Important:** When identical tag keys are defined both globally under `all` and within a specific resource scope, the tag value specified under `all` overrides the resource-specific tag. | map(map(string)) | N/A | {} | No |
| **source_image_vhd_uri** | The URI of the blob containing the development image. Please use `noCustomUri` if you want to use marketplace images. VM sizes of the v6/v7 series are NVMe-only and are not supported with a custom VHD; use a marketplace image for them. | string | N/A | "noCustomUri" | No |
| **hyper_v_generation** | The Hyper-V generation of the virtual machine. Set to 'V2' to deploy a Generation 2 VM, or 'V1' for Generation 1. 'V2' is supported on Gaia version R82.10 or later. VM sizes of the v6/v7 series require 'V2'. | string | "V1";<br />"V2"; | "V1" | No |
| **admin_username** | Administrator username of the deployed VM. Accepted for backward compatibility; the value passed here is ignored and the username used internally is the one set by the shared common module. | string | N/A | "notused" | No |
| **authentication_type** | Specifies whether a password authentication or SSH Public Key authentication should be used. | string | "Password";<br />"SSH Public Key"; | N/A | Yes |
| **admin_password** | (Optional) Administrator password of the deployed VM. Required when authentication_type is 'Password'. | string | Password must have 3 of the following: 1 lower case character, 1 upper case character, 1 number, and 1 special character. | "" | No |
| **admin_SSH_key** | The SSH public key for SSH connections to the instance. Used when the authentication_type is 'SSH Public Key'. | string | N/A | "" | No |
| **serial_console_password_hash** | (Optional) Password hash for serial console connection. Relevant when using SSH Public Key authentication. | string | N/A | "" | No |
| **maintenance_mode_password_hash** | (Optional) Maintenance mode password hash, relevant only for R81.20 and higher versions. | string | N/A | "" | No |
| **vm_size** | Specifies the size of the Virtual Machine. | string | One of the supported Azure VM sizes (e.g. "Standard_D4ds_v5", "Standard_D8ds_v5"). | N/A | Yes |
| **disk_size** | Storage data disk size (GB). | string | A number in the range 100 - 3995 (GB). | "200" | No |
| **os_version** | GAIA OS version. | string | "R8110";<br />"R8120";<br />"R82";<br />"R8210";<br />"R8220"; | "R82" | No |
| **vm_os_sku** | A SKU of the image to be deployed. | string | "mgmt-byol" - BYOL license;<br />"mgmt-25" - PAYG. | N/A | Yes |
| **vm_os_offer** | The name of the image offer to be deployed. | string | "check-point-cg-r8110";<br />"check-point-cg-r8120";<br />"check-point-cg-r82";<br />"check-point-cg-r8210";<br />"check-point-cg-r8220". | N/A | Yes |
| **allow_upload_download** | Automatically download Blade Contracts and other important data. Improve product experience by sending data to Check Point. | boolean | true;<br />false; | N/A | Yes |
| **admin_shell** | Enables selecting different admin shells | string | /etc/cli.sh;<br />/bin/bash;<br />/bin/csh;<br />/bin/tcsh; | "/etc/cli.sh" | No |
| **bootstrap_script** | An optional script to run on the initial boot. | string | Bootstrap script example:<br />"touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt" | "" | No |
| **zone** | Optional parameter, specifies the Availability Zone the solution should be deployed in. Leave empty to deploy in regions that do not support Availability Zones, or when the zone preference is not important. | string | "1";<br />"2";<br />"3"; | "" | No |
| **vnet_name** | The name of the virtual network that will be created. | string | The name must begin with a letter or number, end with a letter, number, or underscore, and may contain only letters, numbers, underscores, periods, or hyphens. | N/A | Yes |
| **existing_vnet_resource_group** | The name of the resource group where the Virtual Network is located. Required when using an existing Virtual Network. | string | A valid Azure Resource Group name. | "" | No |
| **subnet_name** | The Virtual Network subnet name used for creating a new subnet with that name when create a new Virtual Network or used as the existing subnet name when using an existing Virtual Network. | string | N/A | N/A | Yes |
| **address_space** | The address space that is used by a Virtual Network. | string | A valid address in CIDR notation | "10.0.0.0/16" | No |
| **subnet_prefix** | Address prefix to be used for the network subnet. | string | A valid address in CIDR notation | "10.0.0.0/24" | No |
| **enable_ipv6** | Enable IPv6 dual-stack networking. When enabled, creates additional IPv6 resources including IPv6 public IP and dual-stack network interface. | bool | true;<br/>false; | false | No |
| **vnet_ipv6_address_space** | The IPv6 address space for the virtual network. Used when IPv6 is enabled and a new Virtual Network is created. Ignored when an existing Virtual Network is used (the IPv6 configuration is detected automatically). | string | Valid IPv6 CIDR block | "ace:cab:deca::/48" | No |
| **subnet_ipv6_prefix** | IPv6 address prefix to be used for the management subnet. Used when IPv6 is enabled and a new Virtual Network is created (must be a /64 prefix). Ignored when an existing Virtual Network is used. | string | Valid /64 IPv6 CIDR block within the VNet IPv6 address space | "ace:cab:deca:deed::/64" | No |
| **management_GUI_client_network** | Allowed GUI clients - GUI clients network CIDR. Use "0.0.0.0/0" to allow access from any IPv4 address. | string | Valid IPv4 CIDR block (e.g. "0.0.0.0/0" for any). | "0.0.0.0/0" | No |
| **management_GUI_client_network_ipv6** | Allowed GUI clients - GUI clients network IPv6 CIDR. Used when enable_ipv6 is true. Set to "" (empty string) to deny all IPv6-specific NSG rules. | string | Valid IPv6 CIDR block or "" to deny all IPv6 NSG rules | "::/0" | No |
| **mgmt_enable_api** | Enable API access to the management. | string | "all";<br />"management_only";<br />"gui_clients";<br />"disable"; | "disable" | No |
| **nsg_id** | Optional ID for a Network Security Group that already exists in Azure. If not provided, a default NSG will be created. | string | Existing NSG resource ID | "" | No |
| **storage_account_deployment_mode** | Choose the boot diagnostics storage account type. | string | New;<br/> Existing;<br/> Managed;<br/> None; | "New" | No |
| **add_storage_account_ip_rules** | Add Storage Account IP rules that allow access to the Serial Console only for IPs based on their geographic location. If false, then access will be allowed from all networks.<br/> Relevant only if `storage_account_deployment_mode = "New"`. | boolean | true;<br />false; | false | No |
| **storage_account_additional_ips**| IPs/CIDRs that are allowed access to the Storage Account.<br/> Relevant only if `storage_account_deployment_mode = "New"`. | list(string) | A list of valid IPs and CIDRs | [] | No |
| **existing_storage_account_name** | The existing storage account name.<br/> Relevant only if `storage_account_deployment_mode = "Existing"`. | string | N/A | "" | No |
| **existing_storage_account_resource_group_name** | The existing storage account resource group name.<br/> Relevant only if `storage_account_deployment_mode = "Existing"`. | string | N/A | "" | No |
| **sku** | The SKU used for the public IP address attached to the Management server. | string | "Basic";<br />"Standard"; | "Standard" | No |
| **security_rules** | Additional security rules for the Network Security Group. Merged on top of the module's built-in rules for management/gateway communication. | list(any) | A security rule composed of: {name, priority, direction, access, protocol, source_port_ranges, destination_port_ranges, source_address_prefix, destination_address_prefix, description} | [] | No |

## Outputs

This module provides outputs for the Management server, its IP addresses, and networking resources.

### Adding Outputs to Your Configuration

Module outputs are available as `module.<MODULE_NAME>.<OUTPUT_NAME>`. To expose them from your root configuration (so `terraform output` shows them), add output blocks **after** the module call.

To see detailed output, define individual outputs for the specific values you need. Reference the [Available Outputs](#available-outputs) table below to see all available outputs.

**Example:**

```hcl
output "public_ip_address" {
  value       = module.example_module.public_ip_address
  description = "The IPv4 public IP address of the Management server."
}

output "private_ip_address" {
  value       = module.example_module.private_ip_address
  description = "The primary private IPv4 address of the Management server."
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
| **Networking** | `vnet_name` | The name of the virtual network used by the Management server. |
|  | `subnet_ids` | The IDs of the subnets used by the Management server. |
|  | `nsg_id` | The ID of the Network Security Group associated with the Management server. |
|  | `nic_id` | The ID of the primary network interface attached to the Management server. |
| **IP Addresses** | `public_ip_address` | The IPv4 public IP address of the Management server. |
|  | `public_ip_dns_name` | The fully qualified domain name (FQDN) of the Management server's public IP. |
|  | `public_ipv6_address` | The IPv6 public IP address of the Management server. Null when IPv6 is disabled. |
|  | `private_ip_address` | The primary private IPv4 address of the Management server. |
| **Compute** | `vm_id` | The ID of the Management server virtual machine. |
|  | `vm_name` | The name of the Management server virtual machine. |
