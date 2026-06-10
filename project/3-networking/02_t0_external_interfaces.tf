locals {
  interfaces_raw = {
    for key, iface in var.t0_external_interfaces :
    key => merge(iface, {
      uplink_key = split("_", key)[0]
    })
  }

  interfaces_by_uplink = {
    for uplink_key in distinct([for k, i in local.interfaces_raw : i.uplink_key]) :
    uplink_key => sort([
      for k, i in local.interfaces_raw : k if i.uplink_key == uplink_key
    ])
  }

  t0_external_interfaces = {
    for key, iface in local.interfaces_raw :
    key => merge(iface, {
      edge_member_index = index(
        local.interfaces_by_uplink[iface.uplink_key],
        key
      )
    })
  }

  edge_member_indexes = [0, 1]
}

data "nsxt_policy_edge_node" "member" {
  for_each = { for i in local.edge_member_indexes : tostring(i) => i }

  edge_cluster_path = data.nsxt_policy_edge_cluster.main.path
  member_index      = each.value
}

resource "nsxt_policy_tier0_gateway_interface" "external" {
  for_each = local.t0_external_interfaces

  display_name   = each.value.display_name
  type           = "EXTERNAL"
  gateway_path   = nsxt_policy_tier0_gateway.t0.path
  segment_path   = nsxt_policy_segment.t0_uplink[each.value.uplink_key].path
  subnets        = each.value.subnets
  edge_node_path = data.nsxt_policy_edge_node.member[tostring(each.value.edge_member_index)].path
  mtu            = 9000

  depends_on = [
    nsxt_policy_tier0_gateway.t0,
    nsxt_policy_segment.t0_uplink,
    data.nsxt_policy_edge_node.member,
  ]
}
