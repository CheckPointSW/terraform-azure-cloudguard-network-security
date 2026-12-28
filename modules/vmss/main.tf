//********************** Basic Configuration **************************//
data "azurerm_extended_locations" "selected_region" {
  count    = var.extended_zone == "None" ? 0 : 1
  location = var.location

  lifecycle {
    postcondition {
      condition     = contains([for site in self.extended_locations : lower(site)], lower(var.extended_zone))
      error_message = "Extended Zone '${var.extended_zone}' is not available in '${var.location}' for this subscription."
    }
  }
}

module "common" {
  depends_on = [data.azurerm_extended_locations.selected_region]

  source                         = "../common/common"
  resource_group_name            = var.resource_group_name
  create_resource_group          = var.create_resource_group
  resource_group_id              = var.resource_group_id
  location                       = var.location
  is_zonal                       = var.availability_zones_num != "0"
  availability_zones_num         = var.availability_zones_num
  availability_zones             = var.availability_zones
  admin_password                 = var.authentication_type == "SSH Public Key" ? random_id.random_id.hex : var.admin_password
  installation_type              = "vmss"
  module_name                    = local.module_name
  module_version                 = local.module_version
  number_of_vm_instances         = local.number_of_vm_instances
  allow_upload_download          = var.allow_upload_download
  vm_size                        = var.vm_size
  disk_size                      = var.disk_size
  os_disk_type                   = var.os_disk_type
  is_blink                       = var.is_blink
  os_version                     = var.os_version
  vm_os_sku                      = "${var.vm_os_sku}${var.hyper_v_generation == "V2" ? "-gen2" : ""}"
  vm_os_offer                    = var.vm_os_offer
  authentication_type            = var.authentication_type
  serial_console_password_hash   = var.serial_console_password_hash
  maintenance_mode_password_hash = var.maintenance_mode_password_hash
  tags                           = merge(lookup(var.tags, "resource-group", {}), lookup(var.tags, "all", {}))
  deployment_features            = local.deployment_features
}

//********************** Network Security Group **************************//
module "network_security_group" {
  source              = "../common/network-security-group"
  enable_nsg          = var.enable_nsg
  nsg_id              = var.nsg_id
  resource_group_name = module.common.resource_group_name
  security_group_name = "${module.common.resource_group_name}-nsg"
  location            = module.common.resource_group_location
  security_rules      = var.security_rules
  tags                = merge(lookup(var.tags, "network-security-group", {}), lookup(var.tags, "all", {}))
}

//********************** Networking **************************//
module "vnet" {
  depends_on = [
    module.network_security_group
  ]
  source                       = "../common/vnet"
  deployment_type              = "vmss"
  vnet_name                    = var.vnet_name
  resource_group_name          = module.common.resource_group_name
  existing_vnet_resource_group = var.existing_vnet_resource_group
  location                     = module.common.resource_group_location
  edge_zone                    = local.edge_zone
  address_space                = var.address_space
  subnet_prefixes              = var.subnet_prefixes
  subnet_names                 = [var.frontend_subnet_name, var.backend_subnet_name]
  enable_ipv6                  = var.enable_ipv6
  ipv6_address_space           = var.vnet_ipv6_address_space
  subnet_ipv6_prefixes         = var.subnet_ipv6_prefixes
  nsg_id                       = module.network_security_group.id
  enable_nsg                   = var.enable_nsg
  tags                         = var.tags
}

//********************** Load Balancers **************************//
resource "random_id" "random_id" {
  byte_length = 13
  keepers = {
    rg_id = module.common.resource_group_id
  }
}

resource "azurerm_public_ip_prefix" "public_ip_prefix" {
  count               = local.create_regional_prefix ? 1 : 0
  name                = "${module.common.resource_group_name}-ipprefix"
  location            = module.common.resource_group_location
  resource_group_name = module.common.resource_group_name
  prefix_length       = 30
  tags                = merge(lookup(var.tags, "public-ip-prefix", {}), lookup(var.tags, "all", {}))
}

