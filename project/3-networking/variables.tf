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

# Transport Zones =============================================================>
variable "tz_vlan_name" {
  type = string
}

# Edge Cluster ================================================================>
variable "edge_cluster_name" {
  type = string
}

# Uplink Profiles =============================================================>
variable "uplp_edge_named_teamings" {
  description = "Exactly two named teaming policies for Edge uplinks. Order determines which teaming is used for the first and second T0 uplink segment. Must match the definition used in 2-fabric."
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

# Tier-0 ======================================================================>
variable "t0_display_name" {
  type = string
}
variable "t0_ha_mode" {
  type = string
}
variable "t0_failover_mode" {
  type = string
}
variable "t0_enable_firewall" {
  type = bool
}
variable "t0_transit_subnets" {
  type = list(string)
}
variable "t0_internal_transit_subnets" {
  type = list(string)
}

variable "t0_uplinks" {
  description = "Two Tier-0 uplink segments (VLAN-backed). The 'uplink_teaming_policy' names are no longer specified here; they are taken dynamically from var.uplp_edge_named_teamings (in the same order as the sorted map keys) to guarantee they match the policies created in 2-fabric."
  type = map(object({
    segment_display_name = string
    vlan_id              = number
  }))
  validation {
    condition     = length(var.t0_uplinks) == 2
    error_message = "t0_uplinks must contain exactly two entries (must match the two uplinks defined in uplp_edge_named_teamings from 2-fabric)."
  }
}

variable "t0_external_interfaces" {
  description = <<EOT
Map of Tier-0 external interfaces.
The map KEY itself encodes the uplink (by convention the part before the first "_").
Example key: "uplink1_edge01"  =>  uplink_key = "uplink1"

"uplink_key" and "edge_member_index" are NO LONGER provided by the user:
- uplink_key is derived from the map key prefix (before first "_")
- edge_member_index is computed automatically (0/1 in lexical order of keys per uplink)

This greatly reduces the chance of mistakes in the tfvars.
EOT
  type = map(object({
    display_name = string
    subnets      = list(string)
  }))
  validation {
    condition     = length(var.t0_external_interfaces) == 4
    error_message = "t0_external_interfaces must contain exactly 4 entries (2 uplinks × 2 edges)."
  }
  validation {
    condition = alltrue([
      for key in keys(var.t0_external_interfaces) :
      contains(keys(var.t0_uplinks), split("_", key)[0])
    ])
    error_message = "The prefix before the first '_' in each t0_external_interfaces key must match a key in t0_uplinks (e.g. key 'uplink1_foo' requires 'uplink1' in t0_uplinks)."
  }
  validation {
    condition = alltrue([
      for uplink in distinct([for key in keys(var.t0_external_interfaces) : split("_", key)[0]]) :
      length([for key in keys(var.t0_external_interfaces) : key if split("_", key)[0] == uplink]) == 2
    ])
    error_message = "Each uplink must have exactly two interface entries in t0_external_interfaces."
  }
}

variable "t0_bgp" {
  type = object({
    enabled         = bool
    local_as_num    = string
    ecmp            = bool
    inter_sr_ibgp   = bool
    multipath_relax = bool
  })
}

variable "t0_bgp_neighbors" {
  type = map(object({
    display_name     = string
    neighbor_address = string
    remote_as_num    = string
    source_addresses = list(string)
    keep_alive_time  = optional(number, 4)
    hold_down_time   = optional(number, 12)
    route_filtering = optional(list(object({
      address_family = string
      enabled        = bool
    })), [])
  }))
}

variable "t0_redistribution_rules" {
  type = list(object({
    name  = string
    types = list(string)
    bgp   = optional(bool, true)
    ospf  = optional(bool, false)
  }))
}

# Tier-1 ======================================================================>
variable "t1_display_name" {
  type = string
}
variable "t1_ha_mode" {
  type = string
}
variable "t1_failover_mode" {
  type = string
}
variable "t1_enable_firewall" {
  type = bool
}
variable "t1_enable_standby_relocation" {
  type = bool
}
variable "t1_pool_allocation" {
  type = string
}
variable "t1_route_advertisement_types" {
  type = list(string)
}
