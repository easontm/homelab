# Shared by all TrueNAS Terragrunt units via live/truenas/truenas.hcl.
terraform {
  required_version = ">= 1.14.0"
  required_providers {
    truenas = {
      source  = "truenas/truenas"
      version = "1.5.13"
    }
  }
}

provider "truenas" {
  endpoint = "wss://${var.truenas_endpoint}/api/current"
  insecure = true
  api_key  = var.truenas_api_key
}

variable "truenas_endpoint" {
  description = "TrueNAS management host/IP (without scheme or API path)."
  type        = string
}

variable "truenas_api_key" {
  type      = string
  sensitive = true
  ephemeral = true

  validation {
    condition     = length(var.truenas_api_key) > 0
    error_message = "Set TRUENAS_API_KEY or TRUENAS_READONLY_API_KEY."
  }
}
