output "compartment_ids" {
  description = "Map of OCI compartment OCIDs across the tenancy."
  value = {
    root         = var.tenancy_ocid
    prd          = oci_identity_compartment.prd.id
    prd_app      = oci_identity_compartment.prd_app.id
    prd_db       = oci_identity_compartment.prd_db.id
    dev          = oci_identity_compartment.dev.id
    dev_app      = oci_identity_compartment.dev_app.id
    dev_db       = oci_identity_compartment.dev_db.id
    oci_aa_demos = oci_identity_compartment.oci_aa_demos.id
    lab3_cloud   = oci_identity_compartment.lab3_cloud.id
    demo1        = oci_identity_compartment.demo1.id
  }
}
