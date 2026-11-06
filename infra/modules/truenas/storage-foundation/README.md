# Storage foundation

Manages shared parent datasets, optional UNIX permissions, and optional
snapshot policies in an existing pool. Application datasets and dynamically
provisioned volumes belong to their respective workload or storage controller.

Supply `pool_name` and up to three maps: `level1_datasets`,
`level2_datasets`, and `level3_datasets`. Each defaults to an empty map.
Entries contain a pool-relative `name`, optional `permissions`
(`uid`, `gid`, `mode`), and an optional `snapshot_policy`.
See [variables.tf](variables.tf) for the full input schema.

Dataset names include the full path below the pool: for example, `apps` at
level 1, `apps/cluster` at level 2, and `apps/cluster/shared` at level 3.
Each parent must be declared in the preceding level. All datasets in a level
wait for the preceding level; datasets within a level can be created concurrently.
Map keys must be unique across levels, and dataset paths must be unique.

Omitting permissions or a snapshot policy leaves that aspect unmanaged for a
new dataset. Permissions are nonrecursive. Snapshot `exclude_children` paths
are relative to the dataset on which the policy is configured.

The `pool` output exposes the pool name and ID. `dataset_parents` returns
dataset names and mountpoints keyed by the caller's logical map keys.

The pool and its root dataset are observed through data sources. Managed
resources use `prevent_destroy` to protect the shared hierarchy.
