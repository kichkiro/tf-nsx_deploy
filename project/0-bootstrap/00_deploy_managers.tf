data "vsphere_datacenter" "datacenter" {
  name = var.mgr_datacenter
}

data "vsphere_compute_cluster" "cluster" {
  name          = var.mgr_cluster
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_datastore" "datastore" {
  name          = var.mgr_datastore
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_network" "portgroup" {
  name          = var.mgr_portgroup
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_host" "host" {
  name          = var.mgr_esxi
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_resource_pool" "rp" {
  name          = format("%s%s", data.vsphere_compute_cluster.cluster.name, "/Resources")
  datacenter_id = data.vsphere_datacenter.datacenter.id
}

data "vsphere_ovf_vm_template" "ovf" {
  name                      = "nsx-manager-ova"
  datastore_id              = data.vsphere_datastore.datastore.id
  host_system_id            = data.vsphere_host.host.id
  resource_pool_id          = data.vsphere_resource_pool.rp.id
  local_ovf_path            = var.mgr_ovf_path
  allow_unverified_ssl_cert = var.mgr_allow_unverified_ssl_cert
  deployment_option         = var.mgr_deployment_size
  ovf_network_map           = { "Network 1" = data.vsphere_network.portgroup.id }
}

resource "vsphere_virtual_machine" "nsx-manager" {
  for_each         = var.mgr_nodes
  name             = each.value.vmname
  datacenter_id    = data.vsphere_datacenter.datacenter.id
  resource_pool_id = data.vsphere_resource_pool.rp.id
  datastore_id     = data.vsphere_ovf_vm_template.ovf.datastore_id
  num_cpus         = data.vsphere_ovf_vm_template.ovf.num_cpus
  memory           = data.vsphere_ovf_vm_template.ovf.memory
  guest_id         = data.vsphere_ovf_vm_template.ovf.guest_id
  scsi_type        = data.vsphere_ovf_vm_template.ovf.scsi_type

  dynamic "network_interface" {
    for_each = data.vsphere_ovf_vm_template.ovf.ovf_network_map
    content {
      network_id = network_interface.value
    }
  }

  wait_for_guest_net_timeout = 60
  wait_for_guest_ip_timeout  = 60

  ovf_deploy {
    allow_unverified_ssl_cert = var.mgr_allow_unverified_ssl_cert
    local_ovf_path            = data.vsphere_ovf_vm_template.ovf.local_ovf_path
    disk_provisioning         = var.mgr_disk_provisioning
    deployment_option         = var.mgr_deployment_size
    ovf_network_map           = data.vsphere_ovf_vm_template.ovf.ovf_network_map
  }

  vapp {
    properties = {
      "nsx_grub_passwd"        = var.mgr_grub_password
      "nsx_grub_menu_timeout"  = var.mgr_grub_menu_timeout
      "nsx_passwd_0"           = var.mgr_password
      "nsx_cli_passwd_0"       = var.mgr_cli_password
      "nsx_cli_audit_passwd_0" = var.mgr_cli_audit_password
      "nsx_cli_username"       = var.mgr_cli_username
      "nsx_cli_audit_username" = var.mgr_cli_audit_username
      "nsx_hostname"           = each.value.hostname
      "nsx_role"               = "NSX Manager"
      "nsx_ip_0"               = each.value.ipv4
      "nsx_netmask_0"          = var.mgr_netmask
      "nsx_gateway_0"          = var.mgr_gateway
      "nsx_ip6_0"              = each.value.ipv6
      "nsx_netmask6_0"         = var.mgr_netmask6
      "nsx_gateway6_0"         = var.mgr_gateway6
      "nsx_dns1_0"             = join(",", var.mgr_dns)
      "nsx_domain_0"           = var.mgr_domain
      "nsx_ntp_0"              = var.mgr_ntp
      "nsx_isSSHEnabled"       = var.mgr_enable_ssh ? "True" : "False"
      "nsx_allowSSHRootLogin"  = var.mgr_enable_root ? "True" : "False"
      "nsx_swIntegrityCheck"   = var.mgr_integrity_check ? "True" : "False"
    }
  }
  lifecycle {
    ignore_changes = [
      vapp,           # Enable this to ignore all vapp properties if the plan is re-run
      host_system_id, # Avoids moving the VM back to the host it was deployed to if DRS has relocated it
      num_cores_per_socket,
      sync_time_with_host_periodically
    ]
  }
}

resource "null_resource" "nsxt_manager_api_ready" {
  depends_on = [vsphere_virtual_machine.nsx-manager]
  provisioner "local-exec" {
    command = "python3 ${path.root}/../scripts/wait_nsx_api_ready.py"
  }
}
