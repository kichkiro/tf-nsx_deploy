resource "nsxt_policy_uplink_host_switch_profile" "host_uplink_profile" {
  display_name   = var.uplp_host_name
  transport_vlan = var.uplp_host_vlan
  overlay_encap  = "GENEVE"
  teaming {
    dynamic "active" {
      for_each = var.uplp_host_uplinks
      content {
        uplink_name = active.value.nsx_uplink_name
        uplink_type = "PNIC"
      }
    }
    policy = "LOADBALANCE_SRCID"
  }
}

resource "nsxt_policy_uplink_host_switch_profile" "edge_uplink_profile" {
  display_name   = var.uplp_edge_name
  mtu            = 9000
  transport_vlan = var.uplp_edge_vlan
  teaming {
    dynamic "active" {
      for_each = distinct([for named_teaming in var.uplp_edge_named_teamings : named_teaming.nsx_uplink_name])
      content {
        uplink_name = active.value
        uplink_type = "PNIC"
      }
    }
    policy = "LOADBALANCE_SRCID"
  }
  dynamic "named_teaming" {
    for_each = var.uplp_edge_named_teamings
    content {
      active {
        uplink_name = named_teaming.value.nsx_uplink_name
        uplink_type = "PNIC"
      }
      policy = "FAILOVER_ORDER"
      name   = named_teaming.value.name
    }
  }
}
