# Serverless (OCI Functions) and Messaging (Queue) in OCI-AA-DEMOS

resource "oci_functions_application" "mi_app" {
  compartment_id = var.compartment_ocid
  display_name   = "MiApp"
  shape          = "GENERIC_ARM"
  subnet_ids     = [oci_core_subnet.public_subnet1.id]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_functions_function" "frutas" {
  application_id     = oci_functions_application.mi_app.id
  display_name       = "frutas"
  image              = "iad.ocir.io/id39lkzyqahe/frutas/frutas:0.0.4"
  memory_in_mbs      = "256"
  timeout_in_seconds = 30

  lifecycle {
    ignore_changes = [image_digest, defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_queue_queue" "ulima" {
  compartment_id                   = var.compartment_ocid
  display_name                     = "Ulima"
  retention_in_seconds             = 86400
  timeout_in_seconds               = 30
  visibility_in_seconds            = 30
  dead_letter_queue_delivery_count = 5
  channel_consumption_limit        = 100

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
