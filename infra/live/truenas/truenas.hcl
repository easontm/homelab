locals {
  truenas_endpoint = get_env("TRUENAS_API_URL")
  # Allow an optional read-only key for planning.
  truenas_api_key = get_env("TRUENAS_API_KEY", get_env("TRUENAS_READONLY_API_KEY", ""))
}

inputs = {
  truenas_endpoint = local.truenas_endpoint
  truenas_api_key  = local.truenas_api_key
}

generate "provider" {
  path      = "providers.tf"
  if_exists = "overwrite"
  contents  = file("${get_repo_root()}/infra/modules/truenas/providers.tf")
}
