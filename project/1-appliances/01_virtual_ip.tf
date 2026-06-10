resource "null_resource" "nsxt_manager_api_ready" {
  depends_on = [nsxt_manager_cluster.manager_cluster]
  provisioner "local-exec" {
    command = "python3 ${path.root}/../scripts/wait_nsx_api_ready.py"
  }
}

resource "nsxt_cluster_virtual_ip" "manager_cluster_vip" {
  ip_address = var.mgr_vip
  depends_on = [null_resource.nsxt_manager_api_ready]
}
