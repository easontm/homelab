# TrueNAS maintenance

Stop storage consumers while TrueNAS is available; restart storage before its
consumers. Leave Proxmox hosts and essential networking running by default.
Run each step separately in the same **Bash** session. Stop on any failed command
or unmet checkpoint; do not paste this entire document as a script.

## Variables

Update this block for future maintenance. Replica counts and CronJob suspension
settings are saved automatically, so they do not need to be hardcoded.

```bash
KUBE_CONTEXT='admin@talos-cluster'
TALOS_CONTROL_NODES='10.10.30.100,10.10.30.101,10.10.30.102'
TALOS_WORKER_NODES='10.10.30.111'
KUBERNETES_NODES=(k8s-controlplane-1 k8s-controlplane-2 k8s-controlplane-3 k8s-worker-1)
APPLICATION_NAMESPACES=(authelia homebox lldap paperless-ngx)
# Restore these data services before the remaining applications.
RESTORE_FIRST=(authelia/db authelia/valkey homebox/db lldap/lldap paperless-ngx/db paperless-ngx/broker)
ISCSI_NAMESPACE='democratic-csi'
ISCSI_CONTROLLER='democratic-csi-controller'
ISCSI_NODE_PLUGIN='democratic-csi-node'
NFS_NAMESPACE='kube-system'
NFS_CONTROLLER='csi-nfs-controller'
NFS_NODE_PLUGIN='csi-nfs-node'
PROXMOX_STORAGE='pve-shared'
WAIT_TIMEOUT='10m'
STATE_DIR="$HOME/truenas-maintenance-$(date +%Y%m%d-%H%M%S)"

k() { kubectl --context="$KUBE_CONTEXT" "$@"; }
```

Keep `STATE_DIR` until recovery is complete. If the shell is closed, reload the
variables with `STATE_DIR` set to the **original directory**, not a new timestamp.
Talos commands use your existing Talos configuration; verify its context first.

## Shutdown

1. **Check health and scope; back up etcd.** Require healthy nodes, applications,
   PVCs, CSI, and three healthy etcd members with one leader. Use kubectl within
   one minor version of the API server. Resolve existing application failures
   before proceeding; verify usable application backups separately.

   ```bash
   k get nodes
   k get deployments,statefulsets,daemonsets -A
   k get pvc -A
   k get pods -A -o wide
   k get volumeattachments
   talosctl config contexts
   talosctl -n "$TALOS_CONTROL_NODES" etcd status
   mkdir -p "$STATE_DIR"
   talosctl -n "${TALOS_CONTROL_NODES%%,*}" etcd snapshot "$STATE_DIR/etcd.snapshot"
   ```

   Confirm the node list matches `KUBERNETES_NODES` and all nodes are schedulable.
   All storage-consuming applications must be covered by `APPLICATION_NAMESPACES`.
   This procedure handles Deployments and CronJobs. Stop and extend it if new
   consumers include StatefulSets, application DaemonSets, or unmanaged pods.
   Pause Terraform/Helm applies and any automation that could undo scaling.
   Review HPAs/GitOps if added since the previous maintenance.

2. **Prevent background work and automatic guest restarts.** Stop incoming scans,
   uploads, and other application activity. In Proxmox, record and temporarily
   disable automatic recovery/startup of affected guests, including HA behavior.
   Stop host-side backup/replication jobs accessing TrueNAS. Keep OPNsense,
   switching, DNS/DHCP needed for recovery, and management access available.

   Save the original application and CronJob settings **once, before changing them**:

   ```bash
   if [[ -e "$STATE_DIR/replicas.tsv" || -e "$STATE_DIR/cronjobs.tsv" ]]; then
     echo 'STOP: saved settings already exist; do not overwrite them.' >&2
   else
     for ns in "${APPLICATION_NAMESPACES[@]}"; do
       k -n "$ns" get deployments -o jsonpath='{range .items[*]}{.metadata.namespace}{"\t"}{.metadata.name}{"\t"}{.spec.replicas}{"\n"}{end}' >> "$STATE_DIR/replicas.tsv" || break
       k -n "$ns" get cronjobs -o jsonpath='{range .items[*]}{.metadata.namespace}{"\t"}{.metadata.name}{"\t"}{.spec.suspend}{"\n"}{end}' >> "$STATE_DIR/cronjobs.tsv" || break
     done
     cat "$STATE_DIR/replicas.tsv" "$STATE_DIR/cronjobs.tsv"
   fi
   ```

   Verify both inventories are complete before continuing. Suspend the recorded
   CronJobs, then let active Jobs finish; suspension does not stop existing Jobs.

   ```bash
   while IFS=$'\t' read -r ns name suspended; do
     k -n "$ns" patch cronjob "$name" --type=merge -p '{"spec":{"suspend":true}}' || break
   done < "$STATE_DIR/cronjobs.tsv"
   k get jobs -A
   ```

3. **Stop applications while leaving CSI and networking operational.** Scale the
   recorded Deployments to zero, preserving their original counts for recovery.

   ```bash
   while IFS=$'\t' read -r ns name replicas; do
     k -n "$ns" scale deployment "$name" --current-replicas="$replicas" --replicas=0 || break
   done < "$STATE_DIR/replicas.tsv"
   ```

