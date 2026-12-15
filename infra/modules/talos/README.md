# Talos

This module creates Talos Linux VMs. It uses the `nocloud` images so that VMs
boot directly to Talos immediately. Because Proxmox can't natively download
and unpack `.xz` archives, this is done as a data source (I downloaded the
file myself and uploaded it to Proxmox).

Because my storage where I keep the image is shared, I can create VMs on any
PVE node with that attached storage. If you put the disk in a non-shared
datastore, you will be limited to creating VMs on that machine.

## Included features

The Talos image I'm using has NFS and iSCSI tools, so I also include a kernel
patch to enable iSCSI.

## Post-apply

Once the module is applied, you can get the kubeconfig either from the `output`
or by getting the `talosctl` config first, then running

```shell
talosctl --nodes $CONTROL_PLANE_IP kubeconfig
```

### iSCSI initiator names

Install `talosctl` (compatible with the configured Talos version) and Python 3
on the machine running Terraform/OpenTofu before planning or applying this
module. Both commands must be available on `PATH`. The Talos image must include
the `iscsi-tools` extension as described above, and the runner must be able to
reach the Talos API endpoints and nodes.

The module reads each node's initiator name and exposes an `iscsi_initiators`
output: a map of node IP addresses to IQNs. From the live Talos directory:

```shell
terragrunt output -json iscsi_initiators
```

The lookup uses the module-generated Talos credentials, so no existing local
talosconfig is required. It runs after configuration and bootstrap on first
apply, retrying for up to five minutes per node while nodes become ready. Each
command has a ten-second timeout.

Lookups run again during state refresh, so subsequent plans also require API
access. A node that cannot provide its initiator name within five minutes fails
the lookup instead of returning an empty IQN. Replacing or resetting a node can
change its IQN; update any storage target allowlists accordingly.

To read an initiator manually using your own talosconfig:

```shell
talosctl read /etc/iscsi/initiatorname.iscsi -n $NODE_IP
```

## References:
- [Talos Terraform Provider](https://search.opentofu.org/provider/siderolabs/talos/latest)
- [Talos multipath-tools extension](https://github.com/siderolabs/extensions/blob/main/storage/multipath-tools/README.md)
- [Talos iscsi-tools extension](https://github.com/siderolabs/extensions/blob/main/storage/iscsi-tools/iscsid.yaml)
- [TrueNAS backed PVCs on Talos Kubernetes using Democratic CSI](https://wazaari.dev/blog/truenas-talos-democratic-csi)
