# Primary active VCN (demoVCN - 10.0.0.0/16) hosting K3S, Uptime Kuma, LB, NLB, API GW, and Bastion.

data "oci_core_services" "all_iad_services" {
  filter {
    name   = "name"
    values = ["All IAD Services In Oracle Services Network"]
  }
}

data "oci_core_services" "iad_object_storage" {
  filter {
    name   = "name"
    values = ["OCI IAD Object Storage"]
  }
}

resource "oci_core_vcn" "demo_vcn" {
  compartment_id = var.compartment_ocid
  display_name   = "demoVCN"
  cidr_blocks    = ["10.0.0.0/16"]
  dns_label      = "demovcn"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_internet_gateway" "igw_demovcn" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "IGW_DEMOVCN"
  enabled        = true
  route_table_id = oci_core_vcn.demo_vcn.default_route_table_id

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_nat_gateway" "nat_subnet" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "NAT_Subnet"
  block_traffic  = false

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_service_gateway" "service_demovcn" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "SERVICE_DEMOVCN"

  services {
    service_id = data.oci_core_services.all_iad_services.services[0].id
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_local_peering_gateway" "lpg_prd_dev" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "LPG_PRD_DEV"

  lifecycle {
    ignore_changes = [peer_id, defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_local_peering_gateway" "lpg_lab3" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "LPG_LAB3"

  lifecycle {
    ignore_changes = [peer_id, defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_route_table" "demovcn_rt" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "DemoVCN_RT"

  route_rules {
    description       = "In and Out Traffic"
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.igw_demovcn.id
  }

  route_rules {
    destination       = data.oci_core_services.iad_object_storage.services[0].cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
    network_entity_id = oci_core_service_gateway.service_demovcn.id
  }

  route_rules {
    description       = "containerlab lab via WireGuard gateway"
    destination       = "10.200.0.0/16"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = var.wireguard_gateway_private_ip_ocid
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_route_table" "demo_rt_private" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "Demo-RT-Private"

  route_rules {
    description       = "For buckets!"
    destination       = data.oci_core_services.all_iad_services.services[0].cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
    network_entity_id = oci_core_service_gateway.service_demovcn.id
  }

  route_rules {
    description       = "NAT"
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_nat_gateway.nat_subnet.id
  }

  route_rules {
    description       = "Salida a la Subnet en DEV"
    destination       = "50.1.248.0/22"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_local_peering_gateway.lpg_prd_dev.id
  }

  route_rules {
    description       = "Peering hacia LAB3"
    destination       = "70.1.2.0/24"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_local_peering_gateway.lpg_lab3.id
  }

  route_rules {
    description       = "containerlab lab via WireGuard gateway"
    destination       = "10.200.0.0/16"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = var.wireguard_gateway_private_ip_ocid
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_default_security_list" "default_sl_demovcn" {
  manage_default_resource_id = oci_core_vcn.demo_vcn.default_security_list_id
  display_name               = "Default Security List for demoVCN"

  egress_security_rules {
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "all"
    stateless        = false
  }

  egress_security_rules {
    destination      = "10.0.2.0/24"
    destination_type = "CIDR_BLOCK"
    protocol         = "6"
    stateless        = false

    tcp_options {
      min = 8000
      max = 8000
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    protocol    = "1"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 3
      code = 4
    }
  }

  ingress_security_rules {
    protocol    = "1"
    source      = "10.0.0.0/16"
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 3
    }
  }

  ingress_security_rules {
    description = "Acceso a pings"
    protocol    = "1"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 8
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_security_list" "sl_demovcn" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "SL_DEMOVCN"

  egress_security_rules {
    description      = "TCP Egress"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "6"
    stateless        = false
  }

  ingress_security_rules {
    description = "Opening Traffic inbound from internet via SSH (port 22)"
    protocol    = "6"
    source      = "38.253.189.51/32"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    description = "Internet Casita"
    protocol    = "6"
    source      = "38.253.159.147/32"
    source_type = "CIDR_BLOCK"
    stateless   = false
  }

  dynamic "ingress_security_rules" {
    for_each = [7777, 5000, 7776]
    content {
      description = "Docker"
      protocol    = "6"
      source      = "0.0.0.0/0"
      source_type = "CIDR_BLOCK"
      stateless   = false

      tcp_options {
        min = ingress_security_rules.value
        max = ingress_security_rules.value
      }
    }
  }

  ingress_security_rules {
    description = "HTTPS"
    protocol    = "6"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 443
      max = 443
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_security_list" "sl_privado" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "SL_PRIVADO"

  egress_security_rules {
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "6"
    stateless        = false
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "10.0.3.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "10.0.3.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 3306
      max = 3306
    }
  }

  ingress_security_rules {
    description = "Permitir ping"
    protocol    = "1"
    source      = "50.1.248.0/22"
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 8
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "10.0.2.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    description = "MySQL desde Lab3 y SSH"
    protocol    = "6"
    source      = "70.1.2.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 3306
      max = 3306
    }
  }

  ingress_security_rules {
    description = "MySQL desde Lab3 y SSH"
    protocol    = "6"
    source      = "70.1.2.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    description = "Ping"
    protocol    = "1"
    source      = "70.1.2.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 8
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "10.0.1.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 8000
      max = 8000
    }
  }

  ingress_security_rules {
    description = "LB Ingress"
    protocol    = "6"
    source      = "10.0.1.95/32"
    source_type = "CIDR_BLOCK"
    stateless   = false
  }

  ingress_security_rules {
    description = "WireGuard from NLB subnet"
    protocol    = "17"
    source      = "10.0.1.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    udp_options {
      min = 51820
      max = 51820
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_security_list" "lab2_sl" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.demo_vcn.id
  display_name   = "LAB2_SL"

  egress_security_rules {
    description      = "Salida HTTP"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "6"
    stateless        = false

    tcp_options {
      min = 80
      max = 80
    }
  }

  egress_security_rules {
    description      = "Salida HTTPS"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "6"
    stateless        = false

    tcp_options {
      min = 443
      max = 443
    }
  }

  egress_security_rules {
    description      = "Destination Unreacheable"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "1"
    stateless        = false

    icmp_options {
      type = 3
    }
  }

  egress_security_rules {
    description      = "Source Quench"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "6"
    stateless        = false

    tcp_options {
      source_port_range {
        min = 4
        max = 4
      }
    }
  }

  egress_security_rules {
    description      = "Salida Libre"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "all"
    stateless        = false
  }

  ingress_security_rules {
    description = "SSH Remoto"
    protocol    = "6"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    description = "Ping (Echo Request)"
    protocol    = "1"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 8
    }
  }

  ingress_security_rules {
    description = "Ingreso HTTP"
    protocol    = "6"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 80
      max = 80
    }
  }

  ingress_security_rules {
    description = "Ingreso HTTPS"
    protocol    = "6"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 443
      max = 443
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "10.0.3.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 111
      max = 111
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "10.0.3.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 2048
      max = 2050
    }
  }

  ingress_security_rules {
    protocol    = "17"
    source      = "10.0.3.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    udp_options {
      min = 111
      max = 111
    }
  }

  ingress_security_rules {
    protocol    = "17"
    source      = "10.0.3.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    udp_options {
      min = 2048
      max = 2048
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_subnet" "public_subnet1" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.demo_vcn.id
  display_name               = "PublicSubnet1"
  cidr_block                 = "10.0.1.0/24"
  dns_label                  = "publicsubnet1"
  prohibit_public_ip_on_vnic = false
  prohibit_internet_ingress  = false
  route_table_id             = oci_core_route_table.demovcn_rt.id
  security_list_ids = [
    oci_core_vcn.demo_vcn.default_security_list_id,
    oci_core_security_list.sl_demovcn.id,
  ]

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_subnet" "private_subnet1" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.demo_vcn.id
  display_name               = "PrivateSubnet1"
  cidr_block                 = "10.0.2.0/24"
  dns_label                  = "privatesubnet1"
  prohibit_public_ip_on_vnic = true
  prohibit_internet_ingress  = true
  route_table_id             = oci_core_route_table.demo_rt_private.id
  security_list_ids          = [oci_core_security_list.sl_privado.id]

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# Unused lab subnets inside demoVCN (0 compute workloads)
resource "oci_core_subnet" "lab2_cloud" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.demo_vcn.id
  display_name               = "LAB2_CLOUD"
  cidr_block                 = "10.0.3.0/24"
  dns_label                  = "lab2cloud"
  prohibit_public_ip_on_vnic = false
  prohibit_internet_ingress  = false
  route_table_id             = oci_core_route_table.demovcn_rt.id
  security_list_ids          = [oci_core_security_list.lab2_sl.id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_subnet" "lab2_dr_recovery" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.demo_vcn.id
  display_name               = "Lab2-DR-Recovery"
  cidr_block                 = "10.0.4.0/24"
  dns_label                  = "lab2drrecovery"
  prohibit_public_ip_on_vnic = false
  prohibit_internet_ingress  = false
  route_table_id             = oci_core_route_table.demovcn_rt.id
  security_list_ids          = [oci_core_security_list.lab2_sl.id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_public_ip" "ip_gabo_nueva" {
  compartment_id = var.compartment_ocid
  display_name   = "IP_Gabo_Nueva"
  lifetime       = "RESERVED"
  private_ip_id  = var.free_lb_private_ip_ocid

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [private_ip_id, defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
