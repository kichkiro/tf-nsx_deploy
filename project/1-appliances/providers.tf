terraform {
  required_version = ">= 1.15.5"
  required_providers {
    nsxt = {
      source  = "vmware/nsxt"
      version = ">= 3.12"
    }
    null = {
      source  = "hashicorp/null"
      version = ">= 3.2.4"
    }
  }
}

provider "nsxt" {
  host                 = var.provider_nsx_ipv4
  username             = var.provider_nsx_user
  password             = var.provider_nsx_pass
  allow_unverified_ssl = var.provider_nsx_allow_unverified_ssl
  max_retries          = 10
}
