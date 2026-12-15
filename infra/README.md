# Infrastructure

## Installation

### 1. Ansible

`uv tool install ansible`
`uv tool install ansible-core`

### 2. Opentofu

`brew install opentofu`

## Initial Setup

To use the Proxmox provider, you need a user and token. Details [in the docs](https://registry.terraform.io/providers/Telmate/proxmox/latest/docs).

```bash
pveum role add TerraformProv -privs "Datastore.AllocateSpace Datastore.AllocateTemplate Datastore.Audit Pool.Allocate Sys.Audit Sys.Console Sys.Modify VM.Allocate VM.Audit VM.Clone VM.Config.CDROM VM.Config.Cloudinit VM.Config.CPU VM.Config.Disk VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options VM.Migrate VM.PowerMgmt SDN.Use"
pveum user add terraform-prov@pve --password <password>
pveum aclmod / -user terraform-prov@pve -role TerraformProv
```

Then go to Datacenter -> Permissions -> API Tokens and uncheck `Privilege Separation`.

## Proxmox provider versions

It's a bit weird, but I manage the provider versions outside of the module
scope and inside the `live/` folder. I originally had a `providers.tf` that
was copied everywhere, but the downside of that was I was forcing the
inclusion of unnecessary modules (e.g. including `ansible` in the `k8s`
section). Of course I could also just have a `versions.tf` that manages
the contents of each, but then every time I do an update I would have to
go to each file and I might forget. So this is an attempt at forcing
consistency.

Manage shared provider constraints in `live/proxmox/proxmox.hcl` under
`local.common_providers`. The same file centralizes the Terraform/OpenTofu
version constraint and generates `versions.tf.json` for each Proxmox unit.
`modules/providers.tf` contains only the shared Proxmox connection settings.

Units with extra providers can override the `requirements` generation block
and merge `include.proxmox.locals.common_providers` with their own requirements;
see `live/proxmox/talos/terragrunt.hcl`. Keep `path`, `if_exists`, and
`disable_signature` explicit in the child generation block: Terragrunt validates
required attributes before merging includes. JSON generation disables the
Terragrunt signature because JSON does not support comments.

Each unit still has its own dependency lockfile. After changing a shared
provider constraint, run `terragrunt init -upgrade` in the affected units and
review their lockfile changes. Use an exact shared version constraint when all
units must select the same provider version.
