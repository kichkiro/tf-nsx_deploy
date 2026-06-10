# Providers ===================================================================>
variable "provider_vsphere_user" {
  type = string
}
variable "provider_vsphere_pass" {
  type      = string
  sensitive = true
}
variable "provider_vsphere_ipv4" {
  type = string
}
variable "provider_vsphere_allow_unverified_ssl" {
  type = bool
}

# Cluster Manager =============================================================>
variable "mgr_nodes" {
  type = map(object({
    vmname   = string
    hostname = string
    ipv4     = string
    ipv6     = optional(string, "")
  }))
  validation {
    condition     = length(var.mgr_nodes) == 3
    error_message = "mgr_nodes must define exactly three NSX manager nodes."
  }
}
variable "mgr_datacenter" {
  type = string
}
variable "mgr_cluster" {
  type = string
}
variable "mgr_datastore" {
  type = string
}
variable "mgr_portgroup" {
  type = string
}
variable "mgr_esxi" {
  type = string
}
variable "mgr_ovf_path" {
  type = string
}
variable "mgr_disk_provisioning" {
  type        = string
  description = "accepted values are: eagerZeroedThick, thin or thick"
  validation {
    condition     = contains(["eagerZeroedThick", "thin", "thick"], var.mgr_disk_provisioning)
    error_message = "mgr_disk_provisioning must be one of: eagerZeroedThick, thin, thick."
  }
}
variable "mgr_deployment_size" {
  type        = string
  description = "accepted values are: small, medium or large"
  validation {
    condition     = contains(["small", "medium", "large"], var.mgr_deployment_size)
    error_message = "mgr_deployment_size must be one of: small, medium, large."
  }
}
variable "mgr_password" {
  type      = string
  sensitive = true
}
variable "mgr_cli_username" {
  type = string
}
variable "mgr_cli_password" {
  type      = string
  sensitive = true
}
variable "mgr_cli_audit_password" {
  type      = string
  sensitive = true
}
variable "mgr_cli_audit_username" {
  type = string
}
variable "mgr_netmask" {
  type = string
}
variable "mgr_gateway" {
  type = string
}
variable "mgr_netmask6" {
  type = string
}
variable "mgr_gateway6" {
  type = string
}
variable "mgr_dns" {
  type = list(string)
}
variable "mgr_domain" {
  type = string
}
variable "mgr_ntp" {
  type = string
}
variable "mgr_enable_ssh" {
  type = bool
}
variable "mgr_enable_root" {
  type = bool
}
variable "mgr_grub_password" {
  type      = string
  sensitive = true
}
variable "mgr_grub_menu_timeout" {
  type = string
}
variable "mgr_allow_unverified_ssl_cert" {
  type = bool
}
variable "mgr_integrity_check" {
  type = bool
}
