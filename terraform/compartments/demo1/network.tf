# DEMO1 networking resources.
# NOTE: This VCN has zero subnets and zero workloads (unused demo leftover).
# CIDR 80.1.0.0/16 is non-RFC1918 public address space.

resource "oci_core_vcn" "vnc_demo1" {
  compartment_id = var.compartment_ocid
  display_name   = "VNC_DEMO1"
  cidr_blocks    = ["80.1.0.0/16"]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_internet_gateway" "igw_demo1" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vnc_demo1.id
  display_name   = "IGW_DEMO1"
  enabled        = true

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_route_table" "rt_demo1_pub" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vnc_demo1.id
  display_name   = "RT_DEMO1_PUB"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.igw_demo1.id
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_core_security_list" "fw_demo1_pub" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vnc_demo1.id
  display_name   = "FW_DEMO1_PUB"

  egress_security_rules {
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "6"
    stateless        = false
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
