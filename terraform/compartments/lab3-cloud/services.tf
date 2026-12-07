# LAB3_CLOUD Bastion, Functions, Streaming, and Logging

resource "oci_bastion_bastion" "bastion_ulima_v2" {
  compartment_id               = var.compartment_ocid
  name                         = "BastionULIMAV2"
  bastion_type                 = "STANDARD"
  target_subnet_id             = oci_core_subnet.lab3_privada.id
  client_cidr_block_allow_list = ["0.0.0.0/0"]
  max_session_ttl_in_seconds   = 10800
  dns_proxy_status             = "DISABLED"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_functions_application" "lab4_functions" {
  compartment_id = var.compartment_ocid
  display_name   = "LAB_4_Functions"
  shape          = "GENERIC_X86"
  subnet_ids     = [oci_core_subnet.lab3_privada.id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_streaming_stream" "ulima" {
  name               = "ulima"
  partitions         = 1
  retention_in_hours = 48
  stream_pool_id     = "ocid1.streampool.oc1.iad.amaaaaaaiftoztqahvojlpkisli5pjo2vy6yltvnpdfg2nq3a3nxo4dfu57q"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_logging_log_group" "default_group_lab3" {
  compartment_id = var.compartment_ocid
  display_name   = "Default_Group_2025-1025-1820"
  description    = "The log group auto created for the users in selected compartment"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# NOTE: This service log references a deleted Load Balancer OCID (orphaned).
resource "oci_logging_log" "lb_error_orphaned" {
  display_name       = "lb_2025-1025-1813_error"
  log_group_id       = oci_logging_log_group.default_group_lab3.id
  log_type           = "SERVICE"
  is_enabled         = true
  retention_duration = 30

  configuration {
    compartment_id = var.compartment_ocid

    source {
      category    = "error"
      resource    = "ocid1.loadbalancer.oc1.iad.aaaaaaaarjykppiqap5jjvrzru2ntfgnvok7qyotrnkvd4pwidefu32tipda"
      service     = "loadbalancer"
      source_type = "OCISERVICE"
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
