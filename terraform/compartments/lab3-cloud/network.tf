# LAB3_CLOUD networking resources.
# NOTE: University Lab 3 environment with zero compute instances currently running.
# CIDR 70.1.0.0/16 is non-RFC1918 public address space.

data "oci_core_services" "all_iad_services" {
  filter {
    name   = "name"
    values = ["All IAD Services In Oracle Services Network"]
  }
}

resource "oci_core_vcn" "vcn_lab3" {
  compartment_id = var.compartment_ocid
  display_name   = "VCN_LAB3"
  cidr_blocks    = ["70.1.0.0/16"]
  dns_label      = "vcnlab3"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_internet_gateway" "igw_lab3" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_lab3.id
  display_name   = "IGW_LAB3"
  enabled        = true

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_nat_gateway" "ngw_lab3" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_lab3.id
  display_name   = "NGW_LAB3"
  block_traffic  = false

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_service_gateway" "swg_lab3" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_lab3.id
  display_name   = "SWG_LAB3"

  services {
    service_id = data.oci_core_services.all_iad_services.services[0].id
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_local_peering_gateway" "lpg_lab3" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_lab3.id
  display_name   = "LPG_LAB3"
  peer_id        = var.peer_lpg_oci_aa_demos_ocid

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_route_table" "route_table_lab3" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_lab3.id
  display_name   = "Route Table LAB3"

  route_rules {
    description       = "Lab3_CLOUD"
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.igw_lab3.id
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_route_table" "rt_privada" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_lab3.id
  display_name   = "RT_PRIVADA"

  route_rules {
    description       = "salida a net priv"
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_nat_gateway.ngw_lab3.id
  }

  route_rules {
    description       = "Ver problema de SQL Heatwave"
    destination       = data.oci_core_services.all_iad_services.services[0].cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
    network_entity_id = oci_core_service_gateway.swg_lab3.id
  }

  route_rules {
    description       = "Peering hacia Priv OCI-AA-DEMOS"
    destination       = "10.0.2.0/24"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_local_peering_gateway.lpg_lab3.id
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_default_security_list" "default_sl_vcn_lab3" {
  manage_default_resource_id = oci_core_vcn.vcn_lab3.default_security_list_id
  display_name               = "Default Security List for VCN_LAB3"

  egress_security_rules {
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "all"
    stateless        = false
  }

  egress_security_rules {
    destination      = "70.1.2.0/24"
    destination_type = "CIDR_BLOCK"
    protocol         = "6"
    stateless        = false

    tcp_options {
      min = 80
      max = 80
    }
  }

  egress_security_rules {
    destination      = "70.1.2.0/24"
    destination_type = "CIDR_BLOCK"
    protocol         = "6"
    stateless        = false

    tcp_options {
      min = 80
      max = 80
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
    source      = "70.1.0.0/16"
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 3
    }
  }

  ingress_security_rules {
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
    protocol    = "6"
    source      = "70.1.3.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 80
      max = 80
    }
  }

  dynamic "ingress_security_rules" {
    for_each = [80, 8080, 443, 22]
    content {
      description = "TCP HTTP, WEB2, HTTPS, 443,22"
      protocol    = "6"
      source      = "70.1.2.0/24"
      source_type = "CIDR_BLOCK"
      stateless   = false

      tcp_options {
        min = ingress_security_rules.value
        max = ingress_security_rules.value
      }
    }
  }

  ingress_security_rules {
    description = "Get de las apis"
    protocol    = "6"
    source      = "70.1.2.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 8000
      max = 8000
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_security_list" "sl_privado" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_lab3.id
  display_name   = "SL_PRIVADO"

  egress_security_rules {
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "all"
    stateless        = false
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "70.1.3.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "70.1.3.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 3306
      max = 3306
    }
  }

  ingress_security_rules {
    description = "SSH, MySQL"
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
    description = "SSH, MySQL"
    protocol    = "6"
    source      = "70.1.2.0/24"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 3306
      max = 3306
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_subnet" "lab3_publica" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.vcn_lab3.id
  display_name               = "LAB3_Publica"
  cidr_block                 = "70.1.3.0/24"
  dns_label                  = "lab3publica"
  prohibit_public_ip_on_vnic = false
  prohibit_internet_ingress  = false
  route_table_id             = oci_core_route_table.route_table_lab3.id
  security_list_ids          = [oci_core_vcn.vcn_lab3.default_security_list_id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_subnet" "lab3_privada" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.vcn_lab3.id
  display_name               = "LAB3_Privada"
  cidr_block                 = "70.1.2.0/24"
  dns_label                  = "lab3privada"
  prohibit_public_ip_on_vnic = true
  prohibit_internet_ingress  = true
  route_table_id             = oci_core_route_table.rt_privada.id
  security_list_ids          = [oci_core_security_list.sl_privado.id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
