data "nsxt_policy_transport_zone" "vlan" {
  display_name = var.tz_vlan_name
}

locals {
  t0_uplink_keys_sorted = sort(keys(var.t0_uplinks))

  t0_uplink_teaming_by_key = {
    for i, key in local.t0_uplink_keys_sorted :
    key => var.uplp_edge_named_teamings[i].name
  }
}

resource "nsxt_policy_segment" "t0_uplink" {
  for_each = var.t0_uplinks

  display_name        = each.value.segment_display_name
  transport_zone_path = data.nsxt_policy_transport_zone.vlan.path
  vlan_ids            = [tostring(each.value.vlan_id)]

  advanced_config {
    uplink_teaming_policy = local.t0_uplink_teaming_by_key[each.key]
  }

  depends_on = [data.nsxt_policy_transport_zone.vlan]
}
