resource "nsxt_policy_bgp_config" "t0" {
  gateway_path    = nsxt_policy_tier0_gateway.t0.path
  enabled         = var.t0_bgp.enabled
  local_as_num    = var.t0_bgp.local_as_num
  ecmp            = var.t0_bgp.ecmp
  inter_sr_ibgp   = var.t0_bgp.inter_sr_ibgp
  multipath_relax = var.t0_bgp.multipath_relax

  depends_on = [
    nsxt_policy_tier0_gateway.t0,
    nsxt_policy_tier0_gateway_interface.external,
  ]
}

resource "nsxt_policy_bgp_neighbor" "t0" {
  for_each = var.t0_bgp_neighbors

  display_name     = each.value.display_name
  bgp_path         = nsxt_policy_bgp_config.t0.path
  neighbor_address = each.value.neighbor_address
  remote_as_num    = each.value.remote_as_num
  source_addresses = each.value.source_addresses
  keep_alive_time  = each.value.keep_alive_time
  hold_down_time   = each.value.hold_down_time

  dynamic "route_filtering" {
    for_each = each.value.route_filtering
    content {
      address_family = route_filtering.value.address_family
      enabled        = route_filtering.value.enabled
    }
  }

  depends_on = [
    nsxt_policy_bgp_config.t0,
    nsxt_policy_tier0_gateway_interface.external,
  ]
}
