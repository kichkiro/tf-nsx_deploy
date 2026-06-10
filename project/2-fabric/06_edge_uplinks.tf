locals {
  edge_uplink0 = var.uplp_edge_named_teamings[0]
  edge_uplink1 = var.uplp_edge_named_teamings[1]

  edge_uplink0_vds_name = data.vsphere_distributed_virtual_switch.mgmt_vds.uplinks[local.edge_uplink0.vds_uplink_index]
  edge_uplink1_vds_name = data.vsphere_distributed_virtual_switch.mgmt_vds.uplinks[local.edge_uplink1.vds_uplink_index]
}

resource "vsphere_distributed_port_group" "edge_uplink1" {
  name                            = var.edge_portgroup_uplink1
  distributed_virtual_switch_uuid = data.vsphere_distributed_virtual_switch.mgmt_vds.id
  type                            = "ephemeral"
  auto_expand                     = false
  teaming_policy                  = "failover_explicit"
  active_uplinks                  = [local.edge_uplink0_vds_name]
  standby_uplinks                 = [local.edge_uplink1_vds_name]
  vlan_range {
    min_vlan = 0
    max_vlan = 4094
  }
}

resource "vsphere_distributed_port_group" "edge_uplink2" {
  name                            = var.edge_portgroup_uplink2
  distributed_virtual_switch_uuid = data.vsphere_distributed_virtual_switch.mgmt_vds.id
  type                            = "ephemeral"
  auto_expand                     = false
  teaming_policy                  = "failover_explicit"
  active_uplinks                  = [local.edge_uplink1_vds_name]
  standby_uplinks                 = [local.edge_uplink0_vds_name]
  vlan_range {
    min_vlan = 0
    max_vlan = 4094
  }
}
