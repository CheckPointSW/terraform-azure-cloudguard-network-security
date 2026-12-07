# Check Point CloudGuard MDS Module
This Terraform module deploys Check Point CloudGuard Network Security MDS solution in azure.
As part of the deployment the following resources are created:
- Resource group
- Virtual network
- Network security group
- Virtual Machine
- System assigned identity
- Storage account

This solution uses the following modules:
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
  source  = "CheckPointSW/cloudguard-network-security/azure//modules/mds"
  version = "~> 1.0"

  # Authentication with Service Principal
  client_secret                   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  client_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  tenant_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  subscription_id                 = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"

  # Basic Configurations Variables
  resource_group_name = "checkpoint-mds-rg-terraform"
  mds_name            = "checkpoint-mds-terraform"
  location            = "eastus"
  tags                = {}

  # Virtual Machine Instances Variables
  source_image_vhd_uri           = "noCustomUri"
  authentication_type            = "Password"
  admin_password                 = "xxxxxxxxxxxx"
  sic_key                        = "xxxxxxxxxxxx"
  serial_console_password_hash   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  maintenance_mode_password_hash = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  installation_type              = "mds-primary"
  primary                        = "true"
  secondary                      = "false"
  logserver                      = "false"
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
  vnet_name                       = "checkpoint-mds-vnet"
  subnet_name                     = "checkpoint-mds-vnet-subnet"
  address_space                   = "10.0.0.0/16"
  subnet_prefix                   = "10.0.0.0/24"
  management_GUI_client_network   = "0.0.0.0/0"
  mds_enable_api                  = "disable"
  nsg_id                          = ""
  storage_account_deployment_mode = "New"
  add_storage_account_ip_rules    = false
  storage_account_additional_ips  = []
}
```

</details>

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

### Availability types deployment:
To define the zone for MDS deployment in supported regions:
  ```
  zone = "3"
  ```
  Otherwise, to deploy the solution in regions not supporting Availability Zones:
  ```
  zone = ""
  ```

### Boot Diagnostics:
You can configure boot diagnostics by selecting the desired storage account deployment mode or disabling boot diagnostics entirely. The available options for `storage_account_deployment_mode` are:
- `New` Creates a new storage account to be used for boot diagnostics.<br/>
Usage: `storage_account_deployment_mode = "New"`
- `Exists` Uses an existing storage account for boot diagnostics.<br/>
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
|------|-------------|------|----------------|---------|----------|
| **client_secret** | The client secret value of the Service Principal used to deploy the solution. Optional - omit to authenticate via Azure CLI, Managed Identity, or ARM_* environment variables. | string | N/A | null | No |
| **client_id** | The client ID of the Service Principal used to deploy the solution. Optional - omit to authenticate via Azure CLI, Managed Identity, or ARM_* environment variables. | string | N/A | null | No |
| **tenant_id** | The tenant ID of the Service Principal used to deploy the solution | string | N/A | N/A | Yes |
| **subscription_id** | The subscription ID is used to pay for Azure cloud services | string | N/A | N/A | Yes |
| **resource_group_name** | The name of the resource group that will contain the contents of the deployment. | string | Resource group names only allow alphanumeric characters, periods, underscores, hyphens and parenthesis and cannot end in a period. | N/A | Yes |
| **mds_name** | MDS name. | string | 1-64 characters; alphanumerics and hyphens only; must not start or end with a hyphen. | N/A | Yes |
| **location** | The region where the resources will be deployed at. | string | The full list of Azure regions can be found at https://azure.microsoft.com/regions. | N/A | Yes |
| **tags** | Tags can be associated either globally across all resources or scoped to specific resource types. For example, a global tag can be defined as: {"all": {"example": "example"}}.<br/>Supported resource types for tag assignment include:<br>`all` (Applies tags universally to all resource instances)<br/>`resource-group`<br/>`virtual-network`<br/>`network-security-group`<br/>`network-interface`<br/>`public-ip`<br/>`route-table`<br/>`storage-account`<br/>`virtual-machine`<br/>`custom-image`<br/>**Important:** When identical tag keys are defined both globally under `all` and within a specific resource scope, the tag value specified under `all` overrides the resource-specific tag. | map(map(string)) | N/A | {} | No |
| **source_image_vhd_uri** | The URI of the blob containing the development image. Please use noCustomUri if you want to use marketplace images. VM sizes of the v6/v7 series are NVMe-only and are not supported with a custom VHD; use a marketplace image for them. | string | N/A | "noCustomUri" | No |
| **hyper_v_generation** | The Hyper-V generation of the virtual machine. Set to 'V2' to deploy a Generation 2 VM, or 'V1' for Generation 1. 'V2' is supported on Gaia version R82.10 or later. VM sizes of the v6/v7 series require 'V2'. | string | "V1";<br/>"V2". | "V1" | No |
| **authentication_type** | Specifies whether a password authentication or SSH Public Key authentication should be used. | string | "Password";<br/>"SSH Public Key". | N/A | Yes |
| **admin_password** | (Optional) Administrator password of the deployed VM. Required when authentication_type is 'Password'. | string | Password must have 3 of the following: 1 lower case character, 1 upper case character, 1 number, and 1 special character. | "" | No |
| **admin_SSH_key** | The SSH public key for SSH connections to the instance.<br/>Used when the authentication_type is 'SSH Public Key'. | string | N/A | "" | No |
| **sic_key** | Set the Secure Internal Communication one time secret used to set up trust between the primary and secondary servers. SIC key must be provided if installing a secondary Multi-Domain Server or a Multi-Domain Log Server. | string | Only alphanumeric characters are allowed, and the value must be 12-30 characters long. | N/A | Yes |
| **serial_console_password_hash** | (Optional) Password hash for serial console connection. Relevant when using SSH Public Key authentication. | string | N/A | "" | No |
| **maintenance_mode_password_hash** | (Optional) Maintenance mode password hash, relevant only for R81.20 and higher versions. | string | N/A | "" | No |
| **installation_type** | Enables to select installation type- gateway/standalone | string | mds-primary;<br/>mds-secondary;<br/>mds-logserver. | "mds-primary" | No |
| **vm_size** | Specifies the size of Virtual Machine. | string | A list of valid VM sizes (e.g., "Standard_D4ds_v5", "Standard_D8ds_v5", etc). | N/A | Yes |
| **disk_size** | Storage data disk size size (GB). | string | A number in the range 100 - 3995 (GB). | "200" | No |
| **os_version** | GAIA OS version. | string | "R8110";<br/>"R8120";<br/>"R82";<br/>"R8210";<br/>"R8220". | N/A | Yes |
| **vm_os_sku** | A sku of the image to be deployed. | string | "mgmt-byol" - BYOL license;<br/>"mgmt-25" - PAYG. | N/A | Yes |
| **vm_os_offer** | The name of the image offer to be deployed. | string | "check-point-cg-r8110";<br/>"check-point-cg-r8120";<br/>"check-point-cg-r82";<br/>"check-point-cg-r8210";<br/>"check-point-cg-r8220". | N/A | Yes |
| **allow_upload_download** | Automatically download Blade Contracts and other important data. Improve product experience by sending data to Check Point. | boolean | true;<br/>false. | N/A | Yes |
| **admin_shell** | Enables to select different admin shells. | string | /etc/cli.sh;<br/>/bin/bash;<br/>/bin/csh;<br/>/bin/tcsh. | "/etc/cli.sh" | No |
| **bootstrap_script** | An optional script to run on the initial boot. | string | Bootstrap script example:<br/>"touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt".<br/>The script will create bootstrap.txt file in the /home/admin/ and add 'hello word' string into it. | "" | No |
| **zone** | Specifies the Availability Zone the solution should be deployed in. | string | "1" | "" | No |
| **vnet_name** | The name of virtual network that will be created. | string | The name must begin with a letter or number, end with a letter, number or underscore, and may contain only letters, numbers, underscores, periods, or hyphens. | N/A | Yes |
| **existing_vnet_resource_group** | The name of the resource group where the Virtual Network is located. Required when using an existing Virtual Network. | string | N/A | "" | No |
| **subnet_name** | The Virtual Network subnet name used for creating a new subnet with that name when create a new Virtual Network or used as the existing subnet name when using an existing Vritual Network. | string | N/A | N/A | Yes |
| **address_space** | The address space that is used by a Virtual Network. | string | A valid address in CIDR notation. | "10.0.0.0/16" | No |
| **subnet_prefix** | Address prefix to be used for network subnet. | string | A valid address in CIDR notation. | "10.0.0.0/24" | No |
| **management_GUI_client_network** | Allowed GUI clients - GUI clients network CIDR. Use "0.0.0.0/0" to allow access from any IPv4 address. | string | Valid IPv4 CIDR block (e.g. "0.0.0.0/0" for any). | "0.0.0.0/0" | No |
| **mds_enable_api** | Enable api access to the mds. | string | "all";<br/>"management_only";<br/>"gui_clients";<br/>"disable". | "disable" | No |
| **nsg_id** | Optional ID for a Network Security Group that already exists in Azure, if not provided, will create a default NSG. | string | Existing NSG resource ID. | "" | No |
| **storage_account_deployment_mode** | Choose the boot diagnostics storage account type. | string | New;<br/> Existing;<br/> Managed;<br/> None; | "New" | No |
| **add_storage_account_ip_rules** | Add Storage Account IP rules that allow access to the Serial Console only for IPs based on their geographic location, if false then accses will be allowed from all networks.<br/> Relevant only if `storage_account_deployment_mode = "New"`. | boolean | true;<br/>false. | false | No |
| **storage_account_additional_ips** | IPs/CIDRs that are allowed access to the Storage Account.<br/> Relevant only if `storage_account_deployment_mode = "New"`. | list(string) | A list of valid IPs and CIDRs. | [] | No |
| **existing_storage_account_name** | The existing storage account name.<br/> Relevant only if `storage_account_deployment_mode = "Existing"`. | string | N/A | "" | No |
| **existing_storage_account_resource_group_name** | The existing storage account resource group name.<br/> Relevant only if `storage_account_deployment_mode = "Existing"`. | string | N/A | "" | No |
| **security_rules** | Additional security rules for the Network Security Group. Merged on top of the module's built-in rules for management/gateway communication. | list(any) | A security rule composed of: {name, priority, direction, access, protocol, source_port_ranges, destination_port_ranges, source_address_prefix, destination_address_prefix, description} | [] | No |

## Outputs

This module provides outputs for the MDS server, its IP addresses, and networking resources.

### Adding Outputs to Your Configuration

Module outputs are available as `module.<MODULE_NAME>.<OUTPUT_NAME>`. To expose them from your root configuration (so `terraform output` shows them), add output blocks **after** the module call.

To see detailed output, define individual outputs for the specific values you need. Reference the [Available Outputs](#available-outputs) table below to see all available outputs.

**Example:**

```hcl
output "public_ip_address" {
  value       = module.example_module.public_ip_address
  description = "The IPv4 public IP address of the MDS."
}

output "private_ip_address" {
  value       = module.example_module.private_ip_address
  description = "The primary private IPv4 address of the MDS."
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
| **Networking** | `vnet_name` | The name of the virtual network used by the MDS. |
|  | `subnet_ids` | The IDs of the subnets used by the MDS. |
|  | `nsg_id` | The ID of the Network Security Group associated with the MDS. |
|  | `nic_id` | The ID of the primary network interface attached to the MDS. |
| **IP Addresses** | `public_ip_address` | The IPv4 public IP address of the MDS. |
|  | `public_ip_dns_name` | The fully qualified domain name (FQDN) of the MDS public IP. |
|  | `public_ipv6_address` | The IPv6 public IP address of the MDS. Null when IPv6 is disabled. |
|  | `private_ip_address` | The primary private IPv4 address of the MDS. |
| **Compute** | `vm_id` | The ID of the MDS virtual machine. |
|  | `vm_name` | The name of the MDS virtual machine. |
