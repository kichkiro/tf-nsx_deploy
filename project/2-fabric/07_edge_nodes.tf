data "vsphere_datastore" "edge_datastore" {
  name          = var.edge_datastore
  datacenter_id = data.vsphere_datacenter.host_datacenter.id
}

data "vsphere_network" "edge_mgmt_network" {
  name          = var.edge_portgroup_mgmt
  datacenter_id = data.vsphere_datacenter.host_datacenter.id
}

resource "nsxt_edge_transport_node" "edge" {
  depends_on = [
    data.nsxt_compute_manager_realization.vcenter,
    nsxt_policy_ip_pool_static_subnet.tep_subnet_edge,
    nsxt_policy_uplink_host_switch_profile.edge_uplink_profile,
    nsxt_policy_transport_zone.tz_overlay,
    nsxt_policy_transport_zone.tz_vlan,
    nsxt_policy_ip_pool.tep_pool_edge,
    vsphere_distributed_port_group.edge_uplink1,
    vsphere_distributed_port_group.edge_uplink2,
  ]
  for_each     = var.edge_nodes
  display_name = each.value.vmname

  deployment_config {
    form_factor = var.edge_size

    node_user_settings {
      cli_password   = var.edge_cli_password
      root_password  = var.edge_root_password
      audit_username = var.edge_audit_user
      audit_password = var.edge_audit_password
    }
    vm_deployment_config {
      vc_id                 = nsxt_compute_manager.vcenter.id
      compute_id            = data.vsphere_compute_cluster.vsphere_cluster.id
      storage_id            = data.vsphere_datastore.edge_datastore.id
      management_network_id = data.vsphere_network.edge_mgmt_network.id
      data_network_ids = [
        vsphere_distributed_port_group.edge_uplink1.id,
        vsphere_distributed_port_group.edge_uplink2.id,
      ]
      default_gateway_address = [each.value.mgmt_gateway]
      management_port_subnet {
        ip_addresses  = [each.value.mgmt_ip]
        prefix_length = each.value.mgmt_prefix
      }
    }
  }

  node_settings {
    hostname             = each.value.hostname
    dns_servers          = var.edge_dns
    ntp_servers          = var.edge_ntp
    enable_ssh           = var.edge_enable_ssh
    allow_ssh_root_login = var.edge_enable_root
  }

  standard_host_switch {
    ip_assignment {
      static_ip_pool = nsxt_policy_ip_pool.tep_pool_edge.realized_id
    }
    transport_zone_endpoint {
      transport_zone = nsxt_policy_transport_zone.tz_overlay.realized_id
    }
    transport_zone_endpoint {
      transport_zone = nsxt_policy_transport_zone.tz_vlan.realized_id
    }
    uplink_profile = nsxt_policy_uplink_host_switch_profile.edge_uplink_profile.realized_id
    dynamic "pnic" {
      for_each = var.uplp_edge_named_teamings
      content {
        device_name = "fp-eth${pnic.key}"
        uplink_name = pnic.value.nsx_uplink_name
      }
    }
  }
}

data "nsxt_transport_node_realization" "edge" {
  for_each = nsxt_edge_transport_node.edge
  id       = each.value.id
  timeout  = 3600
}
