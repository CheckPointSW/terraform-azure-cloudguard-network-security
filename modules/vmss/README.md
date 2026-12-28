# Check Point CloudGuard VMSS Module
This Terraform module deploys Check Point CloudGuard VMSS solution in Azure.
As part of the deployment the following resources can optionally be created (you can also reuse existing resources or skip creation where supported):
- Resource group (optional — can use an existing one)
- Virtual network (optional — can use an existing one)
- Network security group (optional — can use an existing one or skip entirely)
- Storage account (optional — "New", "Existing", "Managed" or "None")
- Role assignment (optional — created only when cloud metrics are enabled)
- External Load Balancer (optional — for Standard and External deployment modes)
- Internal Load Balancer (optional — for Standard and Internal deployment modes)

This solution uses the following modules:
- common - used for creating a resource group and defining common variables.
- vnet - used for creating new virtual network and subnets or using an existing virtual network.
- network-security-group - used for creating new network security groups and rules or using an existing network security group.
- storage-account - used for creating new storage account or using an existing one to use for the boot diagnostics.

For additional information,
please see the [CloudGuard Network for Azure Virtual Machine Scale Sets (VMSS) Deployment Guide](https://sc1.checkpoint.com/documents/IaaS/WebAdminGuides/EN/CP_VMSS_for_Azure/Default.htm) 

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
  source  = "CheckPointSW/cloudguard-network-security/azure//modules/vmss"
  version = "~> 1.0"

  # Authentication with Service Principal
  client_secret                   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  client_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  tenant_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  subscription_id                 = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"

  # Basic Configurations Variables
  vmss_name           = "checkpoint-vmss-terraform"
  resource_group_name = "checkpoint-vmss-terraform"
  location            = "eastus"
  tags                = {}

  # Virtual Machine Instances Variables
  source_image_vhd_uri           = "noCustomUri"
  authentication_type            = "Password"
  admin_password                 = "xxxxxxxxxxxx"
  sic_key                        = "xxxxxxxxxxxx"
  serial_console_password_hash   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  maintenance_mode_password_hash = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  vm_size                        = "Standard_D4ds_v5"
  disk_size                      = "100"
  os_version                     = "R82"
  vm_os_sku                      = "sg-byol"
  vm_os_offer                    = "check-point-cg-r82"
  allow_upload_download          = true
  admin_shell                    = "/etc/cli.sh"
  bootstrap_script               = "touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt"
  availability_zones_num         = "3"
  availability_zones             = ["1", "2", "3"]
  configuration_template_name    = "vmss_template"
  enable_custom_metrics          = true

  # Management Variables
  management_name      = "mgmt"
  management_IP        = "13.92.42.181"
  management_interface = "eth1-private"

  # Networking Variables
  vnet_name                       = "checkpoint-vmss-vnet"
  frontend_subnet_name            = "Frontend"
  backend_subnet_name             = "Backend"
  address_space                   = "10.0.0.0/16"
  subnet_prefixes                 = ["10.0.1.0/24", "10.0.2.0/24"]
  nsg_id                          = ""
  storage_account_deployment_mode = "New"
  add_storage_account_ip_rules    = false
  storage_account_additional_ips  = []
  os_disk_type                    = "StandardSSD_LRS"

  # Load Balancers Variables
  deployment_mode              = "Standard"
  backend_lb_IP_address        = 4
  frontend_load_distribution   = "Default"
  backend_load_distribution    = "Default"
  enable_floating_ip           = true
  use_public_ip_prefix         = false
  create_public_ip_prefix      = false
  existing_public_ip_prefix_id = ""

  # Scale Set variables
  number_of_vm_instances         = 2
  minimum_number_of_vm_instances = 2
  maximum_number_of_vm_instances = 10
  notification_email             = ""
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
  source  = "CheckPointSW/cloudguard-network-security/azure//modules/vmss"
  version = "~> 1.0"

  # Authentication with Service Principal
  client_secret                   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  client_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  tenant_id                       = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  subscription_id                 = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"

  # Basic Configurations Variables
  vmss_name           = "checkpoint-vmss-terraform"
  resource_group_name = "checkpoint-vmss-terraform"
  location            = "eastus"
  tags                = {}

  # Virtual Machine Instances Variables
  source_image_vhd_uri           = "noCustomUri"
  authentication_type            = "Password"
  admin_password                 = "xxxxxxxxxxxx"
  sic_key                        = "xxxxxxxxxxxx"
  serial_console_password_hash   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  maintenance_mode_password_hash = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  vm_size                        = "Standard_D4ds_v5"
  disk_size                      = "100"
  os_version                     = "R82"
  vm_os_sku                      = "sg-byol"
  vm_os_offer                    = "check-point-cg-r82"
  allow_upload_download          = true
  admin_shell                    = "/etc/cli.sh"
  bootstrap_script               = "touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt"
  availability_zones_num         = "3"
  availability_zones             = ["1", "2", "3"]
  configuration_template_name    = "vmss_template"
  enable_custom_metrics          = true

  # Management Variables
  management_name      = "mgmt"
  management_IP        = "13.92.42.181"
  management_interface = "eth1-private"

  # Networking Variables - IPv4
  vnet_name                       = "checkpoint-vmss-vnet"
  frontend_subnet_name            = "Frontend"
  backend_subnet_name             = "Backend"
  address_space                   = "10.0.0.0/16"
  subnet_prefixes                 = ["10.0.1.0/24", "10.0.2.0/24"]
  nsg_id                          = ""
  storage_account_deployment_mode = "New"
  add_storage_account_ip_rules    = false
  storage_account_additional_ips  = []
  os_disk_type                    = "StandardSSD_LRS"

  # Load Balancers Variables
  deployment_mode              = "Standard"
  backend_lb_IP_address        = 4
  frontend_load_distribution   = "Default"
  backend_load_distribution    = "Default"
  enable_floating_ip           = true
  use_public_ip_prefix         = false
  create_public_ip_prefix      = false
  existing_public_ip_prefix_id = ""

  # Scale Set variables
  number_of_vm_instances         = 2
  minimum_number_of_vm_instances = 2
  maximum_number_of_vm_instances = 10
  notification_email             = ""

  # IPv6 Dual-Stack Configuration
  enable_ipv6                    = true
  vnet_ipv6_address_space        = "ace:cab:deca::/48"
  subnet_ipv6_prefixes           = ["ace:cab:deca:deed::/64", "ace:cab:deca:deee::/64"]
  backend_lb_ipv6_address        = "ace:cab:deca:deee::a"
  ipv6_allocated_outbound_ports  = 1024
}
```

</details>

## Configuration

Expand a section to view its settings and examples.

<details>
<summary><b>IPv6 Dual-Stack Support</b></summary>

This module supports IPv6 dual-stack networking alongside the default IPv4 configuration. When enabled, the deployment automatically creates additional IPv6 resources including dual-stack load balancers with IPv6 frontend configurations.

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
4. (Optional) Configure static IPv6 address for internal load balancer:
   ```hcl
   backend_lb_ipv6_address = "ace:cab:deca:deee::a"
   ```
   Leave empty (`""`) for dynamic allocation.
5. (Optional) Configure IPv6 outbound SNAT port allocation:
   ```hcl
   ipv6_allocated_outbound_ports = 1024
   ```

**IPv6 Architecture:**
- **External Load Balancer**: Gets dual-stack frontend IP configurations (IPv4 + IPv6 public IPs)
  - IPv6 health probe uses TCP port 8117
  - IPv6 outbound rule provides SNAT for out-bound traffic
  - Load balancing rules for both IPv4 and IPv6
- **Internal Load Balancer**: Gets dual-stack frontend IP configurations (IPv4 + IPv6 private IPs)
  - IPv6 health probe uses TCP port 8117
  - HA Ports configuration for internal traffic
- **VMSS Instances**: Each instance receives:
  - Frontend NIC (eth0): Public IPv4 + Private IPv4 + Private IPv6 addresses
  - Backend NIC (eth1): Private IPv4 + Private IPv6 addresses
  - No instance-level public IPv6 addresses (all traffic via load balancer)

**IPv6 Requirements:**
- **Subnet IPv6 Prefixes**: Must be exactly `/64` prefixes within the VNet address space
  - Frontend subnet: First `/64` prefix (e.g., `ace:cab:deca:deed::/64`)
  - Backend subnet: Second `/64` prefix (e.g., `ace:cab:deca:deee::/64`)

**Important Notes:**
- VMSS instances receive private IPv6 addresses only; public IPv6 is assigned to the External Load Balancer
- All IPv6 internet traffic flows through the External Load Balancer (inbound and outbound)
- IPv6 outbound connectivity is handled by the load balancer's outbound rule (no instance-level public IPs)

</details>

<details>
<summary><b>Resource Group</b></summary>

You can specify whether you want to create a new Resource Group or use an existing one:
- **To create a new Resource Group (default):**
  ```
  create_resource_group = true
  ```
- **To use an existing Resource Group:**
  ```
  create_resource_group = false
  resource_group_name   = "EXISTING RESOURCE GROUP NAME"
  resource_group_id     = "/subscriptions/<SUB_ID>/resourceGroups/<RG_NAME>"
  ```
  The existing Resource Group must be in the same subscription and region as the deployment. Its ID can be copied from the Resource Group's Properties blade in the Azure Portal.

</details>

<details>
<summary><b>Network Security Group (subnet-level association)</b></summary>

You can control NSG creation and subnet-level association:
- **Create a new NSG and associate with subnets (default):**
  ```
  enable_nsg = true
  ```
  When a new VNet is created, the NSG is automatically associated with both subnets. When using an existing VNet, the NSG is created but not associated (the user is responsible for association).
- **Use an existing NSG:**
  ```
  enable_nsg = true
  nsg_id     = "EXISTING NSG RESOURCE ID"
  ```
  Same association behavior as above — attached to subnets only when creating a new VNet.
- **Disable NSG entirely:**
  ```
  enable_nsg = false
  ```
  No NSG is created and no subnet associations are made.

**Note:** Azure [recommends keeping NSGs enabled](https://learn.microsoft.com/en-us/azure/security/fundamentals/network-best-practices) as part of network security best practices.

</details>

<details>
<summary><b>Instance-Level Public IP</b></summary>

You can control whether each VMSS instance gets a public IPv4 address on eth0:
- **Enable per-instance public IP (default):**
  ```
  instance_level_public_ipv4 = true
  ```
- **Disable per-instance public IP:**
  ```
  instance_level_public_ipv4 = false
  ```
  Instances are only reachable through a load balancer or private connectivity. When disabled, ensure your load balancer has the appropriate inbound and outbound rules configured to allow the required traffic.

</details>

<details>
<summary><b>Deployment Mode (Load Balancers)</b></summary>

The `deployment_mode` variable controls which load balancers are created:
- **`Standard`** (default) — Creates both an External (public) and Internal (private) Load Balancer.
- **`External`** — Creates only the External Load Balancer.
- **`Internal`** — Creates only the Internal Load Balancer.
- **`None`** — No load balancers are created. Use this when load balancers are managed externally.

When using `deployment_mode = "None"`, you can pass externally managed LB backend pool IDs:
  ```
  deployment_mode      = "None"
  frontend_lb_pool_ids = ["EXTERNAL FRONTEND LB POOL ID"]
  backend_lb_pool_ids  = ["EXTERNAL BACKEND LB POOL ID"]
  ```
For IPv6 dual-stack with external load balancers:
  ```
  frontend_lb_pool_v6_ids = ["EXTERNAL FRONTEND LB POOL ID (IPv6)"]
  backend_lb_pool_v6_ids  = ["EXTERNAL BACKEND LB POOL ID (IPv6)"]
  ```

</details>

<details>
<summary><b>Virtual Network</b></summary>

You can specify whether you want to create a new Virtual Network or use an existing one:
- **To create a new Virtual Network:**
  ```
  address_space = "10.0.0.0/16"
  subnet_prefixes = ["10.0.1.0/24", "10.0.2.0/24"]
  ```
- **To use an existing Virtual Network:**
  ```
  address_space = ""
  existing_vnet_resource_group = "EXISTING VIRTUAL NETWORK RESOURCE GROUP NAME"
  ```
  
  When using an existing Virtual Network:
  - The `frontend_subnet_name` and `backend_subnet_name` variables specify the names of the existing subnets to use.
  - The `subnet_prefixes` variable can be set but will be ignored when using an existing vnet. It is only used when creating a new vnet.

**IPv6 with Existing VNet:**
When using an existing VNet with IPv6 enabled (`enable_ipv6 = true`):
- The `vnet_ipv6_address_space` variable can be set but will be ignored when using an existing vnet. It is only used when creating a new vnet.
- The `subnet_ipv6_prefixes` variable can be set but will be ignored when using an existing vnet. It is only used when creating a new vnet.
- The module automatically detects all IPv6 network configuration from Azure when using an existing vnet.

</details>

<details>
<summary><b>Availability types deployment</b></summary>

- To define the number of zones for VMSS instances deployment in supported regions:
  ```
  availability_zones_num = "3"
  ```
  Otherwise, to deploy the solution in regions not supporting Availability Zones, or if the zone preference is not important:
  ```
  availability_zones_num = "0"
  ```
- To specify which zones to deploy into, set:
  ```
  availability_zones = ["1", "2", "3"]
  ```
  When no specific zones are listed (the list is left empty):
  - If the number of availability zones above is greater than zero, the module automatically spreads instances across that many zones (starting from zone 1).
  - If the number of availability zones above is zero, no zones are used and instances are placed without zone affinity.

</details>

<details>
<summary><b>Load Balancer Public IP Prefix</b></summary>

The variables `use_public_ip_prefix`, `create_public_ip_prefix` and `existing_public_ip_prefix_id` apply only to the external load balancer frontend public IP.
To create new public IP prefix for the public IP:
  ```
  use_public_ip_prefix    = true
  create_public_ip_prefix = true
  ```
To use an existing public IP prefix for the public IP:
  ```
  use_public_ip_prefix         = true
  create_public_ip_prefix      = false
  existing_public_ip_prefix_id = "public IP prefix resource id"
  ```

</details>

<details>
<summary><b>VMSS Instance Public IP Prefix</b></summary>

Allocate instance public IPv4 addresses on eth0 from one prefix in Uniform or Flexible mode, independently of the load balancer prefix:

- `None` (default): keep Azure-assigned instance IPs without a prefix.
- `New`: create a Standard IPv4 prefix owned by this module.
- `Existing`: Use an existing Public IP Prefix by supplying its resource ID.

Create a new prefix (16 addresses by default):

```hcl
instance_public_ip_prefix_mode          = "New"
instance_public_ip_prefix_address_count = 16 # Allowed: 16, 8, 4, 2
```

Use an existing prefix:

```hcl
instance_public_ip_prefix_mode        = "Existing"
existing_instance_public_ip_prefix_id = "/subscriptions/<SUB_ID>/resourceGroups/<RG_NAME>/providers/Microsoft.Network/publicIPPrefixes/<PREFIX_NAME>"
```

For `New`, choose 16 (default), 8, 4 or 2 addresses; the module calculates the Azure CIDR prefix length automatically.

Both `New` and `Existing` require `instance_level_public_ipv4 = true`.

- **New:** `maximum_number_of_vm_instances` can't exceed the address count. The prefix matches the scale set's zone or Extended Zone (multiple zones: zone-redundant).
- **Existing:** Supply a Standard IPv4 prefix in the same subscription and region, with compatible zones and enough free addresses for the scale set.

For `Existing` in an Extended Zone, supply the ID of a prefix created in the same Extended Zone as the Uniform VMSS.

</details>

<details>
<summary><b>Cloud Metrics</b></summary>

To create role assignment and enable CloudGuard metrics in order to send statuses and statistics collected from VMSS instances to the Azure Monitor service:
```
enable_custom_metrics = true
```

**Required permissions:** The Service Principal used to deploy the module must have permission to create role assignments at the Resource Group scope. Specifically, it requires the `Microsoft.Authorization/roleAssignments/write` action (granted by built-in roles such as **Owner** or **User Access Administrator**, or via a custom role). Without this permission, the deployment fails with:
```
authorization.RoleAssignmentsClient#Create: ... Status=403 Code="AuthorizationFailed"
... does not have authorization to perform action 'Microsoft.Authorization/roleAssignments/write' ...
```
If you cannot grant this permission, disable cloud metrics to skip the role assignment.

</details>

<details>
<summary><b>SIC Key in Key Vault</b></summary>

By default (`store_secrets_in_key_vault = true`) the module stores the SIC key in a Key Vault it creates in the resource group, and the VMSS model custom data carries only the secret URI. Every instance, including instances added later by scale out, reads the SIC key at first boot with a user-assigned managed identity that the module creates, grants **Key Vault Secrets User** on the Key Vault, and attaches to the scale set before any instance starts. This works with both Uniform and Flexible orchestration, and does not affect the system-assigned identity used by cloud metrics.
To pass the SIC key in the custom data instead, as in earlier module versions, disable it:
```
store_secrets_in_key_vault = false
```

**Notes:**
- Requires Terraform 1.11 or higher. The SIC key is written with a write-only argument, so it does not reach the plan or the Key Vault resources in the state.
- Requires an image that reads secrets from Key Vault at first boot.
- **Required permissions:** the deployer must be able to create role assignments (`Microsoft.Authorization/roleAssignments/write`), as with cloud metrics.
- Do not delete the Key Vault, the `sic-key` secret, the identity or its role assignment while the scale set is in use: new instances need them to establish trust.
- **Private endpoint:** when `instance_level_public_ipv4 = false`, the Key Vault gets a private endpoint in the frontend subnet and its public network access is disabled. No private DNS zone is created: the instances get the endpoint IP in the custom data and connect to it directly, so an existing `privatelink.vaultcore.azure.net` zone or custom DNS is not affected. Network security rules or routes on the frontend subnet must allow the instances to reach the endpoint IP on port 443.
- **SIC key rotation:** rotating the SIC key through Terraform is not supported. The SIC key is written to the Key Vault only when it is created, so changing `sic_key` later does not update the secret. The instances always read the latest version of the secret. To rotate, set the new value in the `sic-key` secret, then update the CME template with the same value (`autoprov_cfg set template -tn <TEMPLATE_NAME> -otp <NEW_SIC_KEY>`). Instances that already established trust are not affected. Until both match, new instances fail to establish trust.

</details>

<details>
<summary><b>Boot Diagnostics</b></summary>

To use boot diagnostics you can choose the storage account type or you can disable the boot diagnostics entirely.<br/>
You can configure boot diagnostics by selecting the desired storage account deployment mode or disabling boot diagnostics entirely. The available options for `storage_account_deployment_mode` are:
- `New` Creates a new storage account to be used for boot diagnostics.<br/>
Usage: `storage_account_deployment_mode = "New"`
- `Exists` Uses an existing storage account for boot diagnostics.<br/>
Usages:
  ```
  storage_account_deployment_mode= "Existing"
  existing_storage_account_name  = "EXISTING_STORAGE_ACCOUNT_NAME"
  existing_storage_account_resource_group_name     = "EXISTING_STORAGE_ACCOUNT_RESOURCE_GROUP_NAME"
  ```
- `Managed`: Uses a managed (automatically created) storage account for boot diagnostics.<br/>
Usage: `storage_account_deployment_mode = "Managed"`
- `None`: Behaves as Managed for regional VMSS deployments.<br/>
Usage: `storage_account_deployment_mode = "None"`<br/>
**Note:** For regional VMSS deployments, `None` behaves the same as `Managed`. Boot diagnostics is disabled in an Extended Zone, regardless of the selected storage account deployment mode.
For more information, refer to the [Azure Terraform documentation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/windows_virtual_machine_scale_set#boot_diagnostics-1).

</details>

<details>
<summary><b>Orchestration Mode (Uniform / Flexible)</b></summary>

The module deploys the scale set in one of two Azure orchestration modes, selected by `orchestration_mode`:
- `Uniform` (default): the classic scale set (`azurerm_linux_virtual_machine_scale_set`), where all members share one identical VM model.
- `Flexible`: Azure Flexible orchestration — scale set members are deployed and managed as standard Azure VMs (`azurerm_orchestrated_virtual_machine_scale_set`), each individually addressable via the standard Azure VM APIs and spread across fault domains (and availability zones). Cloud Firewall uses this mode for per-instance effective-route visibility and VTap packet mirroring on the gateway NICs, which Uniform cannot expose.

Flexible example — the Flex-specific inputs to add to your existing VMSS module block:
```
orchestration_mode          = "Flexible"
platform_fault_domain_count = 1
```

**Notes:** Flexible mode has no custom-metrics support (`enable_custom_metrics` is ignored - SystemAssigned identity is unavailable), and the orchestration mode is immutable once deployed. For general Flexible orchestration behavior (outbound connectivity, fault domains, image immutability) see the [Azure orchestration modes docs](https://learn.microsoft.com/azure/virtual-machine-scale-sets/virtual-machine-scale-sets-orchestration-modes).

</details>

<details>
<summary><b>Extended Zone</b></summary>

Set `extended_zone` to the site name and `location` to its parent region. The module checks site availability against Azure metadata. The default `"None"` keeps regional deployment.
```hcl
location           = "westus"
extended_zone      = "losangeles"
orchestration_mode = "Uniform"
```
**Notes:** Extended Zone placement supports `Uniform` only; regional `Flexible` remains available. Changing the site can replace resources, including dependent public IPs and load balancers. Review the plan before applying.

</details>

## Module variables

| Name | Description | Type | Allowed values | Default | Required |
| ---- | ----------- | ---- | -------------- | ------- | -------- |
| **client_secret** | The client secret value of the Service Principal used to deploy the solution. Optional - omit to authenticate via Azure CLI, Managed Identity, or ARM_* environment variables. | string | N/A | null | No |
| **client_id** | The client ID of the Service Principal used to deploy the solution. Optional - omit to authenticate via Azure CLI, Managed Identity, or ARM_* environment variables. | string | N/A | null | No |
| **tenant_id** | The tenant ID of the Service Principal used to deploy the solution | string | N/A | N/A | Yes |
| **subscription_id** | The subscription ID is used to pay for Azure cloud services | string | N/A | N/A | Yes |
| **resource_group_name** | The name of the resource group that will contain the contents of the deployment. | string | Resource group names only allow alphanumeric characters, periods, underscores, hyphens and parenthesis and cannot end in a period.<br />Note: Resource group name must not contain reserved words based on: sk40179. | N/A | Yes |
| **create_resource_group** | Controls whether a new Resource Group is created or an existing one is used. When set to false, the module uses a pre-existing Resource Group matching `resource_group_name`. | boolean | true;<br />false; | true | No |
| **resource_group_id** | Azure Resource Group ID. Required only when using a pre-existing Resource Group instead of creating a new one. | string | A valid Azure Resource Group ID. | "" | No |
| **vmss_name** | The name of the Check Point VMSS Object. | string | 1-64 characters; alphanumerics and hyphens only; must not start or end with a hyphen.<br />Note: VMSS name must not contain reserved words based on: sk40179. | N/A | Yes |
| **location** | The region where the resources will be deployed at. | string | The full list of Azure regions can be found at https://azure.microsoft.com/regions. | N/A | Yes |
| **extended_zone** | Azure Extended Zone name for Uniform VMSS. Keep `location` set to its parent region. | string | `"None"` or a nonempty site name without leading/trailing whitespace. | `"None"` | No |
| **tags** | Tags can be associated either globally across all resources or scoped to specific resource types. For example, a global tag can be defined as: {"all": {"example": "example"}}.<br/>Supported resource types for tag assignment include:<br>`all` (Applies tags universally to all resource instances)<br/>`resource-group`<br/>`virtual-network`<br/>`network-security-group`<br/>`network-interface`<br/>`public-ip`<br/>`public-ip-prefix`<br/>`load-balancer`<br/>`route-table`<br/>`storage-account`<br/>`virtual-machine-scale-set`<br/>`custom-image`<br/>`autoscale-setting`<br/>**Important:** When identical tag keys are defined both globally under `all` and within a specific resource scope, the tag value specified under `all` overrides the resource-specific tag. | map(map(string)) | N/A | {} | No |
| **source_image_vhd_uri** | The URI of the blob containing the development image. Please use noCustomUri if you want to use marketplace images. VM sizes of the v6/v7 series are NVMe-only and are not supported with a custom VHD; use a marketplace image for them. | string | N/A | "noCustomUri" | No |
| **admin_username** | The username of the local administrator used for the Virtual Machines. Due to Azure limitations, 'notused' name can be used. | string | N/A | "notused" | No |
| **authentication_type** | Specifies whether a password authentication or SSH Public Key authentication should be used. | string | "Password";<br />"SSH Public Key"; | N/A | Yes |
| **admin_password** | (Optional) Administrator password of the deployed VM. Required when authentication_type is 'Password'. | string | Password must have 3 of the following: 1 lowercase character, 1 uppercase character, 1 number, and 1 special character. | "" | No |
| **admin_SSH_key** | The SSH public key for SSH connections to the instance. Used when the authentication_type is 'SSH Public Key'. | string | N/A | "" | No |
| **sic_key** | The Secure Internal Communication one-time secret used to set up trust between the cluster object and the management server. | string | Only alphanumeric characters are allowed, and the value must be 12-30 characters long. | N/A | Yes |
| **serial_console_password_hash** | (Optional) Password hash for serial console connection. Relevant when using SSH Public Key authentication. | string | N/A | "" | No |
| **maintenance_mode_password_hash** | (Optional) Maintenance mode password hash, relevant only for R81.20 and higher versions. | string | N/A | "" | No |
| **vm_size** | Specifies the size of Virtual Machine. | string | One of the supported Azure VM sizes (e.g. "Standard_D4ds_v5", "Standard_D8ds_v5"). | N/A | Yes |
| **disk_size** | Storage data disk size (GB) must be 100 for versions R81.20 and below. | string | A number in the range 100 - 3995 (GB). | "100" | No |
| **os_version** | GAIA OS version. | string | "R8120";<br />"R82";<br />"R8210";<br />"R8220"; | N/A | Yes |
| **vm_os_sku** | A SKU of the image to be deployed. | string | "sg-byol" - BYOL license;<br />"sg-ngtp" - NGTP PAYG license;<br />"sg-ngtx" - NGTX PAYG license; | N/A | Yes |
| **vm_os_offer** | The name of the image offer to be deployed. | string | "check-point-cg-r8120";<br />"check-point-cg-r82";<br />"check-point-cg-r8210";<br />"check-point-cg-r8220"; | N/A | Yes |
| **hyper_v_generation** | The Hyper-V generation of the virtual machine. Set to 'V2' to deploy a Generation 2 VM, or 'V1' for Generation 1. 'V2' is supported on Gaia version R82.10 or later. VM sizes of the v6/v7 series require 'V2'. | string | "V1";<br />"V2"; | "V1" | No |
| **allow_upload_download** | Automatically download Blade Contracts and other important data. Improve product experience by sending data to Check Point. | boolean | true;<br />false; | N/A | Yes |
| **admin_shell** | Enables selecting different admin shells. | string | /etc/cli.sh;<br />/bin/bash;<br />/bin/csh;<br />/bin/tcsh; | "/etc/cli.sh" | No |
| **bootstrap_script** | An optional script to run on the initial boot. | string | Bootstrap script example:<br />"touch /home/admin/bootstrap.txt; echo 'hello_world' > /home/admin/bootstrap.txt" | "" | No |
| **availability_zones_num** | An optional string specifying the amount of Availability Zones where the Virtual Machines should be allocated. Set to "0" to disable zonal deployment. | string | A whole number between 0 and the number of zones supported by the selected region. | "0" | No |
| **availability_zones** | An optional list specifying the Availability Zones to deploy into. When left empty, the module automatically uses zones starting from 1 up to the number of zones specified above. | list(string) | A list of distinct zones supported by the selected region (e.g. ["1", "2", "3"] or ["1"]). The list length must match the number of zones specified above, or be left empty. | [] | No |
| **is_blink** | Define if blink image is used for deployment. | boolean | true;<br />false; | true | No |
| **configuration_template_name** | The configuration template name as it appears in the configuration file. | string | Field cannot be empty. Only alphanumeric characters or '_'/'-' are allowed, and the name must be 1-30 characters long. | N/A | Yes |
| **store_secrets_in_key_vault** | Store the SIC key in a Key Vault created in the resource group and pass only its secret URI in the custom data. The deployer must be able to create role assignments. With `instance_level_public_ipv4 = false` the Key Vault gets a private endpoint. | boolean | true;<br />false; | true | No |
| **enable_custom_metrics** | Indicates whether Custom Metrics will be used for VMSS Scaling policy and VM monitoring. | boolean | true;<br />false; | true | No |
| **management_name** | The name of the management server as it appears in the configuration file. | string | Field cannot be empty. Only alphanumeric characters or '_'/'-' are allowed, and the name must be 1-30 characters long. | N/A | Yes |
| **management_IP** | Private IP of the management server, reached through eth0.<br/> Required only when `management_interface = "eth0-private"`; leave empty otherwise. | string | A single IPv4 address (no prefix length), or "". | "" | No |
| **management_interface** | Management option for the Gateways in the VMSS. | string | "eth0-public" - Manages the GWs using their external NIC's public IP address;<br />"eth0-private" - Manages the GWs using their external NIC's private IP address;<br />"eth1-private" - Manages the GWs using their internal NIC's private IP address; | "eth1-private" | No |
| **vnet_name** | The name of the virtual network that will be created. | string | The name must begin with a letter or number, end with a letter, number, or underscore, and may contain only letters, numbers, underscores, periods, or hyphens. | N/A | Yes |
| **existing_vnet_resource_group** | The name of the resource group where the Virtual Network is located. Required when using an existing Virtual Network. | string | N/A | "" | No |
| **frontend_subnet_name** | The Virtual Network frontend subnet name used for creating a new subnet with that name when create a new Virtual Network or used as the existing subnet name when using an existing Virtual Network. | string | N/A | N/A | Yes |
| **backend_subnet_name** | The Virtual Network backend subnet name used for creating a new subnet with that name when create a new Virtual Network or used as the existing subnet name when using an existing Virtual Network. | string | N/A | N/A | Yes |
| **address_space** | The address prefixes of the virtual network. | string | Valid CIDR block. | "10.0.0.0/16" | No |
| **subnet_prefixes** | The address prefixes to be used for created subnets. | list(string) | The subnets need to be contained within the address space for this virtual network (defined by the address_space variable). | ["10.0.0.0/24", "10.0.1.0/24"] | No |
| **enable_nsg** | Controls whether a Network Security Group is created or used. When true and a new VNet is created, the NSG is associated with the subnets. Set to false to skip NSG creation and association entirely. | boolean | true;<br />false; | true | No |
| **nsg_id** | The ID of an existing Network Security Group to use. If left empty (`""`), a new NSG will be created. Only relevant when `enable_nsg = true`. | string | Existing NSG resource ID | "" | No |
| **instance_level_public_ipv4** | Assign a public IPv4 address to each VMSS instance on eth0. Set to false when instances should only be reachable through a load balancer or private connectivity. | boolean | true;<br />false; | true | No |
| **instance_public_ip_prefix_mode** | Source of instance public IPv4 addresses. `None` preserves the existing behavior, `New` creates a Standard IPv4 prefix, `Existing` uses the supplied prefix. Prefix modes require public instance IPs; maximum instances must fit a new prefix. Independent of the load balancer prefix. | string | "None";<br />"New";<br />"Existing"; | "None" | No |
| **instance_public_ip_prefix_address_count** | Number of public IPv4 addresses for `New`: 16, 8, 4 or 2. Validated in every mode; only used by `New`. Converted to Azure prefix length internally. | number | 16;<br />8;<br />4;<br />2; | 16 | No |
| **existing_instance_public_ip_prefix_id** | Full Public IP Prefix resource ID in `subscription_id`. Required only for `Existing`; empty in other modes. Caller owns the prefix and ensures compatible region, Standard IPv4, zones and free capacity. | string | Public IP Prefix resource ID | "" | No |
| **storage_account_deployment_mode** | Choose the boot diagnostics storage account type. | string | New;<br/> Existing;<br/> Managed;<br/> None; | "New" | No |
| **os_disk_type** | Type of the VM OS managed disk. Premium_LRS = Premium SSD, StandardSSD_LRS = Standard SSD. Defaults to Standard SSD (StandardSSD_LRS). | string | "Premium_LRS";<br/>"StandardSSD_LRS"; | "StandardSSD_LRS" | No |
| **encryption_at_host_enabled** | Enable encryption at host: the VM host encrypts the temp disk and the OS/data disk caches, and data flows encrypted to Storage.<br/> Prerequisites: the `Microsoft.Compute/EncryptionAtHost` feature registered on the subscription, a VM size that supports it, and no Azure Disk Encryption. On an existing VMSS, only instances created after enabling it are encrypted. | boolean | true;<br />false; | false | No |
| **add_storage_account_ip_rules** | Add Storage Account IP rules that allow access to the Serial Console only for IPs based on their geographic location.<br/> Relevant only if `storage_account_deployment_mode = "New"` | boolean | true;<br />false; | false | No |
| **storage_account_additional_ips** | IPs/CIDRs that are allowed access to the Storage Account.<br/> Relevant only if `storage_account_deployment_mode = "New"`. | list(string) | A list of valid IPs and CIDRs | [] | No |
| **existing_storage_account_name** | The existing storage account name.<br/> Relevant only if `storage_account_deployment_mode = "Existing"`. | string | N/A | "" | No |
| **existing_storage_account_resource_group_name** | The existing storage account resource group name.<br/> Relevant only if `storage_account_deployment_mode = "Existing"`. | string | N/A | "" | No |
| **sku** | The SKU used for the public IPs and Load Balancers. | string | "Basic";<br/>"Standard"; | "Standard" | No |
| **deployment_mode** | Indicates which load balancer needs to be deployed. External + Internal (Standard), only External, only Internal, or None (no load balancers created — manage externally). | string | Standard;<br />External;<br />Internal;<br />None; | "Standard" | No |
| **frontend_lb_pool_ids** | List of externally managed frontend (external) load balancer backend pool IDs to associate with the VMSS eth0 NIC. Used when `deployment_mode` is "None". | list(string) | N/A | [] | No |
| **backend_lb_pool_ids** | List of externally managed backend (internal) load balancer backend pool IDs to associate with the VMSS eth1 NIC. Used when `deployment_mode` is "None". | list(string) | N/A | [] | No |
| **frontend_lb_pool_v6_ids** | List of externally managed frontend load balancer backend pool IDs (IPv6) to associate with the VMSS eth0 NIC. Used when `deployment_mode` is "None" and `enable_ipv6` is true. | list(string) | N/A | [] | No |
| **backend_lb_pool_v6_ids** | List of externally managed backend load balancer backend pool IDs (IPv6) to associate with the VMSS eth1 NIC. Used when `deployment_mode` is "None" and `enable_ipv6` is true. | list(string) | N/A | [] | No |
| **backend_lb_IP_address** | A whole number that can be represented as a binary integer with no more than the number of digits remaining in the address after the given prefix. | number | Starting from the 5th IP address in a subnet. For example: subnet - 10.0.1.0/24, backend_lb_IP_address = 4, the LB IP is 10.0.1.4. | 4 | No |
| **lb_probe_port** | Port to be used for load balancer health probes and rules. | string | N/A | "8117" | No |
| **lb_probe_protocol** | Protocols to be used for load balancer health probes and rules. | string | "Tcp";<br/>"Http";<br/>"Https"; | "Tcp" | No |
| **lb_probe_unhealthy_threshold** | Number of consecutive failed health probes that must occur before a virtual machine is marked unhealthy. | number | N/A | 2 | No |
| **lb_probe_interval** | Interval of load balancer health probes in seconds. | number | N/A | 5 | No |
| **frontend_port** | Port that will be exposed to the external Load Balancer. | string | N/A | "80" | No |
| **backend_port** | Port that will be exposed to the external Load Balancer. | string | N/A | "80" | No |
| **frontend_load_distribution** | The load balancing distribution method for the External Load Balancer. | string | "Default" - None (5-tuple);<br />"SourceIP" - ClientIP (2-tuple);<br />"SourceIPProtocol" - ClientIP and protocol (3-tuple). | "Default" | No |
| **backend_load_distribution** | The load balancing distribution method for the Internal Load Balancer. | string | "Default" - None (5-tuple);<br />"SourceIP" - ClientIP (2-tuple);<br />"SourceIPProtocol" - ClientIP and protocol (3-tuple). | "Default" | No |
| **enable_floating_ip** | Indicates whether the load balancers will be deployed with floating IP. | boolean | true;<br />false; | true | No |
| **use_public_ip_prefix** | Indicates whether the load balancer frontend public IP will be allocated from a public IP prefix. Does not affect the VMSS instance-level public IPs (see `instance_public_ip_prefix_mode`). | boolean | true;<br />false; | false | No |
| **create_public_ip_prefix** | Indicates whether the public IP prefix will be created or an existing one will be used. | boolean | true;<br />false; | false | No |
| **existing_public_ip_prefix_id** | The existing public IP prefix resource ID. | string | Existing public IP prefix resource ID | "" | No |
| **security_rules** | Security rules for the Network Security Group. | list(any) | A security rule composed of: {name, priority, direction, access, protocol, source_port_ranges, destination_port_ranges, source_address_prefix, destination_address_prefix, description} | Allow all inbound traffic. | No |
| **number_of_vm_instances** | The default number of VMSS instances to deploy. The value must not be less than the minimum or greater than the maximum; if it is greater than the maximum, the maximum is used instead. | string | A whole number passed as a string (e.g. "2"). | "2" | No |
| **minimum_number_of_vm_instances** | The minimum number of VMSS instances for this resource. | string | A whole number passed as a string, in the range 0 - 99. | N/A | Yes |
| **maximum_number_of_vm_instances** | The maximum number of VMSS instances for this resource. | string | A whole number passed as a string, in the range 0 - 99. | N/A | Yes |
| **cpu_scale_in_threshold** | Average CPU percentage below which the scale set scales in. | number | 0–100, below `cpu_scale_out_threshold`. | 60 | No |
| **cpu_scale_out_threshold** | Average CPU percentage above which the scale set scales out. | number | 0–100, above `cpu_scale_in_threshold`. | 80 | No |
| **notification_email** | An email address to notify when an automatic scaling operation occurs (e.g. when CPU usage triggers scale-out or scale-in). | string | A valid email address or empty string to disable notifications. | "" | No |
| **enable_ipv6** | Enable dual-stack IPv6 support for the VMSS deployment. | boolean | true;<br />false; | false | No |
| **vnet_ipv6_address_space** | The IPv6 address space that is used by the Virtual Network. | string | Valid IPv6 CIDR block (e.g., "ace:cab:deca::/48"). | "ace:cab:deca::/48" | No |
| **subnet_ipv6_prefixes** | IPv6 address prefixes to be used for network subnets. Must be exactly /64 prefixes. | list(string) | List of two /64 IPv6 CIDR blocks (e.g., ["ace:cab:deca:deed::/64", "ace:cab:deca:deee::/64"]).<br />**Important:** Index [0] is used for the **frontend subnet**, index [1] is used for the **backend subnet**. | ["ace:cab:deca:deed::/64", "ace:cab:deca:deee::/64"] | No |
| **backend_lb_ipv6_address** | Static IPv6 address for the internal load balancer frontend. Leave empty for dynamic allocation. | string | Valid IPv6 address within the backend subnet prefix or empty string for dynamic allocation. | "ace:cab:deca:deee::a" | No |
| **ipv6_allocated_outbound_ports** | Number of allocated outbound ports for IPv6 SNAT on the external load balancer. | number | Valid range: 0-64000. | 1024 | No |
| **orchestration_mode** | VMSS orchestration mode. "Uniform" (default) deploys the classic scale set (`azurerm_linux_virtual_machine_scale_set`), where all members share one identical VM model. "Flexible" deploys members as standard Azure VMs (`azurerm_orchestrated_virtual_machine_scale_set`), enabling per-instance effective routes and VTap packet mirroring. The orchestration mode is immutable and cannot be changed after deployment. | string | "Uniform";<br />"Flexible"; | "Uniform" | No |
| **platform_fault_domain_count** | **Flexible mode only** (ignored in Uniform). Number of fault domains the Flexible scale set spreads instances across. Zonal deployments support 1 only; regional (no zones) supports 1, 2 or 3. | number | 1;<br />2;<br />3; | 1 | No |

## Outputs

This module provides outputs for the scale set, load balancers, and networking resources.

### Adding Outputs to Your Configuration

Module outputs are available as `module.<MODULE_NAME>.<OUTPUT_NAME>`. To expose them from your root configuration (so `terraform output` shows them), add output blocks **after** the module call.

To see detailed output, define individual outputs for the specific values you need. Reference the [Available Outputs](#available-outputs) table below to see all available outputs.

**Example:**

```hcl
output "vmss_id" {
  value       = module.example_module.vmss_id
  description = "The ID of the Virtual Machine Scale Set."
}

