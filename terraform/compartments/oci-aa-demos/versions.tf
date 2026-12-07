terraform {
  required_version = ">= 1.12.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 9.15"
    }
  }

  # WARNING: bucketDemosWEB currently has active bucket-wide Pre-Authenticated
  # Requests (PARs). Revoke or scope those PARs to app prefixes before relying
  # on remote state for production secrets, or migrate to a dedicated bucket.
  backend "oci" {
    bucket              = "bucketDemosWEB"
    namespace           = "id39lkzyqahe"
    region              = "us-ashburn-1"
    key                 = "state/oci-aa-demos.tfstate"
    auth                = "ApiKey"
    config_file_profile = "DEFAULT"
  }
}
