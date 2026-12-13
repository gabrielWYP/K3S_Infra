# Load Balancers (HTTP/HTTPS Flexible LB + WireGuard UDP Network Load Balancer)
#
# NOTE: SSL certificate "Cert-Cloudflare-Multi" on Free_LB_gabo is managed out-of-band
# because OCI never returns TLS private keys via API.

resource "oci_load_balancer_load_balancer" "free_lb_gabo" {
  compartment_id             = var.compartment_ocid
  display_name               = "Free_LB_gabo"
  shape                      = "flexible"
  is_private                 = false
  subnet_ids                 = [oci_core_subnet.public_subnet1.id]
  network_security_group_ids = [oci_core_network_security_group.nsg_lb.id]

  shape_details {
    minimum_bandwidth_in_mbps = 10
    maximum_bandwidth_in_mbps = 10
  }

  reserved_ips {
    id = oci_core_public_ip.ip_gabo_nueva.id
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      reserved_ips,
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"],
    ]
  }
}

resource "oci_load_balancer_backend_set" "gabo_k3s_backend" {
  load_balancer_id = oci_load_balancer_load_balancer.free_lb_gabo.id
  name             = "Gabo_K3S_Backend"
  policy           = "ROUND_ROBIN"

  health_checker {
    protocol            = "HTTP"
    port                = 30080
    url_path            = "/health"
    return_code         = 200
    interval_ms         = 10000
    timeout_in_millis   = 3000
    retries             = 3
    response_body_regex = ""
  }
}

resource "oci_load_balancer_backend" "k3s_node" {
  load_balancer_id = oci_load_balancer_load_balancer.free_lb_gabo.id
  backendset_name  = oci_load_balancer_backend_set.gabo_k3s_backend.name
  ip_address       = "10.0.2.30"
  port             = 30080
  backup           = false
  drain            = false
  offline          = false
  weight           = 1
}

resource "oci_load_balancer_backend_set" "redes_failover" {
  load_balancer_id = oci_load_balancer_load_balancer.free_lb_gabo.id
  name             = "redes-failover"
  policy           = "ROUND_ROBIN"

  health_checker {
    protocol            = "HTTP"
    port                = 0
    url_path            = "/health"
    return_code         = 200
    interval_ms         = 5000
    timeout_in_millis   = 3000
    retries             = 2
    response_body_regex = ".*"
  }
}

resource "oci_load_balancer_backend" "redes_failover_primary" {
  load_balancer_id = oci_load_balancer_load_balancer.free_lb_gabo.id
  backendset_name  = oci_load_balancer_backend_set.redes_failover.name
  ip_address       = "10.0.2.30"
  port             = 30090
  backup           = false
  drain            = false
  offline          = false
  weight           = 1
}

resource "oci_load_balancer_backend" "redes_failover_backup" {
  load_balancer_id = oci_load_balancer_load_balancer.free_lb_gabo.id
  backendset_name  = oci_load_balancer_backend_set.redes_failover.name
  ip_address       = "10.200.10.100"
  port             = 80
  backup           = true
  drain            = false
  offline          = false
  weight           = 1
}

resource "oci_load_balancer_listener" "listener_full_strict" {
  load_balancer_id         = oci_load_balancer_load_balancer.free_lb_gabo.id
  name                     = "Listener_Full_Strict"
  default_backend_set_name = oci_load_balancer_backend_set.gabo_k3s_backend.name
  port                     = 443
  protocol                 = "HTTP"

  connection_configuration {
    idle_timeout_in_seconds = 300
  }

  ssl_configuration {
    certificate_name        = "Cert-Cloudflare-Multi"
    cipher_suite_name       = "oci-default-ssl-cipher-suite-v1"
    protocols               = ["TLSv1.2"]
    server_order_preference = "DISABLED"
    verify_depth            = 1
    verify_peer_certificate = false
  }
}

resource "oci_load_balancer_listener" "listener_http" {
  load_balancer_id         = oci_load_balancer_load_balancer.free_lb_gabo.id
  name                     = "listener_lb_2026-0111-1903"
  default_backend_set_name = oci_load_balancer_backend_set.gabo_k3s_backend.name
  port                     = 80
  protocol                 = "HTTP"

  connection_configuration {
    idle_timeout_in_seconds = 60
  }
}

resource "oci_load_balancer_listener" "listener_redes_failover" {
  load_balancer_id         = oci_load_balancer_load_balancer.free_lb_gabo.id
  name                     = "redes-failover"
  default_backend_set_name = oci_load_balancer_backend_set.redes_failover.name
  port                     = 8080
  protocol                 = "HTTP"

  connection_configuration {
    idle_timeout_in_seconds = 60
  }
}

# WireGuard UDP Network Load Balancer (150.136.230.57 -> 10.0.2.30:51820)

resource "oci_network_load_balancer_network_load_balancer" "nlb_wireguard" {
  compartment_id                 = var.compartment_ocid
  display_name                   = "nlb-wireguard"
  subnet_id                      = oci_core_subnet.public_subnet1.id
  network_security_group_ids     = [oci_core_network_security_group.nsg_nlb_wireguard.id]
  is_private                     = false
  is_preserve_source_destination = false
  is_symmetric_hash_enabled      = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_network_load_balancer_backend_set" "wg_backend" {
  network_load_balancer_id              = oci_network_load_balancer_network_load_balancer.nlb_wireguard.id
  name                                  = "wg-backend"
  policy                                = "FIVE_TUPLE"
  ip_version                            = "IPV4"
  is_preserve_source                    = false
  is_fail_open                          = false
  is_instant_failover_enabled           = false
  is_instant_failover_tcp_reset_enabled = true

  health_checker {
    protocol           = "TCP"
    port               = 22
    interval_in_millis = 10000
    timeout_in_millis  = 3000
    retries            = 3
  }
}

resource "oci_network_load_balancer_backend" "wg_gateway" {
  network_load_balancer_id = oci_network_load_balancer_network_load_balancer.nlb_wireguard.id
  backend_set_name         = oci_network_load_balancer_backend_set.wg_backend.name
  name                     = "10.0.2.30:51820"
  ip_address               = "10.0.2.30"
  port                     = 51820
  is_backup                = false
  is_drain                 = false
  is_offline               = false
  weight                   = 1
}

resource "oci_network_load_balancer_listener" "wg_udp" {
  network_load_balancer_id = oci_network_load_balancer_network_load_balancer.nlb_wireguard.id
  name                     = "wg-udp"
  default_backend_set_name = oci_network_load_balancer_backend_set.wg_backend.name
  port                     = 51820
  protocol                 = "UDP"
  ip_version               = "IPV4"
  is_ppv2enabled           = false
}
