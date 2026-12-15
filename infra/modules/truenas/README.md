# TrueNAS component modules

These modules manage shared appliance configuration. Each is a separate root
used by its matching [Terragrunt unit](../../live/truenas/), with its own state.

| Module | Responsibilities | Principal outputs |
| --- | --- | --- |
| [network](network/) | Physical NIC lookups, VLANs, bridges, and global network settings | Hostname and management, storage, and LAN addresses |
| [identities](identities/) | Shared users/groups and existing credential metadata | User/group IDs, UNIX IDs, and CloudSync credential IDs |
| [storage-foundation](storage-foundation/) | Parent datasets, permissions, and snapshot policies | Pool identity and dataset names/mountpoints |
| [services](services/) | Service enablement, NFS/SMB/iSCSI settings, and iSCSI portal | Portal ID |

Use the live Terragrunt units rather than invoking Terraform directly in the
source directories. The shared include generates [providers.tf](providers.tf), which declares
provider requirements, configuration, and authentication variables. It supplies
variable values from the environment. Backend configuration comes from
`infra/root.hcl`.

Appliance-specific names, paths, addresses, identity mappings, and policy
settings are supplied as inputs. The live units coordinate dependencies;
source modules do not read other components' state.

Pools, physical NICs, and existing credentials are read through data sources.
Credential lookups return IDs keyed by caller-selected aliases; they do not
create or rotate credentials. User resources own account membership, so group
resources leave their member lists unset.

Managed resources use `prevent_destroy`. Dataset permissions are nonrecursive.
Application-specific shares, backup jobs, and CSI-created volumes remain
outside these shared components.

See [workload integration boundaries](../../../docs/truenas/integrations.md)
for configuration owned outside the shared components.
