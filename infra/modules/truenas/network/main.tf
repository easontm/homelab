# Provider 1.5.13 rejects PHYSICAL in its resource configuration validator.
# Keep physical NICs as lookups while managing their VLANs/bridges as resources.
data "truenas_network_interface" "physical" {
  for_each = var.physical_interface_names
  name     = each.value
}

resource "truenas_network_interface" "vlan" {
  for_each = var.vlans

  name                  = each.key
  type                  = "VLAN"
  vlan_parent_interface = data.truenas_network_interface.physical[each.value.parent].name
  vlan_tag              = each.value.tag
  aliases               = []
  ipv4_dhcp             = each.value.ipv4_dhcp
  ipv6_auto             = each.value.ipv6_auto

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_network_interface" "bridge" {
  for_each = var.bridges

  name            = each.key
  type            = "BRIDGE"
  bridge_members  = [truenas_network_interface.vlan[each.value.vlan].name]
  ipv4_dhcp       = each.value.ipv4_dhcp
  ipv6_auto       = each.value.ipv6_auto
  stp             = each.value.stp
  enable_learning = each.value.enable_learning
  aliases = [{
    address = each.value.address
    netmask = each.value.netmask
    type    = "INET"
  }]

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_network_config" "this" {
  hostname             = var.network.hostname
  domain               = var.network.domain
  ipv4gateway          = var.network.ipv4gateway
  nameserver1          = var.network.nameserver1
  nameserver2          = var.network.nameserver2
  nameserver3          = var.network.nameserver3
  service_announcement = var.network.service_announcement

  lifecycle {
    prevent_destroy = true
  }
}
