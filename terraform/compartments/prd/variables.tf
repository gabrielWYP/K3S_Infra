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
  description = "OCID of the PRD compartment."
  type        = string
  default     = "ocid1.compartment.oc1..aaaaaaaamy5kkw27nonethwdysn4vlah6sk4ebt27a3b6gtjygt73jbjrkra"
}

variable "app_compartment_ocid" {
  description = "OCID of the PRD/APP subcompartment (currently empty)."
  type        = string
  default     = "ocid1.compartment.oc1..aaaaaaaafqkxxnax6oaqvnikwvwfpg74v3a23tmlv7ws4etqrtlshjnrl64q"
}

variable "db_compartment_ocid" {
  description = "OCID of the PRD/DB subcompartment (currently empty)."
  type        = string
  default     = "ocid1.compartment.oc1..aaaaaaaaykl4ku3uc2wg35pcw3azruvr37jzf64uzelnizn3mwjycvy5fbkq"
}