// Reserve a public IPv4 address pool for VMSS instances, separate from the load balancer prefix.
resource "azurerm_public_ip_prefix" "instance_level" {
  count               = var.instance_public_ip_prefix_mode == "New" && local.edge_zone == null ? 1 : 0
  name                = "${var.vmss_name}-instance-ipprefix"
  location            = module.common.resource_group_location
  resource_group_name = module.common.resource_group_name
  sku                 = "Standard"
  ip_version          = "IPv4"
  prefix_length       = local.instance_public_ip_prefix_length
  zones               = local.instance_public_ip_prefix_zones
  tags                = merge(lookup(var.tags, "public-ip-prefix", {}), lookup(var.tags, "all", {}))
}

# Use a distinct name so regional and Extended Zone resources have different Azure IDs.
resource "azapi_resource" "instance_level_edge" {
  count     = var.instance_public_ip_prefix_mode == "New" && local.edge_zone != null ? 1 : 0
  type      = "Microsoft.Network/publicIPPrefixes@2024-05-01"
  name      = "${var.vmss_name}-ipprefix-edge"
  parent_id = module.common.resource_group_id
  location  = module.common.resource_group_location
  tags      = merge(lookup(var.tags, "public-ip-prefix", {}), lookup(var.tags, "all", {}))

  body = {
    extendedLocation = {
      name = local.edge_zone
      type = "EdgeZone"
    }
    sku = {
      name = "Standard"
      tier = "Regional"
    }
    properties = {
      publicIPAddressVersion = "IPv4"
      prefixLength           = local.instance_public_ip_prefix_length
    }
  }

  replace_triggers_external_values = [local.edge_zone, local.instance_public_ip_prefix_length]
  response_export_values           = ["properties.ipPrefix"]
}

# AzureRM 4.73 does not expose prefix placement. AzAPI owns edge prefix creation.
resource "azapi_resource" "public_ip_prefix_edge" {
  count     = local.create_extended_zone_prefix ? 1 : 0
  type      = "Microsoft.Network/publicIPPrefixes@2024-05-01"
  name      = "${module.common.resource_group_name}-ipprefix"
  parent_id = module.common.resource_group_id
  location  = module.common.resource_group_location
  tags      = merge(lookup(var.tags, "public-ip-prefix", {}), lookup(var.tags, "all", {}))

  body = {
    extendedLocation = {
      name = local.edge_zone
      type = "EdgeZone"
    }
    sku = {
      name = "Standard"
      tier = "Regional"
    }
    properties = {
      publicIPAddressVersion = "IPv4"
      prefixLength           = 30
    }
  }

  # Placement changes require replacement, not an in-place relocation request.
  replace_triggers_external_values = [local.edge_zone]
}

resource "azurerm_public_ip" "public_ip_lb" {
  count               = local.create_frontend_lb ? 1 : 0
  name                = "${var.vmss_name}-app-1"
  location            = module.common.resource_group_location
  edge_zone           = local.edge_zone
  resource_group_name = module.common.resource_group_name
  allocation_method   = module.vnet.allocation_method
  sku                 = var.sku
  domain_name_label   = "${lower(var.vmss_name)}-${random_id.random_id.hex}"
  public_ip_prefix_id = local.public_ip_prefix_id
  tags                = merge(lookup(var.tags, "public-ip", {}), lookup(var.tags, "all", {}))
}

resource "azurerm_public_ip" "public_ip_lb_v6" {
  count               = var.enable_ipv6 && local.create_frontend_lb ? 1 : 0
  name                = "${var.vmss_name}-app-1-v6"
  location            = module.common.resource_group_location
  edge_zone           = local.edge_zone
  resource_group_name = module.common.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  ip_version          = "IPv6"
  domain_name_label   = "${lower(var.vmss_name)}-v6-${random_id.random_id.hex}"
  tags                = merge(lookup(var.tags, "public-ip", {}), lookup(var.tags, "all", {}))
}

resource "azurerm_lb" "frontend_lb" {
  depends_on = [
    azurerm_public_ip.public_ip_lb,
    azurerm_public_ip.public_ip_lb_v6
  ]
  count               = local.create_frontend_lb ? 1 : 0
  name                = "frontend-lb"
  location            = module.common.resource_group_location
  edge_zone           = local.edge_zone
  resource_group_name = module.common.resource_group_name
  sku                 = var.sku

  frontend_ip_configuration {
    name                 = "${var.vmss_name}-app-1"
    public_ip_address_id = azurerm_public_ip.public_ip_lb[0].id
  }

  dynamic "frontend_ip_configuration" {
    for_each = var.enable_ipv6 ? [1] : []
    content {
      name                 = "${var.vmss_name}-app-1-v6"
      public_ip_address_id = azurerm_public_ip.public_ip_lb_v6[0].id
    }
  }

  tags = merge(lookup(var.tags, "load-balancer", {}), lookup(var.tags, "all", {}))
}

