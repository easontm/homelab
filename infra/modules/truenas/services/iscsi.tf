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

resource "truenas_iscsi_initiator" "initiator" {
  for_each   = { for i in var.iscsi_initiators : i.comment => i }
  comment    = each.value.comment
  initiators = each.value.initiators
}
