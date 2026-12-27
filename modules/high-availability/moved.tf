// Resources that gained count or for_each keep their existing state.
moved {
  from = azurerm_public_ip.cluster_vip
  to   = azurerm_public_ip.cluster_vip[0]
}

moved {
  from = azurerm_public_ip.public_ip_lb
  to   = azurerm_public_ip.public_ip_lb[0]
}

moved {
  from = azurerm_lb.frontend_lb
  to   = azurerm_lb.frontend_lb[0]
}

moved {
  from = azurerm_lb_backend_address_pool.frontend_lb_pool
  to   = azurerm_lb_backend_address_pool.frontend_lb_pool[0]
}

moved {
  from = azurerm_network_interface_backend_address_pool_association.nic_vip_lb_association
  to   = azurerm_network_interface_backend_address_pool_association.nic_vip_lb_association[0]
}

moved {
  from = azurerm_network_interface_backend_address_pool_association.nic_lb_association
  to   = azurerm_network_interface_backend_address_pool_association.nic_lb_association[0]
}

moved {
  from = azurerm_lb_probe.azure_lb_healprob[0]
  to   = azurerm_lb_probe.azure_lb_healprob["frontend"]
}

moved {
  from = azurerm_lb_probe.azure_lb_healprob[1]
  to   = azurerm_lb_probe.azure_lb_healprob["backend"]
}
