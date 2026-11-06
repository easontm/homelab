include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "truenas" {
  path           = find_in_parent_folders("truenas.hcl")
  merge_strategy = "deep"
}

terraform {
  source = "../../../modules/truenas/identities"
}

inputs = {
  cloudsync_credential_names = { application-backups = "drinkteason-homelab" }
  api_key_names              = ["tf", "tf-readonly"]
  shared_identities = {
    proxmox = { uid = 3000, gid = 3000, password_disabled = false }
    k8s-nfs = { uid = 3001, gid = 3001, password_disabled = true }
  }
}
