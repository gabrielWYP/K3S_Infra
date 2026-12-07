# PRD Object Storage buckets (both currently empty: 0 objects).
# NOTE: An orphaned 47 GB manual boot volume backup (Backup_KVM,
# ocid1.bootvolumebackup.oc1.iad.abuwcljsgjx355uhjbzqznps7ckdy3jl5decc36tbthwcvswyxu6vl6ih5ra)
# also exists in PRD; its source boot volume was deleted, so it is documented in
# terraform/AUDIT_UNUSED_RESOURCES.md rather than managed as a recreatable resource.

resource "oci_objectstorage_bucket" "bronze" {
  compartment_id        = var.compartment_ocid
  namespace             = var.object_storage_namespace
  name                  = "Bronze"
  access_type           = "NoPublicAccess"
  storage_tier          = "Standard"
  versioning            = "Disabled"
  object_events_enabled = false

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_objectstorage_bucket" "silver" {
  compartment_id        = var.compartment_ocid
  namespace             = var.object_storage_namespace
  name                  = "Silver"
  access_type           = "NoPublicAccess"
  storage_tier          = "Standard"
  versioning            = "Disabled"
  object_events_enabled = false

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
