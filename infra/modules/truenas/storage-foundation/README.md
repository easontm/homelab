# Storage foundation

Supply `pool_name` and up to three maps: `level1_datasets`,
`level2_datasets`, and `level3_datasets`. Each defaults to an empty map.
Each entry contains a pool-relative `name`, optional `permissions`
(`uid`, `gid`, `mode`), and an optional `snapshot_policy`. The live
[Terragrunt configuration](../../../live/truenas/storage-foundation/terragrunt.hcl)
shows the complete schema in use.

Names include the full path below the pool: `proxmox` at level 1,
`proxmox/k8s` at level 2, and `proxmox/k8s/nfs` at level 3. Each parent must
be declared in the preceding level. Multiple datasets can share a level;
every dataset in level 2 waits for all datasets in level 1, and level 3 waits
for level 2. Datasets within a level can be created concurrently.

Map keys are logical identities, unique across levels. The `dataset_parents`
output merges all levels under those keys, preserving the current `proxmox`,
`k8s`, and `nfs` output entries. Paths and settings belong in the caller's
configuration; the module does not assume those names.

Omit permissions or snapshot policy to leave that aspect unmanaged for a new
dataset. Snapshot `exclude_children` paths are relative to the dataset.
Permissions remain nonrecursive, and all managed resources retain
`prevent_destroy`.

The live import manifest targets the new addresses without changing import IDs.
For state using the original individual resource addresses, `moved.tf` maps all
seven addresses to their new instances. Keep these blocks after adoption;
Terraform ignores them when the old addresses are absent. Review a fresh plan
before applying; changing addresses should produce moves rather than recreation.
See Terraform's documentation for [group dependencies](https://developer.hashicorp.com/terraform/language/meta-arguments/depends_on)
and [address migration](https://developer.hashicorp.com/terraform/language/modules/develop/refactoring).
