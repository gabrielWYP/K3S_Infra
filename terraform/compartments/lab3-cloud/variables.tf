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

variable "compartment_ocid" {
  description = "OCID of the LAB3_CLOUD compartment."
  type        = string
  default     = "ocid1.compartment.oc1..aaaaaaaae2b7lwqnidvoywcuz74oxkabrrubacuxd6ws6yv5tyxj5li3cpga"
}

variable "peer_lpg_oci_aa_demos_ocid" {
  description = "OCID of the peer Local Peering Gateway (LPG_LAB3) in OCI-AA-DEMOS demoVCN."
  type        = string
  default     = "ocid1.localpeeringgateway.oc1.iad.aaaaaaaaogjs7o53l4dwkob6gxaxbkln7ji3zrasa6zfgmti6c6nsxz4mlzq"
}
