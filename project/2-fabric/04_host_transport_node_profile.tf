data "vsphere_datacenter" "host_datacenter" {
  name = var.host_transport_node_profile_datacenter
}

data "vsphere_distributed_virtual_switch" "mgmt_vds" {
  name          = var.host_transport_node_profile_vds
  datacenter_id = data.vsphere_datacenter.host_datacenter.id
}

locals {
  host_uplink_pairs = [
    for u in var.uplp_host_uplinks : {
      nsx_uplink_name = u.nsx_uplink_name
      vds_uplink_name = data.vsphere_distributed_virtual_switch.mgmt_vds.uplinks[u.vds_uplink_index]
    }
  ]
}

resource "nsxt_policy_host_transport_node_profile" "host_transport_node_profile" {
  depends_on = [
    data.nsxt_compute_manager_realization.vcenter,
    nsxt_policy_ip_pool_static_subnet.tep_subnet_host,
  ]
  display_name = var.host_transport_node_profile_name
  standard_host_switch {
    host_switch_id   = data.vsphere_distributed_virtual_switch.mgmt_vds.id
    host_switch_mode = "STANDARD"
    ip_assignment {
      static_ip_pool = nsxt_policy_ip_pool.tep_pool_host.path
    }
    transport_zone_endpoint {
      transport_zone = nsxt_policy_transport_zone.tz_overlay.path
    }
    uplink_profile   = nsxt_policy_uplink_host_switch_profile.host_uplink_profile.path
    is_migrate_pnics = false
    dynamic "uplink" {
      for_each = local.host_uplink_pairs
      content {
        uplink_name     = uplink.value.nsx_uplink_name
        vds_uplink_name = uplink.value.vds_uplink_name
      }
    }
  }
}