resource "azurerm_lb_backend_address_pool" "frontend_lb_pool" {
  count           = local.create_frontend_lb ? 1 : 0
  loadbalancer_id = azurerm_lb.frontend_lb[0].id
  name            = "${var.vmss_name}-app-1"
}

resource "azurerm_lb_backend_address_pool" "frontend_lb_pool_v6" {
  count           = var.enable_ipv6 && local.create_frontend_lb ? 1 : 0
  loadbalancer_id = azurerm_lb.frontend_lb[0].id
  name            = "${var.vmss_name}-app-1-v6"
}

resource "azurerm_lb" "backend_lb" {
  count               = local.create_backend_lb ? 1 : 0
  name                = "backend-lb"
  location            = module.common.resource_group_location
  edge_zone           = local.edge_zone
  resource_group_name = module.common.resource_group_name
  sku                 = var.sku
  frontend_ip_configuration {
    name                          = "backend-lb"
    subnet_id                     = module.vnet.subnets[1]
    private_ip_address_allocation = module.vnet.allocation_method
    private_ip_address            = cidrhost(module.vnet.subnet_prefixes[1], var.backend_lb_IP_address)
  }

  dynamic "frontend_ip_configuration" {
    for_each = var.enable_ipv6 ? [1] : []
    content {
      name                          = "backend-lb-v6"
      subnet_id                     = module.vnet.subnets[1]
      private_ip_address_version    = "IPv6"
      private_ip_address_allocation = var.backend_lb_ipv6_address != "" ? "Static" : "Dynamic"
      private_ip_address            = var.backend_lb_ipv6_address != "" ? var.backend_lb_ipv6_address : null
    }
  }

  tags = merge(lookup(var.tags, "load-balancer", {}), lookup(var.tags, "all", {}))
}

resource "azurerm_lb_backend_address_pool" "backend_lb_pool" {
  count           = local.create_backend_lb ? 1 : 0
  name            = "backend-lb-pool"
  loadbalancer_id = azurerm_lb.backend_lb[0].id
}

resource "azurerm_lb_backend_address_pool" "backend_lb_pool_v6" {
  count           = var.enable_ipv6 && local.create_backend_lb ? 1 : 0
  name            = "backend-lb-pool-v6"
  loadbalancer_id = azurerm_lb.backend_lb[0].id
}

resource "azurerm_lb_probe" "azure_lb_healprob" {
  depends_on = [
    azurerm_lb.frontend_lb, azurerm_lb.backend_lb
  ]
  count               = var.deployment_mode == "Standard" ? 2 : (var.deployment_mode == "None" ? 0 : 1)
  loadbalancer_id     = var.deployment_mode == "Standard" ? (count.index == 0 ? azurerm_lb.frontend_lb[0].id : azurerm_lb.backend_lb[0].id) : (var.deployment_mode == "External" ? azurerm_lb.frontend_lb[0].id : azurerm_lb.backend_lb[0].id)
  name                = var.deployment_mode == "Standard" ? (count.index == 0 ? "${var.vmss_name}-app-1" : "backend-lb") : (var.deployment_mode == "External" ? "${var.vmss_name}-app-1" : "backend-lb")
  protocol            = var.lb_probe_protocol
  port                = var.lb_probe_port
  interval_in_seconds = var.lb_probe_interval
  number_of_probes    = var.lb_probe_unhealthy_threshold
}

resource "azurerm_lb_probe" "azure_lb_healprob_v6_external" {
  count               = var.enable_ipv6 && local.create_frontend_lb ? 1 : 0
  loadbalancer_id     = azurerm_lb.frontend_lb[0].id
  name                = "${var.vmss_name}-app-1-v6"
  protocol            = "Tcp"
  port                = 8117
  interval_in_seconds = 5
  number_of_probes    = 2
}

