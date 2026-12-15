# Pool ownership is deferred until stable physical disk/topology review.
data "truenas_pool" "this" {
  name = var.pool_name
}

resource "truenas_dataset" "level1" {
  for_each = var.level1_datasets
  name     = "${data.truenas_pool.this.name}/${each.value.name}"

  # Preserve inherited properties. Avoid create-only presets/encryption flags.
  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_dataset" "level2" {
  for_each = var.level2_datasets
  name     = "${data.truenas_pool.this.name}/${each.value.name}"

  # Wait for every parent in the preceding level, even though paths are inputs.
  depends_on = [truenas_dataset.level1]

  # Preserve inherited properties. Avoid create-only presets/encryption flags.
  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_dataset" "level3" {
  for_each = var.level3_datasets
  name     = "${data.truenas_pool.this.name}/${each.value.name}"

  # Wait for every parent in the preceding level, even though paths are inputs.
  depends_on = [truenas_dataset.level2]

  # Preserve inherited properties. Avoid create-only presets/encryption flags.
  lifecycle {
    prevent_destroy = true
  }
}

locals {
  datasets = merge(var.level1_datasets, var.level2_datasets, var.level3_datasets)
  dataset_resources = merge(
    truenas_dataset.level1,
    truenas_dataset.level2,
    truenas_dataset.level3,
  )
}

# These resources reference dataset attributes; Terraform infers their ordering.
resource "truenas_filesystem_permissions" "dataset" {
  for_each = { for key, dataset in local.datasets : key => dataset.permissions if dataset.permissions != null }
  path     = local.dataset_resources[each.key].mountpoint
  uid      = each.value.uid
  gid      = each.value.gid
  mode     = each.value.mode
  # Nonrecursive: never rewrite permissions on CSI/app data below this parent.

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_periodic_snapshot_task" "dataset" {
  for_each       = { for key, dataset in local.datasets : key => dataset.snapshot_policy if dataset.snapshot_policy != null }
  dataset        = local.dataset_resources[each.key].name
  recursive      = each.value.recursive
  exclude        = [for child in each.value.exclude_children : "${local.dataset_resources[each.key].name}/${child}"]
  enabled        = each.value.enabled
  allow_empty    = each.value.allow_empty
  lifetime_value = each.value.lifetime_value
  lifetime_unit  = each.value.lifetime_unit
  naming_schema  = each.value.naming_schema
  schedule       = each.value.schedule

  lifecycle {
    prevent_destroy = true
  }
}
