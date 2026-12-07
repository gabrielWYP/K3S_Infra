terraform {
  required_version = ">= 1.12.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 9.15"
    }
  }

  backend "oci" {
    bucket              = "bucketDemosWEB"
    namespace           = "id39lkzyqahe"
    region              = "us-ashburn-1"
    key                 = "state/lab3-cloud.tfstate"
    auth                = "ApiKey"
    config_file_profile = "DEFAULT"
  }
}
