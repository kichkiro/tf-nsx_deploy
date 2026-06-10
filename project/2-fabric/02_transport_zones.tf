resource "nsxt_policy_transport_zone" "tz_vlan" {
  depends_on                  = [nsxt_policy_uplink_host_switch_profile.edge_uplink_profile]
  display_name                = var.tz_vlan_name
  transport_type              = "VLAN_BACKED"
  uplink_teaming_policy_names = [for named_teaming in var.uplp_edge_named_teamings : named_teaming.name]
  site_path                   = "/infra/sites/default"
}

resource "nsxt_policy_transport_zone" "tz_overlay" {
  display_name   = var.tz_overlay_name
  transport_type = "OVERLAY_STANDARD"
  is_default     = true
}
