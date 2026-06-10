# Providers ===================================================================>
variable "provider_vsphere_ipv4" {
  type = string
}
variable "provider_vsphere_user" {
  type = string
}
variable "provider_vsphere_pass" {
  type      = string
  sensitive = true
}
variable "provider_vsphere_fqdn" {
  type = string
}
variable "provider_vsphere_thumbprint" {
  type = string
}
variable "provider_vsphere_allow_unverified_ssl" {
  type = bool
}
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

# Uplink Profiles =============================================================>
variable "uplp_host_name" {
  type = string
}
variable "uplp_edge_name" {
  type = string
}
variable "uplp_host_vlan" {
  type = number
}
variable "uplp_edge_vlan" {
  type = number
}
variable "uplp_host_uplinks" {
  type = list(object({
    nsx_uplink_name  = string
    vds_uplink_index = number
  }))
}
variable "uplp_edge_named_teamings" {
  description = "Exactly two named teaming policies for Edge uplinks. Order determines fp-eth0 / fp-eth1 assignment."
  type = list(object({
    name             = string
    nsx_uplink_name  = string
    vds_uplink_index = number
  }))
  validation {
    condition     = length(var.uplp_edge_named_teamings) == 2
    error_message = "uplp_edge_named_teamings must contain exactly two entries (dual-uplink Edge topology is fixed)."
  }
  validation {
    condition     = var.uplp_edge_named_teamings[0].vds_uplink_index != var.uplp_edge_named_teamings[1].vds_uplink_index
    error_message = "The two Edge uplinks must use different vds_uplink_index values."
  }
  validation {
    condition     = alltrue([for nt in var.uplp_edge_named_teamings : nt.vds_uplink_index >= 0])
    error_message = "vds_uplink_index values must be non-negative."
  }
}

# Transport Zones =============================================================>
variable "tz_vlan_name" {
  type = string
}
variable "tz_overlay_name" {
  type = string
}

# IP Pools ====================================================================>
variable "pool_host_name" {
  type = string
}
variable "pool_host_subnet_name" {
  type = string
}
variable "pool_host_cidr" {
  type = string
}
variable "pool_host_gateway" {
  type = string
}
variable "pool_host_start_ip" {
  type = string
}
variable "pool_host_end_ip" {
  type = string
}
variable "pool_edge_name" {
  type = string
}
variable "pool_edge_subnet_name" {
  type = string
}
variable "pool_edge_cidr" {
  type = string
}
variable "pool_edge_gateway" {
  type = string
}
variable "pool_edge_start_ip" {
  type = string
}
variable "pool_edge_end_ip" {
  type = string
}

# Transport Node Profile ======================================================>
variable "host_transport_node_profile_name" {
  type = string
}
variable "host_transport_node_profile_datacenter" {
  type = string
}
variable "host_transport_node_profile_cluster" {
  type = string
}
variable "host_transport_node_profile_vds" {
  type = string
}

# Edge Nodes ===================================================================>
variable "edge_nodes" {
  description = "Exactly two NSX Edge nodes for the dual-edge topology. The keys are arbitrary but the map must contain precisely two entries (order in the resulting Edge Cluster will be based on Terraform map iteration / addition order)."
  type = map(object({
    vmname       = string
    hostname     = string
    mgmt_ip      = string
    mgmt_prefix  = number
    mgmt_gateway = string
  }))
  validation {
    condition     = length(var.edge_nodes) == 2
    error_message = "edge_nodes must contain exactly two entries (dual-edge topology is fixed: no more, no less)."
  }
}
variable "edge_size" {
  type        = string
  description = "NSX Edge VM size (es. SMALL, MEDIUM, LARGE, XLARGE)"
  validation {
    condition     = contains(["SMALL", "MEDIUM", "LARGE", "XLARGE"], var.edge_size)
    error_message = "edge_size must be one of: SMALL, MEDIUM, LARGE, XLARGE."
  }
}
variable "edge_datastore" {
  type = string
}
variable "edge_portgroup_mgmt" {
  type = string
}
variable "edge_portgroup_uplink1" {
  type = string
}
variable "edge_portgroup_uplink2" {
  type = string
}
variable "edge_dns" {
  type = list(string)
}
variable "edge_ntp" {
  type = list(string)
}
variable "edge_cli_password" {
  type      = string
  sensitive = true
}
variable "edge_root_password" {
  type      = string
  sensitive = true
}
variable "edge_audit_user" {
  type = string
}
variable "edge_audit_password" {
  type      = string
  sensitive = true
}
variable "edge_enable_ssh" {
  type = bool
}
variable "edge_enable_root" {
  type = bool
}
variable "edge_cluster_name" {
  type = string
}
