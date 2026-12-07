# LAB3_CLOUD Network Security Group and rules

resource "oci_core_network_security_group" "nsg_lab3" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_lab3.id
  display_name   = "NSG-LAB3"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

locals {
  nsg_lab3_rules = {
    ping_pub      = { id = "5CC8FD", dir = "INGRESS", proto = "1", src = "70.1.3.0/24", icmp_type = 8, desc = "Ping Trafic Echo" }
    ssh_pub       = { id = "C731CE", dir = "INGRESS", proto = "6", src = "70.1.3.0/24", tcp_port = 22, desc = "SSH TCP" }
    http_pub      = { id = "EB298B", dir = "INGRESS", proto = "6", src = "70.1.3.0/24", tcp_port = 80, desc = "HTTP" }
    https_pub     = { id = "D8CE5D", dir = "INGRESS", proto = "6", src = "70.1.3.0/24", tcp_port = 443, desc = "HTTPS" }
    ftp_pub       = { id = "11B4B5", dir = "INGRESS", proto = "6", src = "70.1.3.0/24", tcp_port = 21, desc = "FTP" }
    egress_all    = { id = "C96B07", dir = "EGRESS", proto = "all", dst = "0.0.0.0/0", desc = "Egreso hacia afuera a todos" }
    fs_tcp_111    = { id = "CEC16F", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_port = 111, desc = "TCP para FS" }
    fs_tcp_2048   = { id = "414C4A", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_port = 2048, desc = "TCP para FS" }
    fs_tcp_2049   = { id = "2B5245", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_port = 2049, desc = "TCP para FS" }
    fs_tcp_2050   = { id = "63F672", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_port = 2050, desc = "TCP para FS" }
    fs_udp_111    = { id = "DE155A", dir = "INGRESS", proto = "17", src = "0.0.0.0/0", udp_port = 111, desc = "UDP para FS" }
    fs_udp_2048   = { id = "AE907C", dir = "INGRESS", proto = "17", src = "0.0.0.0/0", udp_port = 2048, desc = "UDP para FS" }
    http_8080_pub = { id = "3925FC", dir = "INGRESS", proto = "6", src = "70.1.3.0/24", tcp_port = 8080, desc = "otro puerto para el otro server" }
    ping_priv     = { id = "5213D4", dir = "INGRESS", proto = "1", src = "70.1.2.0/24", icmp_type = 8, desc = "PING" }
    http_priv     = { id = "78D37E", dir = "INGRESS", proto = "6", src = "70.1.2.0/24", tcp_port = 80, desc = "Allow misma red" }
    https_priv    = { id = "A3107D", dir = "INGRESS", proto = "6", src = "70.1.2.0/24", tcp_port = 443, desc = "Allow misma red" }
    http_8080_prv = { id = "7E74E0", dir = "INGRESS", proto = "6", src = "70.1.2.0/24", tcp_port = 8080, desc = "Allow misma red" }
    ftp_priv      = { id = "80E8E9", dir = "INGRESS", proto = "6", src = "70.1.2.0/24", tcp_port = 21, desc = "Allow misma red" }
    ssh_priv      = { id = "5CC619", dir = "INGRESS", proto = "6", src = "70.1.2.0/24", tcp_port = 22, desc = "Allow misma red" }
    mysql_priv    = { id = "41A4E8", dir = "INGRESS", proto = "6", src = "70.1.2.0/24", tcp_port = 3306, desc = "MySQL" }
    fastapi_8001  = { id = "9CCB5B", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_port = 8001, desc = "Abrir fastapi" }
    adb_1522      = { id = "BA6FD9", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_port = 1522, desc = "ADB" }
    adb_1521      = { id = "0DB78C", dir = "INGRESS", proto = "6", src = "0.0.0.0/0", tcp_port = 1521, desc = "ADB" }
    fastapi_priv  = { id = "58E413", dir = "INGRESS", proto = "6", src = "70.1.2.0/24", tcp_port = 8000, desc = "FastAPI" }
    lb_fastapi    = { id = "F59D22", dir = "INGRESS", proto = "6", src = "70.1.3.0/24", tcp_port = 8000, desc = "LB_FASTAPI" }
  }
}

resource "oci_core_network_security_group_security_rule" "nsg_lab3_rules" {
  for_each = local.nsg_lab3_rules

  network_security_group_id = oci_core_network_security_group.nsg_lab3.id
  direction                 = each.value.dir
  protocol                  = each.value.proto
  description               = each.value.desc
  stateless                 = false
  source                    = lookup(each.value, "src", null)
  source_type               = lookup(each.value, "src", null) != null ? "CIDR_BLOCK" : null
  destination               = lookup(each.value, "dst", null)
  destination_type          = lookup(each.value, "dst", null) != null ? "CIDR_BLOCK" : null

  dynamic "tcp_options" {
    for_each = lookup(each.value, "tcp_port", null) != null ? [each.value.tcp_port] : []
    content {
      destination_port_range {
        min = tcp_options.value
        max = tcp_options.value
      }
    }
  }

  dynamic "udp_options" {
    for_each = lookup(each.value, "udp_port", null) != null ? [each.value.udp_port] : []
    content {
      destination_port_range {
        min = udp_options.value
        max = udp_options.value
      }
    }
  }

  dynamic "icmp_options" {
    for_each = lookup(each.value, "icmp_type", null) != null ? [each.value.icmp_type] : []
    content {
      type = icmp_options.value
    }
  }
}
