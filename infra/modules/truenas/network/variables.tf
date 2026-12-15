variable "network" {
  type = object({
    hostname    = string
    domain      = string
    ipv4gateway = string
    nameserver1 = string
    nameserver2 = string
    nameserver3 = string
    service_announcement = optional(object({
      mdns    = bool
      netbios = bool
      wsd     = bool
    }), { mdns = true, netbios = true, wsd = true })
  })
}

variable "vlans" {
  type = map(object({
    tag       = number
    parent    = string
    ipv4_dhcp = optional(bool, false)
    ipv6_auto = optional(bool, false)
  }))
}

variable "bridges" {
  type = map(object({
    vlan            = string
    address         = string
    netmask         = number
    ipv4_dhcp       = optional(bool, false)
    ipv6_auto       = optional(bool, false)
    stp             = optional(bool, true)
    enable_learning = optional(bool, true)
  }))
}

variable "physical_interface_names" {
  description = "Existing physical NIC names on the target appliance."
  type        = set(string)
}

variable "management_bridge_name" {
  type = string
  validation {
    condition     = contains(keys(var.bridges), var.management_bridge_name)
    error_message = "The management bridge must be a configured bridge."
  }
}

variable "storage_bridge_name" {
  type = string
  validation {
    condition     = contains(keys(var.bridges), var.storage_bridge_name)
    error_message = "The storage bridge must be a configured bridge."
  }
}

variable "lan_interface_name" {
  type = string
  validation {
    condition     = contains(var.physical_interface_names, var.lan_interface_name)
    error_message = "The LAN NIC must be one of physical_interface_names."
  }
}
