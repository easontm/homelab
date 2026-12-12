variable "shared_identities" {
  type = map(object({
    uid                  = number
    gid                  = number
    password_disabled    = bool
    password_wo_version  = optional(number)
    full_name            = optional(string)
    group_smb            = optional(bool, false)
    groups               = optional(list(number), [])
    home                 = optional(string, "/var/empty")
    shell                = optional(string, "/usr/sbin/nologin")
    smb                  = optional(bool, false)
    ssh_password_enabled = optional(bool, false)
  }))
}

variable "shared_identity_passwords" {
  description = "Optional passwords keyed by shared identity name. Supply when creating password-enabled users; omit to preserve imported credentials."
  type        = map(string)
  default     = {}
  nullable    = false
  sensitive   = true
  ephemeral   = true
}

variable "cloudsync_credential_names" {
  description = "Logical aliases mapped to existing appliance credential names."
  type        = map(string)
  default     = {}
}
