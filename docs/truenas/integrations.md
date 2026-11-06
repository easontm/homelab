# Workload integration boundaries

The shared TrueNAS components manage appliance configuration, shared identities,
parent datasets, and service settings. Workload-specific NAS configuration still
belongs with the workload that explains its lifecycle.

| Owner | NAS configuration to manage with that owner |
| --- | --- |
| [Proxmox NFS](../../infra/live/proxmox/nfs/) | VM storage and backup datasets, NFS exports, and their permissions |
| [NFS CSI](../../infra/live/k8s/kube-system/nfs-csi/) | The general NFS StorageClass's dataset and export |
| [democratic-csi](../../infra/live/k8s/democratic-csi/) | iSCSI dataset parents, access identity/API key, initiator policy, and backup/snapshot policies |
| [Paperless](../../infra/live/k8s/paperless-ngx/) | Scanner storage, NFS/SMB exports, scanner access, and application backup jobs |
| [Homebox](../../infra/live/k8s/homebox/) | Application database and file backup jobs |

Use shared module outputs for network addresses, identities, dataset parents,
portal IDs, and credential IDs. CSI controllers continue to own dynamically
created volumes, targets, and directories; snapshot schedulers own individual
snapshots. Existing Proxmox storage registrations remain client resources,
separate from their NAS exports.

Scanner storage must exist before its StorageClass and application PVC. SMB or
backup integrations that use a PVC directory depend on the bound PV's actual
path, so keep them downstream of storage provisioning. Credential IDs can be
shared without creating a second owner for the credential itself.

Personal storage, unused historical datasets, and appliance bootstrap identities
need an explicit ownership decision before adding them to a workload or shared
component.
