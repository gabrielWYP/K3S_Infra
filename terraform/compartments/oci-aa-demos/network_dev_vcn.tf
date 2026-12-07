# Secondary VCN (VCN_DEV - 50.1.0.0/16) in OCI-AA-DEMOS.
# NOTE: Unused peering demo VCN (0 workloads). CIDR 50.1.0.0/16 is non-RFC1918.

resource "oci_core_vcn" "vcn_dev" {
  compartment_id = var.compartment_ocid
  display_name   = "VCN_DEV"
  cidr_blocks    = ["50.1.0.0/16"]
  dns_label      = "vcndev"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_local_peering_gateway" "lp_gw" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_dev.id
  display_name   = "LP-GW"
  peer_id        = oci_core_local_peering_gateway.lpg_prd_dev.id
  route_table_id = oci_core_vcn.vcn_dev.default_route_table_id

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_route_table" "route_table_privado_dev" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn_dev.id
  display_name   = "Route Table PRivado"

  route_rules {
    description       = "A PRD"
    destination       = "10.0.2.0/24"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_local_peering_gateway.lp_gw.id
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_default_security_list" "default_sl_vcn_dev" {
  manage_default_resource_id = oci_core_vcn.vcn_dev.default_security_list_id
  display_name               = "Default Security List for VCN_DEV"

  egress_security_rules {
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "all"
    stateless        = false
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
    source      = "50.1.0.0/16"
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 3
    }
  }

  ingress_security_rules {
    description = "Ping Req"
    protocol    = "1"
    source      = "10.0.2.0/24"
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

resource "oci_core_subnet" "sn_privada_01" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.vcn_dev.id
  display_name               = "SN_Privada_01"
  cidr_block                 = "50.1.248.0/22"
  dns_label                  = "snprivada01"
  prohibit_public_ip_on_vnic = true
  prohibit_internet_ingress  = true
  route_table_id             = oci_core_route_table.route_table_privado_dev.id
  security_list_ids          = [oci_core_vcn.vcn_dev.default_security_list_id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
