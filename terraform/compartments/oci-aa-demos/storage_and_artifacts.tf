# Object Storage Buckets and OCIR Container Repositories in OCI-AA-DEMOS

# Active shared bucket (~8.79 GB, 13,578 objects) + Terraform remote state backend.
# SECURITY WARNING: 6 active bucket-wide PARs exist on this bucket. See terraform/README.md.
resource "oci_objectstorage_bucket" "bucket_demos_web" {
  compartment_id        = var.compartment_ocid
  namespace             = var.object_storage_namespace
  name                  = "bucketDemosWEB"
  access_type           = "NoPublicAccess"
  storage_tier          = "Standard"
  versioning            = "Enabled"
  object_events_enabled = true

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# Unused empty bucket (0 objects)
resource "oci_objectstorage_bucket" "storage_bucket_pasivo" {
  compartment_id        = var.compartment_ocid
  namespace             = var.object_storage_namespace
  name                  = "StorageBucket-Pasivo"
  access_type           = "NoPublicAccess"
  storage_tier          = "Standard"
  versioning            = "Disabled"
  object_events_enabled = false

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# OCIR Container Repositories

resource "oci_artifacts_container_repository" "gabo_repo_publico_mysql" {
  compartment_id = var.compartment_ocid
  display_name   = "gabo-repo-publico/my-sql"
  is_public      = true
}
