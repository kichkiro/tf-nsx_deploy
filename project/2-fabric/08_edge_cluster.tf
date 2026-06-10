resource "nsxt_edge_cluster" "edge_cluster" {
  depends_on   = [data.nsxt_transport_node_realization.edge]
  display_name = var.edge_cluster_name

  dynamic "member" {
    for_each = nsxt_edge_transport_node.edge
    content {
      transport_node_id = member.value.id
    }
  }
}
