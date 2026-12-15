output "pool" {
  value = { name = data.truenas_pool.this.name, id = data.truenas_pool.this.id }
}

output "dataset_parents" {
  description = "Dataset names and mountpoints keyed by the caller's logical dataset keys."
  value = {
    for key, dataset in local.dataset_resources : key => {
      name       = dataset.name
      mountpoint = dataset.mountpoint
    }
  }
}
