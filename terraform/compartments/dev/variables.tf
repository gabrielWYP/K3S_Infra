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
  description = "OCID of the DEV compartment."
  type        = string
  default     = "ocid1.compartment.oc1..aaaaaaaahiuqxwrrwaapcsflcem5xbpmx7qt4ox246vuvclpemqc54qavv7a"
}

variable "app_compartment_ocid" {
  description = "OCID of the DEV/APP subcompartment."
  type        = string
  default     = "ocid1.compartment.oc1..aaaaaaaapwl554cjggiamqvajdraafbf5eosvdbpzmdnch6wx53dffz3j2fq"
}

variable "db_compartment_ocid" {
  description = "OCID of the DEV/DB subcompartment."
  type        = string
  default     = "ocid1.compartment.oc1..aaaaaaaawyxhl36du5adpdrn7nas5tdfwhckc5yhvwyagdb4xs7mvqkb5adq"
}
