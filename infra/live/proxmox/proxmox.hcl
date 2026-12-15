locals {
  terraform_source_root = "${get_repo_root()}/infra/modules"
  proxmox_api_url       = get_env("PROXMOX_API_URL")
  api_token             = "${get_env("PROXMOX_TF_USER_TOKEN_ID")}=${get_env("PROXMOX_TF_USER_TOKEN_VALUE")}"

  terraform_version_constraint = ">= 1.14.0"
  common_providers = {
    proxmox = {
      source  = "bpg/proxmox"
      version = ">= 0.87.0"
    }
    ansible = {
      source  = "ansible/ansible"
      version = "~> 1.3.0"
    }
  }
}

# Expose locals for child configurations
inputs = {
  proxmox_api_url   = local.proxmox_api_url
  proxmox_api_token = local.api_token
}

generate "provider" {
  path      = "providers.tf"
  if_exists = "overwrite"
  contents  = file("${local.terraform_source_root}/providers.tf")
}

# This function may be overridden in child modules which need other providers
generate "requirements" {
  path              = "versions.tf.json"
  if_exists         = "overwrite"
  disable_signature = true

  contents = jsonencode({
    terraform = {
      required_version   = local.terraform_version_constraint
      required_providers = local.common_providers
    }
  })
}

generate "variables" {
  path      = "pmx_variables.tf"
  if_exists = "overwrite"
  contents  = file("${local.terraform_source_root}/pmx_variables.tf")
}
