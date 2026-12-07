output "compartment_ids" {
  description = "DEV compartment hierarchy OCIDs."
  value = {
    dev     = var.compartment_ocid
    dev_app = var.app_compartment_ocid
    dev_db  = var.db_compartment_ocid
  }
}
