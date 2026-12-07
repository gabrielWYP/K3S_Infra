# PRD compartment-scoped IAM policies

resource "oci_identity_policy" "network_admin_policy" {
  compartment_id = var.compartment_ocid
  name           = "NetworkAdmin-Policy"
  description    = "For Network Admin Group"
  statements = [
    "Allow group 'Production'/'NetworkAdmin' to manage virtual-network-family in compartment PRD",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_identity_policy" "policys_on_production" {
  compartment_id = var.compartment_ocid
  name           = "Policys-on-Production"
  description    = "Policy for admins to create, change and delete policies"
  statements = [
    "Allow group Production/VaultAdmin to manage policies in compartment PRD",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
