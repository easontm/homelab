resource "truenas_service" "this" {
  for_each = var.services

  name    = each.key
  enabled = each.value.enabled
  running = each.value.running

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_nfs_config" "this" {
  bindip            = var.nfs_config.bindip
  protocols         = var.nfs_config.protocols
  servers           = var.nfs_config.servers
  allow_nonroot     = var.nfs_config.allow_nonroot
  userd_manage_gids = var.nfs_config.userd_manage_gids
  v4_krb            = var.nfs_config.v4_krb

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_smb_config" "this" {
  bindip       = var.smb_config.bindip
  netbiosname  = var.smb_config.netbiosname
  workgroup    = var.smb_config.workgroup
  description  = var.smb_config.description
  encryption   = var.smb_config.encryption
  guest        = var.smb_config.guest
  unixcharset  = var.smb_config.unixcharset
  ntlmv1_auth  = var.smb_config.ntlmv1_auth
  multichannel = var.smb_config.multichannel
  # minimum_protocol, search_protocols and stateful_failover are not writable
  # on the audited 25.10.4 server; leave them unset.

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_iscsi_global" "this" {
  basename    = var.iscsi_global.basename
  listen_port = var.iscsi_global.listen_port
  alua        = var.iscsi_global.alua
  iser        = var.iscsi_global.iser

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_iscsi_portal" "shared" {
  comment = var.iscsi_portal.comment
  listen  = [for ip in var.iscsi_portal.listen_ips : { ip = ip }]

  # The portal reads its port from the global configuration.
  depends_on = [truenas_iscsi_global.this]

  lifecycle {
    prevent_destroy = true
  }
}