resource "azurerm_lb_probe" "azure_lb_healprob_v6_internal" {
  count               = var.enable_ipv6 && local.create_backend_lb ? 1 : 0
  loadbalancer_id     = azurerm_lb.backend_lb[0].id
  name                = "backend-lb-v6"
  protocol            = "Tcp"
  port                = 8117
  interval_in_seconds = 5
  number_of_probes    = 2
}

// Standard deployment
resource "azurerm_lb_rule" "lbnatrule_standard" {
  depends_on = [
    azurerm_lb.frontend_lb[0], azurerm_lb_probe.azure_lb_healprob, azurerm_lb.backend_lb[0]
  ]
  count                          = var.deployment_mode == "Standard" ? 2 : 0
  loadbalancer_id                = count.index == 0 ? azurerm_lb.frontend_lb[0].id : azurerm_lb.backend_lb[0].id
  name                           = count.index == 0 ? "${var.vmss_name}-app-1" : "backend-lb"
  protocol                       = count.index == 0 ? "Tcp" : "All"
  frontend_port                  = count.index == 0 ? var.frontend_port : "0"
  backend_port                   = count.index == 0 ? var.backend_port : "0"
  backend_address_pool_ids       = count.index == 0 ? [azurerm_lb_backend_address_pool.frontend_lb_pool[0].id] : [azurerm_lb_backend_address_pool.backend_lb_pool[0].id]
  frontend_ip_configuration_name = count.index == 0 ? azurerm_lb.frontend_lb[0].frontend_ip_configuration[0].name : azurerm_lb.backend_lb[0].frontend_ip_configuration[0].name
  probe_id                       = azurerm_lb_probe.azure_lb_healprob[count.index].id
  load_distribution              = count.index == 0 ? var.frontend_load_distribution : var.backend_load_distribution
  floating_ip_enabled            = var.enable_floating_ip
}

resource "azurerm_lb_rule" "lbnatrule_standard_v6" {
  depends_on = [
    azurerm_lb.frontend_lb[0], azurerm_lb_probe.azure_lb_healprob_v6_external, azurerm_lb.backend_lb[0], azurerm_lb_probe.azure_lb_healprob_v6_internal
  ]
  count                          = var.enable_ipv6 && var.deployment_mode == "Standard" ? 2 : 0
  loadbalancer_id                = count.index == 0 ? azurerm_lb.frontend_lb[0].id : azurerm_lb.backend_lb[0].id
  name                           = count.index == 0 ? "${var.vmss_name}-app-1-v6" : "backend-lb-v6"
  protocol                       = count.index == 0 ? "Tcp" : "All"
  frontend_port                  = count.index == 0 ? var.frontend_port : "0"
  backend_port                   = count.index == 0 ? var.backend_port : "0"
  backend_address_pool_ids       = count.index == 0 ? [azurerm_lb_backend_address_pool.frontend_lb_pool_v6[0].id] : [azurerm_lb_backend_address_pool.backend_lb_pool_v6[0].id]
  frontend_ip_configuration_name = count.index == 0 ? azurerm_lb.frontend_lb[0].frontend_ip_configuration[1].name : azurerm_lb.backend_lb[0].frontend_ip_configuration[1].name
  probe_id                       = count.index == 0 ? azurerm_lb_probe.azure_lb_healprob_v6_external[0].id : azurerm_lb_probe.azure_lb_healprob_v6_internal[0].id
  load_distribution              = count.index == 0 ? var.frontend_load_distribution : var.backend_load_distribution
  floating_ip_enabled            = var.enable_floating_ip
  disable_outbound_snat          = true
}

// External deployment
resource "azurerm_lb_rule" "lbnatrule_external" {
  depends_on = [
    azurerm_lb.frontend_lb[0], azurerm_lb_probe.azure_lb_healprob
  ]
  count                          = var.deployment_mode == "External" ? 1 : 0
  loadbalancer_id                = azurerm_lb.frontend_lb[0].id
  name                           = "${var.vmss_name}-app-1"
  protocol                       = "Tcp"
  frontend_port                  = var.frontend_port
  backend_port                   = var.backend_port
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.frontend_lb_pool[0].id]
  frontend_ip_configuration_name = azurerm_lb.frontend_lb[0].frontend_ip_configuration[0].name
  probe_id                       = azurerm_lb_probe.azure_lb_healprob[0].id
  load_distribution              = var.frontend_load_distribution
  floating_ip_enabled            = var.enable_floating_ip
}