output "frontend_lb_public_ip" {
  value       = module.example_module.frontend_lb_public_ip
  description = "The public IP address of the frontend load balancer. Null when deployment_mode is 'Internal' or 'None'."
}
```
> **Note:** This module does not mark any outputs as `sensitive`. Before exposing an output in CI logs or shared tooling, review it and add `sensitive = true` to your root output if needed.

### Viewing Outputs

After `terraform apply`, outputs are displayed automatically. View them anytime using:

```bash
terraform output                    # View all outputs
terraform output vmss_id  # View specific output
terraform output -json              # View in JSON format
```

### Available Outputs

| Category | Output Name | Description |
|----------|-------------|-------------|
| **Compute** | `vmss_id` | The ID of the Virtual Machine Scale Set. |
|  | `vmss_name` | The name of the Virtual Machine Scale Set. |
|  | `vmss_identity_principal_id` | The Principal ID of the VMSS system-assigned managed identity. Empty when both custom metrics and `store_secrets_in_key_vault` are disabled, or in Flexible mode (SystemAssigned identity is unsupported on Flexible). |
| **Key Vault** | `key_vault_id` | The ID of the Key Vault holding the SIC key. Null when the SIC key is passed in the custom data. |
|  | `sic_key_secret_uri` | The Key Vault URI of the SIC key secret read by the instances at first boot. Null when the SIC key is passed in the custom data. |
|  | `key_vault_identity_id` | The ID of the user-assigned managed identity the instances use to read the SIC key. Null when the SIC key is passed in the custom data. |
| **Resource Group** | `resource_group_name` | The name of the Resource Group. |
|  | `resource_group_id` | The ID of the Resource Group. |
|  | `resource_group_location` | The location of the Resource Group. |
| **Networking** | `subnet_ids` | The IDs of the subnets used by the VMSS [frontend, backend]. |
|  | `nsg_id` | The ID of the Network Security Group used by the VMSS. |
| **Load Balancers** | `frontend_lb_id` | The ID of the frontend load balancer. Null when deployment_mode is 'Internal' or 'None'. |
|  | `backend_lb_id` | The ID of the backend load balancer. Null when deployment_mode is 'External' or 'None'. |
|  | `instance_public_ip_prefix_id` | The ID of the public IP prefix the instance-level public IPs are allocated from. Null when `instance_public_ip_prefix_mode` is `None`. |
|  | `instance_public_ip_prefix_cidr` | The CIDR of the prefix created by the module (for example 20.61.14.0/28). Null unless `instance_public_ip_prefix_mode` is `New`. |
|  | `frontend_lb_public_ip` | The public IP address of the frontend load balancer. Null when deployment_mode is 'Internal' or 'None'. |
|  | `frontend_lb_public_ip_dns_name` | The FQDN of the frontend load balancer's public IP. Null when deployment_mode is 'Internal' or 'None'. |
|  | `backend_lb_private_ip` | The private IPv4 address of the backend load balancer frontend. Null when deployment_mode is 'External' or 'None'. |
