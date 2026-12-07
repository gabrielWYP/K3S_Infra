provider "oci" {
  auth                = "ApiKey"
  config_file_profile = var.oci_config_file_profile
  region              = var.region
}
