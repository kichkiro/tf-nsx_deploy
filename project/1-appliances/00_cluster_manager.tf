locals {
  mgr_cluster_join_nodes = {
    for k, v in var.mgr_nodes : k => v if v.ipv4 != var.provider_nsx_ipv4
  }
}

resource "nsxt_manager_cluster" "manager_cluster" {
  dynamic "node" {
    for_each = local.mgr_cluster_join_nodes
    content {
      ip_address = node.value.ipv4
      username   = var.provider_nsx_user
      password   = var.provider_nsx_pass
    }
  }
  api_probing {
    enabled  = true
    delay    = 600
    interval = 10
    timeout  = 1800
  }
}