4. **Wait for termination and normal iSCSI detachment.** Require no nonterminal
   application pods, no active Jobs, and no remaining application iSCSI
   VolumeAttachments. Leave TrueNAS online if anything is stuck.

   ```bash
   for ns in "${APPLICATION_NAMESPACES[@]}"; do
     k -n "$ns" get pods --field-selector='status.phase!=Succeeded,status.phase!=Failed'
   done
   k get volumeattachments
   k -n "$ISCSI_NAMESPACE" get deployment/"$ISCSI_CONTROLLER" daemonset/"$ISCSI_NODE_PLUGIN"
   k -n "$NFS_NAMESPACE" get deployment/"$NFS_CONTROLLER" daemonset/"$NFS_NODE_PLUGIN"
   ```

   Both CSI drivers must remain healthy until consumers stop. NFS does not use
   VolumeAttachments here: an empty list **does not prove NFS unmounting**.
   Keep TrueNAS online until all dependent guests are fully stopped.

5. **Shut down Talos, then other TrueNAS-dependent guests.** Stop workers first,
   then request shutdown of all control planes. Talos performs its normal
   cordon/drain during shutdown; do not add force flags if it stalls.

   ```bash
   talosctl -n "$TALOS_WORKER_NODES" shutdown
   talosctl -n "$TALOS_CONTROL_NODES" shutdown
   ```

   Verify all Talos VMs are stopped in Proxmox. Gracefully stop other guests using
   TrueNAS, then check on **each Proxmox host**:

   ```bash
   qm list
   pct list
   ```

   Leave Proxmox hosts running unless their shutdown is needed for the physical
   work. **Go only when all dependent guests and host-side storage jobs are
   stopped and cannot restart automatically.** Shut down TrueNAS through its UI,
   then perform maintenance.

## Restore

6. **Start TrueNAS and verify storage before guests.** Require healthy pools,
   expected disks, networking, and running NFS/iSCSI services. If Proxmox hosts
   were stopped, start them now. On each host, require normal quorum and the
   expected shared storage to be active:

   ```bash
   pvecm status
   pvesm status
   ```

   Check the storage named by `PROXMOX_STORAGE` above; that variable is in your
   workstation shell, not the Proxmox host shells. Resolve stale mounts or
   unavailable storage before starting dependent guests.

7. **Start all Talos control planes, then workers, through Proxmox.** Check etcd
   and node health, make the recorded nodes schedulable, then wait for CSI.
   Applications must still have zero replicas during infrastructure recovery.

   ```bash
   talosctl -n "$TALOS_CONTROL_NODES" etcd status
   k get nodes
   k uncordon "${KUBERNETES_NODES[@]}"
   k -n "$ISCSI_NAMESPACE" rollout status deployment/"$ISCSI_CONTROLLER" --timeout="$WAIT_TIMEOUT"
   k -n "$ISCSI_NAMESPACE" rollout status daemonset/"$ISCSI_NODE_PLUGIN" --timeout="$WAIT_TIMEOUT"
   k -n "$NFS_NAMESPACE" rollout status deployment/"$NFS_CONTROLLER" --timeout="$WAIT_TIMEOUT"
   k -n "$NFS_NAMESPACE" rollout status daemonset/"$NFS_NODE_PLUGIN" --timeout="$WAIT_TIMEOUT"
   k get deployments -A
   ```

   Require all nodes Ready and CSI, CoreDNS, and ingress/networking healthy.
   The NFS controller requires a control-plane node; democratic-csi also needs
   a schedulable node. Do not wait for controller readiness with every node cordoned.

8. **Restore data services, then other applications, to their saved counts.**
   This helper scales one recorded Deployment and waits for its rollout.

   ```bash
   restore_deployment() {
     local target="$1" ns name replicas
     while IFS=$'\t' read -r ns name replicas; do
       if [[ "$ns/$name" == "$target" ]]; then
         k -n "$ns" scale deployment "$name" --replicas="$replicas" || return
         k -n "$ns" rollout status deployment/"$name" --timeout="$WAIT_TIMEOUT"
         return
       fi
     done < "$STATE_DIR/replicas.tsv"
     echo "STOP: $target is missing from the saved inventory" >&2
     return 1
   }

   for target in "${RESTORE_FIRST[@]}"; do
     restore_deployment "$target" || break
   done
   ```

   Only after the data services are healthy, restore the remaining applications
   (repeating the saved count for data services is harmless):

   ```bash
   while IFS=$'\t' read -r ns name replicas; do
     restore_deployment "$ns/$name" || break
   done < "$STATE_DIR/replicas.tsv"
   k get deployments -A
   k get pvc -A
   k get volumeattachments
   ```

   Require healthy applications, Bound PVCs, healthy expected iSCSI attachments,
   and successful login, existing-document access, and a test scan/upload.

9. **Restore backup schedules and Proxmox automation.** Return CronJobs to their
   original suspension settings; missed schedules may run immediately. Restore
   only the Proxmox startup/HA settings changed for this maintenance.

   ```bash
   while IFS=$'\t' read -r ns name suspended; do
     k -n "$ns" patch cronjob "$name" --type=merge \
       -p "{\"spec\":{\"suspend\":${suspended:-false}}}" || break
   done < "$STATE_DIR/cronjobs.tsv"
   ```

## If a checkpoint fails

Before maintenance, leave TrueNAS available and stop the sequence. During
recovery, keep applications at zero while investigating storage/CSI failures.
If abandoning shutdown while storage is healthy, use steps 7–9 to restore service.
Never force eviction, detachment, or Proxmox quorum; never delete PVCs, PVs, or
VolumeAttachments, or re-bootstrap etcd as routine recovery.
