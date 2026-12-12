# Shared identities

Manages shared users and groups, and looks up existing CloudSync credentials.
Use the matching [Terragrunt unit](../../../live/truenas/identities/), which
generates the provider configuration described in the [component README](../README.md).

`shared_identity_passwords` is an optional map of passwords keyed by the names
in `shared_identities`. It defaults to an empty map and is both sensitive and
ephemeral. Values flow only into the provider's write-only `password` argument,
so they are excluded from Terraform plan and state files.

When bootstrapping a user with `password_disabled = false`, supply its password.
For the live `proxmox` identity, pass the map through the Terraform environment
variable before running Terragrunt from the identities unit:

```sh
export TF_VAR_shared_identity_passwords='{"proxmox":"<initial-password>"}'
terragrunt plan
terragrunt apply
unset TF_VAR_shared_identity_passwords
```

Supply the ephemeral input again when applying a saved plan. Use a secret manager
or a private shell session to populate the environment variable with the real
password; keep it out of committed Terragrunt inputs and shell history.

Omit an identity's entry when importing an existing account or preserving its
current password. Do not supply passwords for users with `password_disabled = true`;
TrueNAS rejects that combination. A supplied password is sent on creation.
For an existing user, it is sent only when that identity's `password_wo_version`
changes, or when SMB authentication is turned on. Unrelated updates preserve
the existing password and its age.

To rotate a password, set or increment `password_wo_version` in the user's
`shared_identities` entry and supply the new password through
`shared_identity_passwords`. For example, the first rotation of the live
`proxmox` identity can use:

```hcl
proxmox = {
  uid                 = 3000
  gid                 = 3000
  password_disabled   = false
  password_wo_version = 1
}
```

Keep the version in configuration after applying and increment it for each
subsequent rotation. The version is ordinary state-backed metadata; the
password remains ephemeral and write-only. Leave the version unset when
adopting an existing user without rotating its password.

CloudSync credentials must already exist on the appliance. Create them through
the TrueNAS UI before configuring `cloudsync_credential_names` with their names.