resource "azurerm_lb_rule" "lbnatrule_external_v6" {
  depends_on = [
    azurerm_lb.frontend_lb[0], azurerm_lb_probe.azure_lb_healprob_v6_external
  ]
  count                          = var.enable_ipv6 && var.deployment_mode == "External" ? 1 : 0
  loadbalancer_id                = azurerm_lb.frontend_lb[0].id
  name                           = "${var.vmss_name}-app-1-v6"
  protocol                       = "Tcp"
  frontend_port                  = var.frontend_port
  backend_port                   = var.backend_port
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.frontend_lb_pool_v6[0].id]
  frontend_ip_configuration_name = azurerm_lb.frontend_lb[0].frontend_ip_configuration[1].name
  probe_id                       = azurerm_lb_probe.azure_lb_healprob_v6_external[0].id
  load_distribution              = var.frontend_load_distribution
  floating_ip_enabled            = var.enable_floating_ip
  disable_outbound_snat          = true
}

resource "azurerm_lb_outbound_rule" "outbound_rule_v6" {
  count                    = var.enable_ipv6 && local.create_frontend_lb ? 1 : 0
  name                     = "egress-v6"
  loadbalancer_id          = azurerm_lb.frontend_lb[0].id
  protocol                 = "All"
  allocated_outbound_ports = var.ipv6_allocated_outbound_ports
  backend_address_pool_id  = azurerm_lb_backend_address_pool.frontend_lb_pool_v6[0].id

  frontend_ip_configuration {
    name = azurerm_lb.frontend_lb[0].frontend_ip_configuration[1].name
  }
}

// Internal deployment
resource "azurerm_lb_rule" "lbnatrule_internal" {
  depends_on = [
    azurerm_lb_probe.azure_lb_healprob, azurerm_lb.backend_lb[0]
  ]
  count                          = var.deployment_mode == "Internal" ? 1 : 0
  loadbalancer_id                = azurerm_lb.backend_lb[0].id
  name                           = "backend-lb"
  protocol                       = "All"
  frontend_port                  = "0"
  backend_port                   = "0"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.backend_lb_pool[0].id]
  frontend_ip_configuration_name = azurerm_lb.backend_lb[0].frontend_ip_configuration[0].name
  probe_id                       = azurerm_lb_probe.azure_lb_healprob[0].id
  load_distribution              = var.backend_load_distribution
  floating_ip_enabled            = var.enable_floating_ip
}

resource "azurerm_lb_rule" "lbnatrule_internal_v6" {
  depends_on = [
    azurerm_lb.backend_lb[0], azurerm_lb_probe.azure_lb_healprob_v6_internal
  ]
  count                          = var.enable_ipv6 && var.deployment_mode == "Internal" ? 1 : 0
  loadbalancer_id                = azurerm_lb.backend_lb[0].id
  name                           = "backend-lb-v6"
  protocol                       = "All"
  frontend_port                  = "0"
  backend_port                   = "0"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.backend_lb_pool_v6[0].id]
  frontend_ip_configuration_name = azurerm_lb.backend_lb[0].frontend_ip_configuration[1].name
  probe_id                       = azurerm_lb_probe.azure_lb_healprob_v6_internal[0].id
  load_distribution              = var.backend_load_distribution
  floating_ip_enabled            = var.enable_floating_ip
  disable_outbound_snat          = true
}

//********************** Storage accounts **************************//
module "vm_boot_diagnostics_storage" {
  source                                       = "../common/storage-account"
  storage_account_deployment_mode              = local.storage_account_deployment_mode
  existing_storage_account_name                = var.existing_storage_account_name
  existing_storage_account_resource_group_name = var.existing_storage_account_resource_group_name
  resource_group_name                          = module.common.resource_group_name
  location                                     = module.common.resource_group_location
  add_storage_account_ip_rules                 = var.add_storage_account_ip_rules
  storage_account_additional_ips               = var.storage_account_additional_ips
  tags                                         = merge(lookup(var.tags, "storage-account", {}), lookup(var.tags, "all", {}))
}

