output "vcn_id" {
  description = "OCID of VCN_LAB3."
  value       = oci_core_vcn.vcn_lab3.id
}

output "lpg_id" {
  description = "OCID of LPG_LAB3."
  value       = oci_core_local_peering_gateway.lpg_lab3.id
}
