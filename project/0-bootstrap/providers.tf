terraform {
  required_version = ">= 1.15.5"
  required_providers {
    vsphere = {
      source  = "vmware/vsphere"
      version = ">= 2.15.0"
    }
    null = {
      source  = "hashicorp/null"
      version = ">= 3.2.4"
    }
  }
}

provider "vsphere" {
  user                 = var.provider_vsphere_user
  password             = var.provider_vsphere_pass
  vsphere_server       = var.provider_vsphere_ipv4
  allow_unverified_ssl = var.provider_vsphere_allow_unverified_ssl
  api_timeout          = 30
}
