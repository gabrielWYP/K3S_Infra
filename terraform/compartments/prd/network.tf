# PRD networking resources.
# NOTE: CIDR 30.1.0.0/16 is non-RFC1918 address space; zero compute workloads
# currently run in PRD, PRD/APP, or PRD/DB.

resource "oci_core_vcn" "vcn_prd" {
  compartment_id = var.compartment_ocid
  display_name   = "VCN_PRD"
  cidr_blocks    = ["30.1.0.0/16"]
  dns_label      = "gabovnc"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_internet_gateway" "internet_publico" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_prd.id
  display_name   = "Internet_Publico"
  enabled        = true

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_route_table" "route_table_para_oci" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_prd.id
  display_name   = "RouteTableParaOCI"

  route_rules {
    description       = "pruebas"
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.internet_publico.id
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_security_list" "sl_publico" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_prd.id
  display_name   = "SL_PUBLICO"

  egress_security_rules {
    description      = "Para salir"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "all"
    stateless        = false
  }

  ingress_security_rules {
    description = "SSH Trafico"
    protocol    = "6"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    tcp_options {
      min = 22
      max = 22
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_security_list" "sl_privado" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_prd.id
  display_name   = "SL_PRIVADO"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_subnet" "sn_pub_01" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.vcn_prd.id
  display_name               = "SN_PUB_01"
  cidr_block                 = "30.1.1.0/24"
  dns_label                  = "snpub01"
  prohibit_public_ip_on_vnic = false
  prohibit_internet_ingress  = false
  route_table_id             = oci_core_route_table.route_table_para_oci.id
  security_list_ids          = [oci_core_security_list.sl_publico.id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_subnet" "sn_priv_01" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.vcn_prd.id
  display_name               = "SN_PRIV_01"
  cidr_block                 = "30.1.2.0/24"
  dns_label                  = "snpriv01"
  prohibit_public_ip_on_vnic = true
  prohibit_internet_ingress  = true
  route_table_id             = oci_core_vcn.vcn_prd.default_route_table_id
  security_list_ids          = [oci_core_security_list.sl_privado.id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
