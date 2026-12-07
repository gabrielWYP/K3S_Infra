# Top-level compartments under root tenancy

resource "oci_identity_compartment" "prd" {
  compartment_id = var.tenancy_ocid
  name           = "PRD"
  description    = "PRD Compartment for Project - Cloud"
  enable_delete  = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_compartment" "prd_app" {
  compartment_id = oci_identity_compartment.prd.id
  name           = "APP"
  description    = "Application Compartment"
  enable_delete  = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_compartment" "prd_db" {
  compartment_id = oci_identity_compartment.prd.id
  name           = "DB"
  description    = "Database Compartment"
  enable_delete  = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_compartment" "dev" {
  compartment_id = var.tenancy_ocid
  name           = "DEV"
  description    = "DEV Compartment for Project - Cloud"
  enable_delete  = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_compartment" "dev_app" {
  compartment_id = oci_identity_compartment.dev.id
  name           = "APP"
  description    = "Application Compartment"
  enable_delete  = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_compartment" "dev_db" {
  compartment_id = oci_identity_compartment.dev.id
  name           = "DB"
  description    = "Database Comparment"
  enable_delete  = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_compartment" "oci_aa_demos" {
  compartment_id = var.tenancy_ocid
  name           = "OCI-AA-DEMOS"
  description    = "Demos for Infra Arch Cert"
  enable_delete  = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_compartment" "lab3_cloud" {
  compartment_id = var.tenancy_ocid
  name           = "LAB3_CLOUD"
  description    = "Compartment para el ejercicio 3 del lab3"
  enable_delete  = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_compartment" "demo1" {
  compartment_id = var.tenancy_ocid
  name           = "DEMO1"
  description    = "Compartimiento de Demo1"
  enable_delete  = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
