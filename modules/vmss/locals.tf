locals {
  module_name    = "vmss_terraform_registry"
  module_version = "1.0.9"
  template_name  = "vmss_terraform_registry${var.enable_ipv6 ? "_dual_stack" : ""}${local.is_flexible ? "_flex" : ""}"

  create_frontend_lb = contains(["Standard", "External"], var.deployment_mode)
  create_backend_lb  = contains(["Standard", "Internal"], var.deployment_mode)

  // Validate that the minimum number of VM instances is at least 0.
  // If not, return an error message.
  validate_number_of_vm_instances_range = var.minimum_number_of_vm_instances >= 0 && var.maximum_number_of_vm_instances >= 0 ? 0 : index("error: The minimum and maximum number of VM instances must be at least 0.")

  // Validate that the maximum number of VM instances is greater than or equal to the minimum number of VM instances.
  // If not, return an error message.
  validate_maximum_number_of_vm_instances = var.maximum_number_of_vm_instances >= var.minimum_number_of_vm_instances ? 0 : index("error: The maximum number of VM instances must be greater than or equal to the minimum number of VM instances.")

  // The number of VM instances should not exceed the maximum allowed.
  // If the provided number of instances exceeds the maximum, use the maximum instead.
  number_of_vm_instances = var.maximum_number_of_vm_instances >= var.number_of_vm_instances ? var.number_of_vm_instances : var.maximum_number_of_vm_instances

  // Validate the number of VM instances against the minimum requirement.
  // If the number of instances is less than the minimum, return an error message.
  validate_number_of_vm_instances = local.number_of_vm_instances >= var.minimum_number_of_vm_instances ? 0 : index("error: The number of VM instances must be at least ${var.minimum_number_of_vm_instances}.")

  management_interface_name  = split("-", var.management_interface)[0]
  management_ip_address_type = split("-", var.management_interface)[1]

  is_flexible = var.orchestration_mode == "Flexible"
  edge_zone   = var.extended_zone == "None" ? null : var.extended_zone

  storage_account_deployment_mode = var.extended_zone == "None" ? var.storage_account_deployment_mode : "None"

  create_public_ip_prefix     = local.create_frontend_lb && var.use_public_ip_prefix && var.create_public_ip_prefix
  create_regional_prefix      = local.create_public_ip_prefix && local.edge_zone == null
  create_extended_zone_prefix = local.create_public_ip_prefix && local.edge_zone != null

  public_ip_prefix_id = !local.create_frontend_lb || !var.use_public_ip_prefix ? null : (
    !var.create_public_ip_prefix ? var.existing_public_ip_prefix_id : (
      local.edge_zone == null ? azurerm_public_ip_prefix.public_ip_prefix[0].id : azapi_resource.public_ip_prefix_edge[0].id
    )
  )

  instance_public_ip_prefix_length = 32 - log(var.instance_public_ip_prefix_address_count, 2)

  instance_public_ip_prefix_id = var.instance_public_ip_prefix_mode == "Existing" ? var.existing_instance_public_ip_prefix_id : (
    var.instance_public_ip_prefix_mode == "New" ? (
      local.edge_zone == null ? azurerm_public_ip_prefix.instance_level[0].id : azapi_resource.instance_level_edge[0].id
    ) : null
  )

  # A multi-zone prefix is zone-redundant across the region, not a VMSS zone subset.
  instance_public_ip_prefix_zones = var.availability_zones_num == "0" ? null : (
    length(local.vmss_zones) == 1 ? local.vmss_zones : [
      for zone in module.common.regions[0].regions_by_name[var.location].zones : tostring(zone)
    ]
  )

  vmss_id = local.is_flexible ? (
    azurerm_orchestrated_virtual_machine_scale_set.vmss_flex[0].id
  ) : azurerm_linux_virtual_machine_scale_set.vmss[0].id

  vmss_name = local.is_flexible ? (
    azurerm_orchestrated_virtual_machine_scale_set.vmss_flex[0].name
  ) : azurerm_linux_virtual_machine_scale_set.vmss[0].name

  vmss_principal_id = var.enable_custom_metrics && !local.is_flexible ? azurerm_linux_virtual_machine_scale_set.vmss[0].identity[0].principal_id : ""

  // The Key Vault identity is user-assigned, so it works on both Uniform and Flexible
  key_vault_private = var.store_secrets_in_key_vault && !var.instance_level_public_ipv4
  user_assigned_identity_ids = concat(
    var.user_assigned_identity_ids,
    var.store_secrets_in_key_vault ? [module.key_vault[0].identity_id] : []
  )

  vmss_zones = var.availability_zones_num == "0" ? null : (
    length(var.availability_zones) == 0 ? [for i in range(1, tonumber(var.availability_zones_num) + 1) : tostring(i)] : var.availability_zones
  )

  // Custom metrics is forced off on Flexible (SystemAssigned identity unsupported there).
  // Reported to CPDiag once, at first boot. To report a new feature, add it here: no CGE or CPDiag change is needed
  deployment_features = {
    orchestrationMode        = var.orchestration_mode
    vnetNewOrExisting        = var.address_space != "" ? "new" : "existing"
    ipStack                  = var.enable_ipv6 ? "dualStack" : "ipv4Only"
    instanceLevelPublicIPv4  = var.instance_level_public_ipv4 ? "yes" : "no"
    publicIPPrefix           = var.instance_public_ip_prefix_mode != "None" ? "yes" : "no"
    createNewIPPrefix        = var.instance_public_ip_prefix_mode == "New" ? "yes" : "no"
    IPv4Length               = var.instance_public_ip_prefix_mode != "None" ? "/${local.instance_public_ip_prefix_length}" : "none"
    frontendLbPublicIPPrefix = local.create_frontend_lb && var.use_public_ip_prefix ? (var.create_public_ip_prefix ? "new" : "existing") : "no"
    floatingIP               = var.enable_floating_ip ? "yes" : "no"
    deploymentMode           = var.deployment_mode
    externalLb               = length(var.frontend_lb_pool_ids) > 0 ? "existing" : "new"
    internalLb               = length(var.backend_lb_pool_ids) > 0 ? "existing" : "new"
    appLoadDistribution      = var.frontend_load_distribution
    ilbLoadDistribution      = var.backend_load_distribution
    deployNewNSG             = var.enable_nsg && var.nsg_id == "" ? "yes" : "no"
    storageAccountDeployMode = local.storage_account_deployment_mode
    addStorageAccountIpRules = var.add_storage_account_ip_rules ? "yes" : "no"
    customMetrics            = (var.enable_custom_metrics && !local.is_flexible) ? "yes" : "no"
    storeSecretsInKeyVault   = var.store_secrets_in_key_vault ? "yes" : "no"
    availabilityZones        = local.vmss_zones == null ? "0" : tostring(length(local.vmss_zones))
    platformFaultDomainCount = tostring(var.platform_fault_domain_count)
    authenticationType       = var.authentication_type == "SSH Public Key" ? "sshPublicKey" : "password"
    mgmtInterface            = var.management_interface
    extendedZone             = local.edge_zone == null ? "no" : "yes"
    vmSize                   = var.vm_size
    diskType                 = module.common.os_disk_type
    diskSizeGB               = var.disk_size
    encryptionAtHost         = var.encryption_at_host_enabled ? "yes" : "no"
    customImage              = var.source_image_vhd_uri != "noCustomUri" ? "yes" : "no"
    bootstrapScript          = var.bootstrap_script != "" ? "yes" : "no"
    instanceCount            = local.number_of_vm_instances
    minInstanceCount         = var.minimum_number_of_vm_instances
    maxInstanceCount         = var.maximum_number_of_vm_instances
  }

  key_vault_variables = var.store_secrets_in_key_vault ? module.key_vault[0].cloud_config_variables : {}

  vmss_custom_data = base64encode(templatefile("${path.module}/cloud-init.sh", {
    installation_type              = module.common.installation_type
    allow_upload_download          = module.common.allow_upload_download
    os_version                     = module.common.os_version
    template_name                  = local.template_name
    module_version                 = module.common.module_version
    template_type                  = "terraform"
    is_blink                       = module.common.is_blink
    bootstrap_script64             = base64encode(var.bootstrap_script)
    location                       = module.common.resource_group_location
    sic_key                        = var.store_secrets_in_key_vault ? "" : var.sic_key
    sic_key_secret_uri             = lookup(local.key_vault_variables, "sicKeySecretUri", "")
    key_vault_private_ip           = lookup(local.key_vault_variables, "keyVaultPrivateIp", "")
    key_vault_identity_client_id   = lookup(local.key_vault_variables, "keyVaultIdentityClientId", "")
    vnet                           = module.vnet.subnet_prefixes[0]
    enable_custom_metrics          = (var.enable_custom_metrics && !local.is_flexible) ? "yes" : "no"
    admin_shell                    = var.admin_shell
    serial_console_password_hash   = var.serial_console_password_hash
    maintenance_mode_password_hash = var.maintenance_mode_password_hash
    set_health_probe               = var.set_static_health_probe
    deployment_features            = module.common.deployment_features
  }))

  # management_interface is eth0-public / eth0-private / eth1-private, never bare "eth0".
  # The VMSS UI collects a management IP only for eth0-private, and the ARM template
  # omits the address tag when that IP is empty.
  vmss_base_tags = local.management_interface_name == "eth0" && local.management_ip_address_type == "private" && var.management_IP != "" ? {
    x-chkp-management           = var.management_name,
    x-chkp-template             = var.configuration_template_name,
    x-chkp-ip-address           = local.management_ip_address_type,
    x-chkp-management-interface = local.management_interface_name,
    x-chkp-management-address   = var.management_IP,
    x-chkp-topology             = "eth0:external,eth1:internal",
    x-chkp-anti-spoofing        = "eth0:false,eth1:false",
    x-chkp-srcImageUri          = var.source_image_vhd_uri,
    x-chkp-ip-version           = var.enable_ipv6 ? "dual-stack" : "ipv4-only"
    } : {
    x-chkp-management           = var.management_name,
    x-chkp-template             = var.configuration_template_name,
    x-chkp-ip-address           = local.management_ip_address_type,
    x-chkp-management-interface = local.management_interface_name,
    x-chkp-topology             = "eth0:external,eth1:internal",
    x-chkp-anti-spoofing        = "eth0:false,eth1:false",
    x-chkp-srcImageUri          = var.source_image_vhd_uri,
    x-chkp-ip-version           = var.enable_ipv6 ? "dual-stack" : "ipv4-only"
  }

  // x-chkp-orchestration-mode is CME's Flexible-detection signal; CME falls
  // back to Uniform for any value other than "Flexible" (including absent).
  vmss_tags = merge(local.vmss_base_tags, {
    x-chkp-orchestration-mode = local.is_flexible ? "Flexible" : "Uniform"
  })
}
