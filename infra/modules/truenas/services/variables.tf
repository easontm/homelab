variable "services" {
  type = map(object({ enabled = bool, running = bool }))
}

variable "nfs_config" {
  type = object({
    bindip            = list(string)
    protocols         = list(string)
    servers           = number
    allow_nonroot     = optional(bool, false)
    userd_manage_gids = optional(bool, false)
    v4_krb            = optional(bool, false)
  })
}

variable "smb_config" {
  type = object({
    bindip       = list(string)
    netbiosname  = string
    workgroup    = optional(string, "WORKGROUP")
    description  = optional(string, "TrueNAS Server")
    encryption   = optional(string, "DEFAULT")
    guest        = optional(string, "nobody")
    unixcharset  = optional(string, "UTF-8")
    ntlmv1_auth  = optional(bool, false)
    multichannel = optional(bool, false)
  })
}

variable "iscsi_global" {
  type = object({
    basename    = string
    listen_port = number
    alua        = optional(bool, false)
    iser        = optional(bool, false)
  })
}

variable "iscsi_portal" {
  type = object({
    comment    = string
    listen_ips = list(string)
  })
}

variable "iscsi_initiators" {
  type = list(
    object({
      comment    = string
      initiators = list(string)
    })
  )
}
