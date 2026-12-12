resource "truenas_group" "shared" {
  for_each = var.shared_identities

  name = each.key
  gid  = each.value.gid
  smb  = each.value.group_smb
  # Leave users unset. Each user's primary/supplemental membership is owned
  # by its user resource; group-level membership writes would compete.

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_user" "shared" {
  for_each = var.shared_identities

  username             = each.key
  full_name            = coalesce(each.value.full_name, each.key)
  uid                  = each.value.uid
  group                = truenas_group.shared[each.key].id
  groups               = each.value.groups
  password_disabled    = each.value.password_disabled
  home                 = each.value.home
  shell                = each.value.shell
  smb                  = each.value.smb
  ssh_password_enabled = each.value.ssh_password_enabled
  # The provider's password argument is write-only; omitted entries preserve credentials.
  password            = lookup(var.shared_identity_passwords, each.key, null)
  password_wo_version = each.value.password_wo_version

  lifecycle {
    prevent_destroy = true
  }
}

# Observe caller-selected existing cloud credentials.
# Do not synthesize desired credential settings from masked API responses.
data "truenas_cloudsync_credentials" "existing" {
  for_each = var.cloudsync_credential_names
  name     = each.value
}
