include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "truenas" {
  path           = find_in_parent_folders("truenas.hcl")
  merge_strategy = "deep"
}

terraform {
  source = "../../../modules/truenas/network"
}

inputs = {
  physical_interface_names = ["enp3s0", "enp4s0"]
  management_bridge_name   = "br10"
  storage_bridge_name      = "br20"
  lan_interface_name       = "enp3s0"
  network = {
    hostname    = "truenas"
    domain      = "local"
    ipv4gateway = "10.10.10.1"
    nameserver1 = "10.10.10.1"
    nameserver2 = "8.8.8.8"
    nameserver3 = "1.1.1.1"
  }
  vlans = {
    vlan10 = { tag = 10, parent = "enp4s0" }
    vlan20 = { tag = 20, parent = "enp4s0" }
  }
  bridges = {
    br10 = { vlan = "vlan10", address = "10.10.10.2", netmask = 24 }
    br20 = { vlan = "vlan20", address = "10.10.20.2", netmask = 24 }
  }
}
