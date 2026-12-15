data "external" "iscsi_initiator" {
  for_each = local.talos_nodes

  program = ["python3", "${path.module}/scripts/read-iscsi-initiator.py"]

  query = {
    node        = each.key
    talosconfig = data.talos_client_configuration.this.talos_config
  }

  depends_on = [
    talos_machine_configuration_apply.controlplane,
    talos_machine_configuration_apply.worker,
    talos_machine_bootstrap.this,
  ]
}
