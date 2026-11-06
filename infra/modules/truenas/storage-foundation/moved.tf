# Preserve addresses for callers that already adopted the original resources.

moved {
  from = truenas_dataset.proxmox
  to   = truenas_dataset.level1["proxmox"]
}

moved {
  from = truenas_filesystem_permissions.proxmox
  to   = truenas_filesystem_permissions.dataset["proxmox"]
}

moved {
  from = truenas_dataset.k8s
  to   = truenas_dataset.level2["k8s"]
}

moved {
  from = truenas_filesystem_permissions.k8s
  to   = truenas_filesystem_permissions.dataset["k8s"]
}

moved {
  from = truenas_dataset.nfs
  to   = truenas_dataset.level3["nfs"]
}

moved {
  from = truenas_filesystem_permissions.nfs
  to   = truenas_filesystem_permissions.dataset["nfs"]
}

moved {
  from = truenas_periodic_snapshot_task.nfs
  to   = truenas_periodic_snapshot_task.dataset["nfs"]
}
