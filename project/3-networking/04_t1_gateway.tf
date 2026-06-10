resource "nsxt_policy_tier1_gateway" "t1" {
  display_name              = var.t1_display_name
  tier0_path                = nsxt_policy_tier0_gateway.t0.path
  edge_cluster_path         = data.nsxt_policy_edge_cluster.main.path
  ha_mode                   = var.t1_ha_mode
  failover_mode             = var.t1_failover_mode
  enable_firewall           = var.t1_enable_firewall
  enable_standby_relocation = var.t1_enable_standby_relocation
  pool_allocation           = var.t1_pool_allocation
  route_advertisement_types = var.t1_route_advertisement_types

  depends_on = [
    nsxt_policy_tier0_gateway.t0,
    nsxt_policy_tier0_gateway_interface.external,
    nsxt_policy_bgp_neighbor.t0,
  ]
}
