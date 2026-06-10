resource "nsxt_compute_manager" "vcenter" {
  display_name = var.provider_vsphere_fqdn
  server       = var.provider_vsphere_ipv4

  credential {
    username_password_login {
      username   = var.provider_vsphere_user
      password   = var.provider_vsphere_pass
      thumbprint = var.provider_vsphere_thumbprint
    }
  }
  create_service_account = true
  access_level_for_oidc  = "FULL"
  origin_type            = "vCenter"
  set_as_oidc_provider   = true
}

data "nsxt_compute_manager_realization" "vcenter" {
  depends_on = [nsxt_compute_manager.vcenter]
  id         = nsxt_compute_manager.vcenter.id
  timeout    = 600
}
