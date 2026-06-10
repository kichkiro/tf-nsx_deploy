# Providers ===================================================================>
variable "provider_nsx_ipv4" {
  type = string
}
variable "provider_nsx_user" {
  type = string
}
variable "provider_nsx_pass" {
  type      = string
  sensitive = true
}
variable "provider_nsx_allow_unverified_ssl" {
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
  validation {
    condition     = contains([for node in values(var.mgr_nodes) : node.ipv4], var.provider_nsx_ipv4)
    error_message = "provider_nsx_ipv4 must match one of mgr_nodes[*].ipv4 addresses."
  }
}
variable "mgr_vip" {
  type = string
}
