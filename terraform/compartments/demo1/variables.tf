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
  description = "OCID of the DEMO1 compartment."
  type        = string
  default     = "ocid1.compartment.oc1..aaaaaaaalcdiwxqejjpzy7uukxnul46erqpdth4dgib7cqoa2srtdf7lz27a"
}
