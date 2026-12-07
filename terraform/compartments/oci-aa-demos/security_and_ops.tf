# KMS Vault, Keys, Vault Secret, Bastion, Logging, IAM Policy, and Data Science in OCI-AA-DEMOS

resource "oci_kms_vault" "vault_gabo" {
  compartment_id = var.compartment_ocid
  display_name   = "VaultGabo"
  vault_type     = "DEFAULT"

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_kms_key" "encryption_key_gabo" {
  compartment_id      = var.compartment_ocid
  display_name        = "EncryptionKeyGabo"
  management_endpoint = oci_kms_vault.vault_gabo.management_endpoint
  protection_mode     = "HSM"

  key_shape {
    algorithm = "RSA"
    length    = 256
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_kms_key" "secrets_aes_gabo" {
  compartment_id      = var.compartment_ocid
  display_name        = "Secrets_AES_Gabo"
  management_endpoint = oci_kms_vault.vault_gabo.management_endpoint
  protection_mode     = "HSM"

  key_shape {
    algorithm = "AES"
    length    = 32
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# NOTE: Secret payload is managed out-of-band (auto-rotated every 180d for ADB).
resource "oci_vault_secret" "secret_for_adb" {
  compartment_id = var.compartment_ocid
  vault_id       = oci_kms_vault.vault_gabo.id
  key_id         = oci_kms_key.secrets_aes_gabo.id
  secret_name    = "Secret_for_ADB"
  description    = "Secret Gabo for ADB"

  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      secret_content,
      secret_generation_context,
      enable_auto_generation,
      rotation_config,
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"],
    ]
  }
}

resource "oci_bastion_bastion" "bastion_free_v2" {
  compartment_id               = var.compartment_ocid
  name                         = "BastionFreeV2"
  bastion_type                 = "STANDARD"
  target_subnet_id             = oci_core_subnet.public_subnet1.id
  client_cidr_block_allow_list = ["0.0.0.0/0"]
  max_session_ttl_in_seconds   = 10800
  dns_proxy_status             = "DISABLED"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# Log Groups and Service Logs

resource "oci_logging_log_group" "log_frutas" {
  compartment_id = var.compartment_ocid
  display_name   = "LogFrutas"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_logging_log" "mi_app_invoke" {
  display_name       = "MiApp_invoke"
  log_group_id       = oci_logging_log_group.log_frutas.id
  log_type           = "SERVICE"
  is_enabled         = true
  retention_duration = 30

  configuration {
    compartment_id = var.compartment_ocid

    source {
      category    = "invoke"
      resource    = oci_functions_application.mi_app.id
      service     = "functions"
      source_type = "OCISERVICE"
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_logging_log_group" "default_group_2025_1009_2105" {
  compartment_id = var.compartment_ocid
  display_name   = "Default_Group_2025-1009-2105"
  description    = "The log group auto created for the users in selected compartment"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_logging_log" "free_lb_error" {
  display_name       = "lb_2026-0111-1903_error"
  log_group_id       = oci_logging_log_group.default_group_2025_1009_2105.id
  log_type           = "SERVICE"
  is_enabled         = true
  retention_duration = 30

  configuration {
    compartment_id = var.compartment_ocid

    source {
      category    = "error"
      resource    = oci_load_balancer_load_balancer.free_lb_gabo.id
      service     = "loadbalancer"
      source_type = "OCISERVICE"
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# Orphaned log pointing to a deleted LB
resource "oci_logging_log" "old_lb_error_2025_1009" {
  display_name       = "lb_2025-1009-2105_error"
  log_group_id       = oci_logging_log_group.default_group_2025_1009_2105.id
  log_type           = "SERVICE"
  is_enabled         = true
  retention_duration = 30

  configuration {
    compartment_id = var.compartment_ocid

    source {
      category    = "error"
      resource    = "ocid1.loadbalancer.oc1.iad.aaaaaaaat6q4atvkjsfgoroocmzrj6jofv775lgwseqordusj2yykrtdyuta"
      service     = "loadbalancer"
      source_type = "OCISERVICE"
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

resource "oci_logging_log_group" "default_group_2025_1009_2053" {
  compartment_id = var.compartment_ocid
  display_name   = "Default_Group_2025-1009-2053"
  description    = "The log group auto created for the users in selected compartment"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# Orphaned log pointing to a deleted LB
resource "oci_logging_log" "old_lb_web_error" {
  display_name       = "LB_WEB"
  log_group_id       = oci_logging_log_group.default_group_2025_1009_2053.id
  log_type           = "SERVICE"
  is_enabled         = true
  retention_duration = 30

  configuration {
    compartment_id = var.compartment_ocid

    source {
      category    = "error"
      resource    = "ocid1.loadbalancer.oc1.iad.aaaaaaaazwm2q7ey7a46av7zfmf7zw3ajdcwnmnj62mv5a7zig7zbvebelwa"
      service     = "loadbalancer"
      source_type = "OCISERVICE"
    }
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# Compartment IAM Policy (OS Management Hub)

resource "oci_identity_policy" "osmh_policies" {
  compartment_id = var.compartment_ocid
  name           = "osmh-policies"
  description    = "Policy created by OS Management Hub policy advisor to use OS Management Hub service and Resource Discovery feature."
  statements = [
    "Allow group Default/osmh-admins to manage osmh-family in compartment OCI-AA-DEMOS",
    "Allow group Default/osmh-admins to manage management-agents in compartment OCI-AA-DEMOS",
    "Allow group Default/osmh-admins to manage management-agent-install-keys in compartment OCI-AA-DEMOS",
    "Allow group Default/osmh-admins to use appmgmt-family in compartment OCI-AA-DEMOS",
    "Allow group Default/osmh-admins to read metrics in compartment OCI-AA-DEMOS",
    "Allow group Default/osmh-operators to read osmh-family in compartment OCI-AA-DEMOS",
    "Allow group Default/osmh-operators to use appmgmt-family in compartment OCI-AA-DEMOS",
    "Allow group Default/osmh-operators to read metrics in compartment OCI-AA-DEMOS",
    "Allow dynamic-group Default/osmh-instances to {OSMH_MANAGED_INSTANCE_ACCESS} in compartment OCI-AA-DEMOS where request.principal.id = target.managed-instance.id",
    "Allow dynamic-group Default/osmh-instances to use metrics in compartment OCI-AA-DEMOS where target.metrics.namespace = 'oracle_appmgmt'",
    "Allow dynamic-group Default/osmh-instances to {MGMT_AGENT_DEPLOY_PLUGIN_CREATE, MGMT_AGENT_INSPECT, MGMT_AGENT_READ} in compartment OCI-AA-DEMOS",
    "Allow dynamic-group Default/osmh-instances to {APPMGMT_MONITORED_INSTANCE_READ, APPMGMT_MONITORED_INSTANCE_ACTIVATE} in compartment OCI-AA-DEMOS where request.instance.id = target.monitored-instance.id",
    "Allow dynamic-group Default/osmh-instances to {INSTANCE_READ, INSTANCE_UPDATE} in compartment OCI-AA-DEMOS where request.instance.id = target.instance.id",
    "Allow dynamic-group Default/osmh-instances to {APPMGMT_WORK_REQUEST_READ, INSTANCE_AGENT_PLUGIN_INSPECT} in compartment OCI-AA-DEMOS",
  ]

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}

# Data Science Project

resource "oci_datascience_project" "mlops_mango_destilation" {
  compartment_id = var.compartment_ocid
  display_name   = "MLOPS_Mango_Destilation"
  description    = "DS Project to develop a complete pipeline on MLOps for Mangoes"

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