//********************** Virtual Machines **************************//
module "custom_image" {
  source               = "../common/custom-image"
  source_image_vhd_uri = var.source_image_vhd_uri
  hyper_v_generation   = var.hyper_v_generation
  resource_group_name  = module.common.resource_group_name
  location             = module.common.resource_group_location
  storage_type         = module.common.os_disk_type
  tags                 = merge(lookup(var.tags, "custom-image", {}), lookup(var.tags, "all", {}))
}

// Keep existing Uniform state when the count index is introduced.
moved {
  from = azurerm_linux_virtual_machine_scale_set.vmss
  to   = azurerm_linux_virtual_machine_scale_set.vmss[0]
}

resource "azurerm_linux_virtual_machine_scale_set" "vmss" {
  count = local.is_flexible ? 0 : 1
  depends_on = [
    // The instances read the SIC key at first boot, so the identity role must already exist
    module.key_vault,
    azurerm_lb_backend_address_pool.frontend_lb_pool_v6,
    azurerm_lb_backend_address_pool.backend_lb_pool_v6
  ]
  name                = var.vmss_name
  location            = module.common.resource_group_location
  edge_zone           = local.edge_zone
  resource_group_name = module.common.resource_group_name
  sku                 = module.common.vm_size
  instances           = local.number_of_vm_instances
  overprovision       = false
  zones               = local.vmss_zones

  encryption_at_host_enabled = var.encryption_at_host_enabled

  dynamic "identity" {
    for_each = (var.enable_custom_metrics || length(local.user_assigned_identity_ids) > 0) ? [1] : []
    content {
      type = (
        var.enable_custom_metrics && length(local.user_assigned_identity_ids) > 0 ? "SystemAssigned, UserAssigned" :
        var.enable_custom_metrics ? "SystemAssigned" :
        "UserAssigned"
      )
      identity_ids = length(local.user_assigned_identity_ids) > 0 ? local.user_assigned_identity_ids : null
    }
  }

  dynamic "source_image_reference" {
    for_each = module.custom_image.create_custom_image ? [] : [1]
    content {
      publisher = module.common.publisher
      offer     = module.common.vm_os_offer
      sku       = module.common.vm_os_sku
      version   = module.common.vm_os_version
    }
  }

  source_image_id = module.custom_image.id

  os_disk {
    disk_size_gb         = module.common.disk_size
    caching              = module.common.storage_os_disk_caching
    storage_account_type = module.common.os_disk_type
  }

  dynamic "plan" {
    for_each = module.custom_image.create_custom_image ? [] : [1]
    content {
      name      = module.common.vm_os_sku
      publisher = module.common.publisher
      product   = module.common.vm_os_offer
    }
  }

  computer_name_prefix = lower(var.vmss_name)
  admin_username       = module.common.admin_username
  admin_password       = module.common.admin_password
  custom_data          = local.vmss_custom_data

  disable_password_authentication = module.common.SSH_authentication_type_condition

  dynamic "admin_ssh_key" {
    for_each = module.common.SSH_authentication_type_condition ? [1] : []
    content {
      public_key = var.admin_SSH_key
      username   = "notused"
    }
  }


  dynamic "boot_diagnostics" {
    for_each = local.edge_zone == null ? [1] : []
    content {
      storage_account_uri = module.vm_boot_diagnostics_storage.storage_account_primary_blob_endpoint
    }
  }

  upgrade_mode = "Manual"

  network_interface {
    name                          = "eth0"
    primary                       = true
    enable_ip_forwarding          = true
    enable_accelerated_networking = true
    ip_configuration {
      name      = "ipconfig1"
      subnet_id = module.vnet.subnets[0]
      load_balancer_backend_address_pool_ids = local.create_frontend_lb ? [azurerm_lb_backend_address_pool.frontend_lb_pool[0].id] : (
        length(var.frontend_lb_pool_ids) > 0 ? var.frontend_lb_pool_ids : null
      )
      primary = true
      dynamic "public_ip_address" {
        for_each = var.instance_level_public_ipv4 ? [1] : []
        content {
          name                    = "${var.vmss_name}-public-ip"
          idle_timeout_in_minutes = 15
          public_ip_prefix_id     = local.instance_public_ip_prefix_id
        }
      }
    }
    dynamic "ip_configuration" {
      for_each = var.enable_ipv6 ? [1] : []
      content {
        name      = "ipconfig1-v6"
        subnet_id = module.vnet.subnets[0]
        load_balancer_backend_address_pool_ids = local.create_frontend_lb ? [azurerm_lb_backend_address_pool.frontend_lb_pool_v6[0].id] : (
          length(var.frontend_lb_pool_v6_ids) > 0 ? var.frontend_lb_pool_v6_ids : null
        )
        primary = false
        version = "IPv6"
      }
    }
  }

  network_interface {
    name                          = "eth1"
    primary                       = false
    enable_ip_forwarding          = true
    enable_accelerated_networking = true
    ip_configuration {
      name      = "ipconfig2"
      subnet_id = module.vnet.subnets[1]
      load_balancer_backend_address_pool_ids = local.create_backend_lb ? [azurerm_lb_backend_address_pool.backend_lb_pool[0].id] : (
        length(var.backend_lb_pool_ids) > 0 ? var.backend_lb_pool_ids : null
      )
      primary = true
    }
    dynamic "ip_configuration" {
      for_each = var.enable_ipv6 ? [1] : []
      content {
        name      = "ipconfig2-v6"
        subnet_id = module.vnet.subnets[1]
        load_balancer_backend_address_pool_ids = local.create_backend_lb ? [azurerm_lb_backend_address_pool.backend_lb_pool_v6[0].id] : (
          length(var.backend_lb_pool_v6_ids) > 0 ? var.backend_lb_pool_v6_ids : null
        )
        primary = false
        version = "IPv6"
      }
    }
  }

  tags = merge(lookup(var.tags, "virtual-machine-scale-set", {}), lookup(var.tags, "all", {}), local.vmss_tags, { LegacyVMNVA = "" })
}

