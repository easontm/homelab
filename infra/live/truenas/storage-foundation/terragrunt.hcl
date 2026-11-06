include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "truenas" {
  path           = find_in_parent_folders("truenas.hcl")
  merge_strategy = "deep"
}

terraform {
  source = "../../../modules/truenas/storage-foundation"
}

# Mocks support static checks only. Plans require adopted upstream outputs.
dependency "identities" {
  config_path                             = "../identities"
  mock_outputs_allowed_terraform_commands = ["validate", "render"]
  mock_outputs = {
    identities = {
      proxmox = { uid = 3000, gid = 3000 }
      k8s-nfs = { uid = 3001, gid = 3001 }
    }
  }
}

inputs = {
  pool_name = "volume1"
  level1_datasets = {
    proxmox = {
      name = "proxmox"
      permissions = {
        uid  = dependency.identities.outputs.identities["proxmox"].uid
        gid  = dependency.identities.outputs.identities["proxmox"].gid
        mode = "0775"
      }
    }
  }
  level2_datasets = {
    k8s = {
      name        = "proxmox/k8s"
      permissions = { uid = 0, gid = 0, mode = "0755" }
    }
  }
  level3_datasets = {
    nfs = {
      name = "proxmox/k8s/nfs"
      permissions = {
        uid  = dependency.identities.outputs.identities["k8s-nfs"].uid
        gid  = dependency.identities.outputs.identities["k8s-nfs"].gid
        mode = "0755"
      }
      snapshot_policy = {
        recursive        = true
        exclude_children = ["scan"]
        enabled          = true
        allow_empty      = true
        lifetime_value   = 2
        lifetime_unit    = "WEEK"
        naming_schema    = "auto-%Y-%m-%d_%H-%M"
        schedule         = { minute = "0", hour = "0", dom = "*", month = "*", dow = "*" }
      }
    }
  }
}
