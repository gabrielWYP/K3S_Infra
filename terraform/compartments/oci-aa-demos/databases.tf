# Databases and Database Tools in OCI-AA-DEMOS

# CRITICAL: Always Free Autonomous Database scheduled for reclamation on 2026-12-14
# if inactive. Keep active or export data before that date.
resource "oci_database_autonomous_database" "prueba_db_gabo" {
  compartment_id                       = var.compartment_ocid
  display_name                         = "Prueba_DB_Gabo"
  db_name                              = "PruebaDBGabo"
  db_workload                          = "DW"
  db_version                           = "23ai"
  compute_model                        = "ECPU"
  compute_count                        = 1
  data_storage_size_in_gb              = 20
  is_free_tier                         = true
  is_auto_scaling_enabled              = false
  is_auto_scaling_for_storage_enabled  = false
  is_mtls_connection_required          = false
  license_model                        = "LICENSE_INCLUDED"
  character_set                        = "AL32UTF8"
  ncharacter_set                       = "AL16UTF16"
  backup_retention_period_in_days      = 60
  autonomous_maintenance_schedule_type = "REGULAR"

  whitelisted_ips = [
    "38.25.16.19",
    "${var.lab3_vcn_ocid};70.1.2.0/24",
    oci_core_vcn.demo_vcn.id,
    "38.25.17.115",
  ]

  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      admin_password,
      db_version,
      data_storage_size_in_tbs,
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"],
    ]
  }
}

# Inactive MySQL HeatWave Free DB System (stopped; daily automatic backups active)
resource "oci_mysql_mysql_db_system" "mysql_heatwave_demo" {
  compartment_id          = var.compartment_ocid
  availability_domain     = "pqaa:US-ASHBURN-AD-3"
  fault_domain            = "FAULT-DOMAIN-1"
  subnet_id               = oci_core_subnet.private_subnet1.id
  display_name            = "mysql20251026170436"
  description             = "Prueba de Heatwave"
  shape_name              = "MySQL.Free"
  configuration_id        = "ocid1.mysqlconfiguration.oc1..aaaaaaaa5a33g5cxy33cwd2egvmmyhnx5lsf5frueox3mgrnfqabdqdwio7a"
  data_storage_size_in_gb = 50
  is_highly_available     = false
  crash_recovery          = "ENABLED"
  database_management     = "DISABLED"
  database_mode           = "READ_WRITE"
  access_mode             = "UNRESTRICTED"
  ip_address              = "10.0.2.9"
  port                    = 3306
  port_x                  = 33060
  state                   = "INACTIVE"

  backup_policy {
    is_enabled        = true
    retention_in_days = 1
    window_start_time = "22:08"
    soft_delete       = "DISABLED"

    pitr_policy {
      is_enabled = false
    }
  }

  deletion_policy {
    automatic_backup_retention = "RETAIN"
    final_backup               = "SKIP_FINAL_BACKUP"
    is_delete_protected        = false
  }

  maintenance {
    window_start_time = "THURSDAY 07:19"
  }

  lifecycle {
    ignore_changes = [
      admin_username,
      admin_password,
      mysql_version,
      state,
      maintenance,
      backup_policy[0].defined_tags,
      defined_tags["Oracle-Tags.CreatedBy"],
      defined_tags["Oracle-Tags.CreatedOn"],
    ]
  }
}

resource "oci_database_tools_database_tools_connection" "connection_gabo_adb" {
  compartment_id    = var.compartment_ocid
  display_name      = "Connection_Gabo_ADB"
  type              = "ORACLE_DATABASE"
  user_name         = "RsPhobos"
  connection_string = "(description= (retry_count=20)(retry_delay=3)(address=(protocol=tcps)(port=1522)(host=adb.us-ashburn-1.oraclecloud.com))(connect_data=(service_name=g0d897c3db881cd_pruebadbgabo_low.adb.oraclecloud.com))(security=(ssl_server_dn_match=yes)))"
  runtime_identity  = "AUTHENTICATED_PRINCIPAL"

  user_password {
    value_type = "SECRETID"
    secret_id  = oci_vault_secret.secret_for_adb.id
  }

  related_resource {
    entity_type = "AUTONOMOUSDATABASE"
    identifier  = oci_database_autonomous_database.prueba_db_gabo.id
  }

  lifecycle {
    ignore_changes = [defined_tags["Oracle-Tags.CreatedBy"], defined_tags["Oracle-Tags.CreatedOn"]]
  }
}
