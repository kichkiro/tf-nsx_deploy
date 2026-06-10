resource "nsxt_policy_ip_pool" "tep_pool_host" {
  display_name = var.pool_host_name
}

resource "nsxt_policy_ip_pool_static_subnet" "tep_subnet_host" {
  display_name = var.pool_host_subnet_name
  pool_path    = nsxt_policy_ip_pool.tep_pool_host.path
  cidr         = var.pool_host_cidr
  gateway      = var.pool_host_gateway
  allocation_range {
    start = var.pool_host_start_ip
    end   = var.pool_host_end_ip
  }
}

resource "nsxt_policy_ip_pool" "tep_pool_edge" {
  display_name = var.pool_edge_name
}

resource "nsxt_policy_ip_pool_static_subnet" "tep_subnet_edge" {
  display_name = var.pool_edge_subnet_name
  pool_path    = nsxt_policy_ip_pool.tep_pool_edge.path
  cidr         = var.pool_edge_cidr
  gateway      = var.pool_edge_gateway
  allocation_range {
    start = var.pool_edge_start_ip
    end   = var.pool_edge_end_ip
  }
}