resource "azurerm_monitor_autoscale_setting" "vmss_settings" {
  depends_on          = [azurerm_linux_virtual_machine_scale_set.vmss, azurerm_orchestrated_virtual_machine_scale_set.vmss_flex]
  name                = var.vmss_name
  resource_group_name = module.common.resource_group_name
  location            = module.common.resource_group_location
  target_resource_id  = local.vmss_id

  profile {
    name = "Profile1"

    capacity {
      default = module.common.number_of_vm_instances
      minimum = var.minimum_number_of_vm_instances
      maximum = var.maximum_number_of_vm_instances
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = local.vmss_id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = var.cpu_scale_out_threshold
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }

    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = local.vmss_id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = var.cpu_scale_in_threshold
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }
  }

  notification {
    email {
      send_to_subscription_administrator    = false
      send_to_subscription_co_administrator = false
      custom_emails                         = var.notification_email == "" ? [] : [var.notification_email]
    }
  }

  tags = merge(lookup(var.tags, "autoscale-setting", {}), lookup(var.tags, "all", {}))
}

//********************** Key Vault **************************//
// Holds the SIC key that CME uses for every instance the scale set creates, so it is not kept in
// the VMSS model custom data. Its identity is attached to the scale set.
module "key_vault" {
  count  = var.store_secrets_in_key_vault ? 1 : 0
  source = "../common/key-vault"

  resource_group_name        = module.common.resource_group_name
  location                   = module.common.resource_group_location
  tags                       = merge(lookup(var.tags, "key-vault", {}), lookup(var.tags, "all", {}))
  secret_names               = { sicKey = "sic-key" }
  secret_values              = { sicKey = var.sic_key }
  enable_private_endpoint    = local.key_vault_private
  private_endpoint_subnet_id = local.key_vault_private ? module.vnet.subnets[0] : ""
}

resource "azurerm_role_assignment" "custom_metrics_role_assignment" {
  depends_on         = [azurerm_linux_virtual_machine_scale_set.vmss]
  count              = var.enable_custom_metrics && !local.is_flexible ? 1 : 0
  role_definition_id = join("", ["/subscriptions/", var.subscription_id, "/providers/Microsoft.Authorization/roleDefinitions/", "3913510d-42f4-4e42-8a64-420c390055eb"])
  principal_id       = local.vmss_principal_id
  scope              = module.common.resource_group_id

  lifecycle {
    ignore_changes = [
      role_definition_id, principal_id
    ]
  }
}
