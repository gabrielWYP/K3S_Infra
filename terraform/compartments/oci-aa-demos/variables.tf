variable "oci_config_file_profile" {
  description = "Profile name in ~/.oci/config used for API key authentication."
  type        = string
  default     = "DEFAULT"
}

variable "region" {
  description = "OCI region identifier."
  type        = string
  default     = "us-ashburn-1"
}

variable "object_storage_namespace" {
  description = "OCI Object Storage namespace for the tenancy."
  type        = string
  default     = "id39lkzyqahe"
}

variable "compartment_ocid" {
  description = "OCID of the OCI-AA-DEMOS compartment."
  type        = string
  default     = "ocid1.compartment.oc1..aaaaaaaahrmxv35443m3ntdva3fp3tmz3pfyfnaysjbhx3pi4snqbtwn2qrq"
}

variable "wireguard_gateway_private_ip_ocid" {
  description = "Primary Private IP OCID of GABO_VM_ARM (10.0.2.30) used as next-hop for 10.200.0.0/16."
  type        = string
  default     = "ocid1.privateip.oc1.iad.abuwcljtcpo4mfaiaosyj7zw6i4dqwmziuxefzbkqnnyf53i5nu7yybhp2mq"
}

variable "free_lb_private_ip_ocid" {
  description = "Private IP OCID assigned to reserved public IP IP_Gabo_Nueva (157.151.165.226) for Free_LB_gabo."
  type        = string
  default     = "ocid1.privateip.oc1.iad.abuwcljsxsjrbd6gcczr4yk7yzpvgyrijab2gf5wpfiajqrbexyuk46n2byq"
}

variable "lab3_vcn_ocid" {
  description = "OCID of VCN_LAB3 in LAB3_CLOUD (referenced by Autonomous Database ACL)."
  type        = string
  default     = "ocid1.vcn.oc1.iad.amaaaaaaiftoztqafqrejpz7uk5vlbthkat7inbg2f6xbmnc34fdzvmdcziq"
}
