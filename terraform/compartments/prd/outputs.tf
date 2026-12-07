output "vcn_id" {
  description = "OCID of VCN_PRD."
  value       = oci_core_vcn.vcn_prd.id
}

output "subnet_ids" {
  description = "OCIDs of PRD subnets."
  value = {
    public  = oci_core_subnet.sn_pub_01.id
    private = oci_core_subnet.sn_priv_01.id
  }
}

output "bucket_names" {
  description = "PRD Object Storage buckets."
  value = [
    oci_objectstorage_bucket.bronze.name,
    oci_objectstorage_bucket.silver.name,
  ]
}
