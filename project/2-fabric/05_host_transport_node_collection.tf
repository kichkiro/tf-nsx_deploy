data "vsphere_compute_cluster" "vsphere_cluster" {
  name          = var.host_transport_node_profile_cluster
  datacenter_id = data.vsphere_datacenter.host_datacenter.id
}

data "nsxt_compute_collection" "compute_cluster_collection" {
  depends_on   = [data.nsxt_compute_manager_realization.vcenter]
  display_name = data.vsphere_compute_cluster.vsphere_cluster.name
  origin_id    = nsxt_compute_manager.vcenter.id
}

resource "nsxt_policy_host_transport_node_collection" "host_transport_node_collection" {
  display_name                = var.host_transport_node_profile_name
  compute_collection_id       = data.nsxt_compute_collection.compute_cluster_collection.id
  transport_node_profile_path = nsxt_policy_host_transport_node_profile.host_transport_node_profile.path
  remove_nsx_on_destroy       = true
  depends_on = [
    data.nsxt_compute_manager_realization.vcenter,
    nsxt_policy_host_transport_node_profile.host_transport_node_profile,
  ]
}

data "nsxt_policy_host_transport_node_collection_realization" "host_transport_node_collection" {
  depends_on = [nsxt_policy_host_transport_node_collection.host_transport_node_collection]
  path       = nsxt_policy_host_transport_node_collection.host_transport_node_collection.path
  timeout    = 3600
}
