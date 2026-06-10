terraform {
  required_version = ">= 1.15.5"
  required_providers {
    nsxt = {
      source  = "vmware/nsxt"
      version = ">= 3.12"
    }
    vsphere = {
      source  = "vmware/vsphere"
      version = ">= 2.15.0"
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

provider "vsphere" {
  user                 = var.provider_vsphere_user
  password             = var.provider_vsphere_pass
  vsphere_server       = var.provider_vsphere_ipv4
  allow_unverified_ssl = var.provider_vsphere_allow_unverified_ssl
  api_timeout          = 30
}
