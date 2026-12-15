output "management_address" {
  value = truenas_network_interface.bridge[var.management_bridge_name].aliases[0].address
}

output "storage_address" {
  value = truenas_network_interface.bridge[var.storage_bridge_name].aliases[0].address
}

output "hostname" {
  value = truenas_network_config.this.hostname
}

output "lan_address" {
  value = data.truenas_network_interface.physical[var.lan_interface_name].aliases[0].address
}
