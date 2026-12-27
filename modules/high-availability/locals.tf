locals {
  module_name    = "high_availability_terraform_registry"
  module_version = "1.0.9"
  extended_zone_region_map = {
    "losangeles" = ["westus"]
    "perth"      = ["australiaeast"]
  }

  # Determine if Availability Set should be created
  availability_set_condition = var.availability_type == "Availability Set" && var.extended_zone == "None"

  # Extended zone configuration
  edge_zone                       = var.extended_zone != "None" ? var.extended_zone : null
  storage_account_deployment_mode = var.extended_zone == "None" ? var.storage_account_deployment_mode : "None"

  # Mirrors the vnet submodule: subnets are created only when an address space is given.
  create_new_vnet = var.address_space != ""

  # Everything below iterates this list, so exposing eth3+ later is a change to this line only.
  additional_nic_indexes = var.deploy_additional_nic ? [2] : []
  public_ip_count        = length(var.vips_names) + 4 + length(local.additional_nic_indexes)
  additional_nics = {
    for eth_index in local.additional_nic_indexes : "eth${eth_index}" => {
      eth_index     = eth_index
      subnet_name   = var.additional_subnet_name
      subnet_prefix = var.additional_subnet_prefix
      start_address = var.additional_subnet_start_address
    }
  }

  member_additional_nics = merge([
    for eth_key, nic in local.additional_nics : {
      for member in [1, 2] : "${member}-${eth_key}" => merge(nic, {
        eth_key = eth_key
        member  = member
      })
    }
  ]...)

  additional_subnet_ids = {
    for eth_key, nic in local.additional_nics : eth_key => (
      local.create_new_vnet ? azurerm_subnet.additional[eth_key].id : data.azurerm_subnet.additional_existing[eth_key].id
    )
  }

  # On an existing vNet the real subnet prefix wins and additional_subnet_prefix is ignored, as for subnet1/2.
  additional_subnet_prefixes = {
    for eth_key, nic in local.additional_nics : eth_key => (
      local.create_new_vnet ? nic.subnet_prefix : data.azurerm_subnet.additional_existing[eth_key].address_prefixes[0]
    )
  }

  member_additional_nic_ids = {
    for member in [1, 2] : member => [
      for eth_index in local.additional_nic_indexes :
      azurerm_network_interface.additional["${member}-eth${eth_index}"].id
    ]
  }

  eth0_vips = [
    for index in range(var.enable_cluster_vips ? 1 + length(var.vips_names) : 0) : {
      name     = index == 0 ? "cluster-vip" : "cluster-vip-${index}"
      addr     = cidrhost(module.vnet.subnet_prefixes[0], var.frontend_private_ip_start_host + 2 + index)
      pip_name = index == 0 ? var.cluster_name : var.vips_names[index - 1]
    }
  ]

  # Cross-repo contract: keys must match the ARM template and CGE's get_additional_cluster_vips.
  additional_cluster_vips = var.enable_cluster_vips ? jsonencode({
    for eth_key, nic in local.additional_nics : eth_key => [
      {
        name             = "cluster-vip-${eth_key}"
        privateIPAddress = cidrhost(local.additional_subnet_prefixes[eth_key], nic.start_address + 2)
        publicIPAddress  = "${var.cluster_name}-${eth_key}"
      }
    ]
  }) : ""

  bootstrap_vips = join(", ", [
    for v in local.eth0_vips :
    "{\"name\": \"${v.name}\", \"privateIPAddress\": \"${v.addr}\", \"publicIPAddress\": \"${v.pip_name}\"}"
  ])

  // Reported to CPDiag once, at first boot. To report a new feature, add it here: no CGE or CPDiag change is needed.
  // Names match the ARM template.
  deployment_features = {
    vnetNewOrExisting          = local.create_new_vnet ? "new" : "existing"
    floatingIP                 = var.enable_floating_ip ? "yes" : "no"
    deployPublicIPs            = var.enable_public_ips ? "yes" : "no"
    deployExternalLoadBalancer = var.enable_external_lb ? "yes" : "no"
    VipsNumber                 = tostring(var.enable_cluster_vips ? 1 + length(var.vips_names) : 0)
    publicIPPrefix             = var.use_public_ip_prefix ? "yes" : "no"
    createNewIPPrefix          = var.use_public_ip_prefix && var.create_public_ip_prefix ? "yes" : "no"
    deployAdditionalNic        = var.deploy_additional_nic ? "yes" : "no"
    deployNewNSG               = var.nsg_id == "" ? "yes" : "no"
    availabilityZones          = tostring(var.availability_type == "Availability Zone" ? length(var.availability_zones) : 0)
    storageAccountDeployMode   = local.storage_account_deployment_mode
    addStorageAccountIpRules   = var.add_storage_account_ip_rules ? "yes" : "no"
    customMetrics              = var.enable_custom_metrics ? "yes" : "no"
    authenticationType         = var.authentication_type == "SSH Public Key" ? "sshPublicKey" : "password"
    extendedZone               = local.edge_zone == null ? "no" : "yes"
    vmSize                     = var.vm_size
    diskType                   = module.common.os_disk_type
    diskSizeGB                 = var.disk_size
    customImage                = var.source_image_vhd_uri != "noCustomUri" ? "yes" : "no"
    bootstrapScript            = var.bootstrap_script != "" ? "yes" : "no"
  }

  cloud_init = templatefile("${path.module}/cloud-init.sh", {
    enable_cluster_vips            = var.enable_cluster_vips
    bootstrap_vips                 = local.bootstrap_vips
    deploy_additional_nic          = var.deploy_additional_nic
    additional_cluster_vips        = local.additional_cluster_vips
    installation_type              = module.common.installation_type
    allow_upload_download          = module.common.allow_upload_download
    os_version                     = module.common.os_version
    module_name                    = module.common.module_name
    module_version                 = module.common.module_version
    template_type                  = "terraform"
    is_blink                       = module.common.is_blink
    bootstrap_script64             = base64encode(var.bootstrap_script)
    location                       = module.common.resource_group_location
    sic_key                        = var.sic_key
    tenant_id                      = var.tenant_id
    virtual_network                = module.vnet.name
    cluster_name                   = var.cluster_name
    external_private_addresses     = try(local.eth0_vips[0].addr, "")
    enable_custom_metrics          = var.enable_custom_metrics ? "yes" : "no"
    admin_shell                    = var.admin_shell
    serial_console_password_hash   = var.serial_console_password_hash
    maintenance_mode_password_hash = var.maintenance_mode_password_hash
    deployment_features            = module.common.deployment_features
  })
}
