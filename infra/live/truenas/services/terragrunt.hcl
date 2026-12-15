include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "truenas" {
  path           = find_in_parent_folders("truenas.hcl")
  merge_strategy = "deep"
}

terraform {
  source = "../../../modules/truenas/services"
}

# Mocks support static checks only. Never plan/apply with substitute addresses.
dependency "network" {
  config_path                             = "../network"
  mock_outputs_allowed_terraform_commands = ["validate", "render"]
  mock_outputs = {
    hostname        = "truenas"
    storage_address = "10.10.20.2"
    lan_address     = "192.168.1.4"
  }
}

dependency "talos" {
  config_path = "../../proxmox/talos"

  mock_outputs = {
    iscsi_initiators = {}
  }

  mock_outputs_allowed_terraform_commands = [
    "validate", "render", "plan", "apply",
  ]

  mock_outputs_merge_strategy_with_state = "shallow"
}

inputs = {
  nfs_config = {
    bindip    = [dependency.network.outputs.storage_address]
    protocols = ["NFSV4"]
    # Preserve TrueNAS-managed thread sizing; the provider represents it as 0.
    servers   = 0
  }
  smb_config = {
    bindip      = [dependency.network.outputs.lan_address, dependency.network.outputs.storage_address]
    netbiosname = dependency.network.outputs.hostname
  }
  iscsi_global = { basename = "iqn.2005-10.org.freenas.ctl", listen_port = 3260 }
  iscsi_portal = { comment = "proxmox-iscsi-1", listen_ips = ["0.0.0.0"] }
  iscsi_initiators = concat(
    [
      {
        comment    = "proxmox-iscsi-1"
        initiators = []
      },
    ],
    length(dependency.talos.outputs.iscsi_initiators) > 0 ? [
      {
        comment    = "Talos"
        initiators = values(dependency.talos.outputs.iscsi_initiators)
      },
    ] : [],
  )
  services = {
    nfs         = { enabled = true, running = true }
    cifs        = { enabled = true, running = true }
    iscsitarget = { enabled = true, running = true }
  }
}
