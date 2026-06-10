data "nsxt_policy_edge_cluster" "main" {
  display_name = var.edge_cluster_name
}

resource "nsxt_policy_tier0_gateway" "t0" {
  display_name             = var.t0_display_name
  ha_mode                  = var.t0_ha_mode
  failover_mode            = var.t0_failover_mode
  enable_firewall          = var.t0_enable_firewall
  transit_subnets          = var.t0_transit_subnets
  internal_transit_subnets = var.t0_internal_transit_subnets

  locale_service {
    edge_cluster_path = data.nsxt_policy_edge_cluster.main.path
  }

  depends_on = [data.nsxt_policy_edge_cluster.main]
}

resource "nsxt_policy_gateway_redistribution_config" "t0" {
  gateway_path = nsxt_policy_tier0_gateway.t0.path
  bgp_enabled  = true
  ospf_enabled = false

  dynamic "rule" {
    for_each = var.t0_redistribution_rules
    content {
      name  = rule.value.name
      types = rule.value.types
      bgp   = rule.value.bgp
      ospf  = rule.value.ospf
    }
  }

  depends_on = [nsxt_policy_tier0_gateway.t0]
}
