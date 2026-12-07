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

variable "tenancy_ocid" {
  description = "OCID of the root OCI tenancy."
  type        = string
  default     = "ocid1.tenancy.oc1..aaaaaaaa3prup7mk34ojd7li2uaxjzy7svd4ctj4gmkk7ubkxwkmvlhyh3ba"
}

variable "budget_alert_recipients" {
  description = "Comma-separated email addresses notified by Budget_Mensual alert rule. Set via terraform.tfvars or TF_VAR_budget_alert_recipients."
  type        = string
  default     = ""
  sensitive   = true
}
